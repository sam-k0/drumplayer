enum TJAMARKER {
	DATA = 0,
	START,
	BPMCHANGE,
	MEASURE,
	SCROLL,
	END
}




function loadTaikoMap(filename)
{ // Opens a tja file for reading
	globalvar MAP_FILE_NAME;
	globalvar MAP_FILE_ID;

	MAP_FILE_NAME = filename;
	if(MAP_FILE_NAME != "")
	{
		MAP_FILE_ID=file_text_open_read(MAP_FILE_NAME);
		return true;
	}
	return false;
}

function calcCellLen(__lower)
{
	var __cellLen;
	__cellLen = (CELL_COEFFICIENT*(4/__lower));
	return __cellLen;
}

function calcRowLen(__upper, __cellLen)
{
	return __upper*__cellLen
}

function calcNoteDist(__cellLen, __rowNoteCount, __upper)
{
	return __cellLen/(__rowNoteCount/__upper);
}

function isNoteDataLine(_line)
{
	if(_line == "")
	{
		return false;
	}
	for(var i = 1; i <= string_length(_line); i++)
	{
		var ch = string_char_at(_line, i);
		if(string_pos("0123456789", ch) == -1)
		{
			return false;
		}
	}
	return true;
}

function readTaikoMap() // Reads contents of the tja file opened
{
	// Read from the tja file
	globalvar TJA_ARRAY;
	TJA_ARRAY = array_create(1)
	var i = 0;

	// Transfer contents to the TJA ARRAY
	while(!file_text_eof(MAP_FILE_ID))
	{
		// Increase array size
		if(array_length(TJA_ARRAY) > i)
		{
			temparr = array_create(i+1)
			array_copy(temparr,0,TJA_ARRAY,0,i+1)
		}

	    TJA_ARRAY[i] = file_text_read_string(MAP_FILE_ID);
	    file_text_readln(MAP_FILE_ID);
		i++;
	}
}

function getTaikoCommand(linestr)
{
	/*
	0 = Normal taiko data
	1 = START
	2 = BPMCHANGE
	3 = MEASURE
	4 = SCROLL
	5 = END
	*/
	var llen = string_length(linestr); // get string length

	if(llen == 6 && string_copy(linestr,2,5) == "START") // Start command?
	{
		return TJAMARKER.START;
	}

	if(llen >= 10 && string_copy(linestr,2,9) == "BPMCHANGE")
	{
		return TJAMARKER.BPMCHANGE;
	}

	if(llen >= 8 && string_copy(linestr,2,7) == "MEASURE")
	{
		return TJAMARKER.MEASURE;
	}

	if(llen >= 7 && string_copy(linestr,2,6) == "SCROLL")
	{
	    return TJAMARKER.SCROLL;
	}

	if(llen >= 4 && string_copy(linestr,2,3) == "END")
	{
	    return TJAMARKER.END;
	}

	return TJAMARKER.DATA; // its raw data
}

function getTaikoCmdArgs(linestr, command)
{
	switch(command)
	{
		case TJAMARKER.DATA: // Data
		return "";

		case TJAMARKER.START: // Start
		return "-1";

		case TJAMARKER.BPMCHANGE: // #BPMCHANGE (args)
		return string_replace(linestr, "#BPMCHANGE ","");

		case TJAMARKER.MEASURE: // #MEASURE (args)
		return string_replace(linestr, "#MEASURE ","");// Will return sth like "2/4"

		case TJAMARKER.SCROLL: // #SCROLL (arg)
		return string_replace(linestr, "#SCROLL ", ""); // returns arg as str

		case TJAMARKER.END: // #END
		return "-1";
	}
}

function interpretTaikoMap(_time_offset, _difficulty_label)
{
	var currUpper = 4; // Assuming 4/4 measure
	var currLower = 4;
	var currBPM = BPM; // Gets set below, this is just a placeholder
	var hasFoundDifficultyStart = false;
	var hasToStop = false;

	// Musical time tracking (frames)
	var song_time_frames = 0;
	var measure_start_frame = 0;
	var measure_chars = "";

	// Reset scroll speed for every song
	CURRENT_SCROLL_COEFFICIENT = 1.0;

	for(var i = 0; i < array_length(TJA_ARRAY) - 1; i++)
	{
		if(hasToStop) // #END read
		{
			break;
		}

		var line = TJA_ARRAY[i];

		// command line?
		if(string_char_at(line, 1) == "#" && hasFoundDifficultyStart)
		{
			var cmd = getTaikoCommand(line);
			var cmdarg = getTaikoCmdArgs(line, cmd);

			switch(cmd)
			{
				case TJAMARKER.START: // START
					break;

				case TJAMARKER.BPMCHANGE: // BPMCHANGE
					show_debug_message("--> BPMCHANGE: " + cmdarg);
					currBPM = real(cmdarg);
					break;

				case TJAMARKER.MEASURE: // MEASURE
				{
					var _len = string_length(cmdarg);
					var _upper = "";
					var _lower = "";
					var _iterator = 1;
					var slashfound = false;
					while(_iterator < _len + 1)
					{
						if(string_char_at(cmdarg, _iterator) == "/")
						{
							slashfound = true;
							_iterator++;
						}
						else
						{
							if(slashfound)
								_lower = _lower + string_char_at(cmdarg, _iterator);
							else
								_upper = _upper + string_char_at(cmdarg, _iterator);
							_iterator++;
						}
					}
					currUpper = real(_upper);
					currLower = real(_lower);
					show_debug_message("--> MEASURE: " + string(currUpper) + "/" + string(currLower));
				}
				break;

				case TJAMARKER.SCROLL: // SCROLL
					CURRENT_SCROLL_COEFFICIENT = real(cmdarg);
					break;

				case TJAMARKER.END: // END
					show_debug_message("Setting stop flag END");
					hasToStop = true;
					break;
			}
			continue;
		}

		// note data line?
		var stripped = string_replace_all(line, ",", "");
		var is_comma = (string_char_at(line, string_length(line)) == ",");

		if(hasFoundDifficultyStart && (isNoteDataLine(stripped) || (is_comma && stripped == "")))
		{
			if(stripped == "")
			{
				stripped = "0"; // empty measure line -> one rest cell
			}

			measure_chars += stripped;

			// measure committed on the comma line
			if(is_comma)
			{
				var N = string_length(measure_chars);
				var beats = currUpper;

				// scroll speed (px/frame); spacing grows sub-linearly with grid
				// density, and speed is capped so fast sections stay playable.
				// Spawn distance is compensated when capped, so arrival time
				// (distance / speed) is unchanged.
				var _cellLen = calcCellLen(currLower) * SPAWN_MULTIPLIER;
				var spacing_factor = NOTE_SPACING_FACTOR * power(N / 16, DENSITY_EXPONENT);
				var pxperbeat = _cellLen * spacing_factor;
				var ref_speed = (currBPM / 60) * _cellLen * NOTE_SPACING_FACTOR / 60; // normal-note speed
				var nat_speed = (currBPM / 60) * pxperbeat / 60;
				var min_speed = max(ref_speed * MIN_SPEED_RATIO, MIN_ABS_SPEED);
				var max_speed = max(min_speed, ref_speed * MAX_SPEED_RATIO); // never below the floor
				var note_speed = clamp(nat_speed, min_speed, max_speed);

				if(note_speed != nat_speed)
				{
					pxperbeat = note_speed * 60 / (currBPM / 60); // compensate spacing
				}

				for(var j = 0; j < N; j++)
				{
					var noteTypeChar = string_char_at(measure_chars, j + 1);

					if(noteTypeChar == "1" || noteTypeChar == "2" || noteTypeChar == "3" || noteTypeChar == "4")
					{
						// Musical time of this note (frames)
						var note_frame = measure_start_frame + (j * beats * 4 / (N * currLower)) * (3600 / currBPM);
						var spawn_x = CURRENT_SPAWNX + note_speed * (_time_offset + note_frame);

						var varStruct = {
							scrollspeed: note_speed,
							image_xscale: (noteTypeChar == "3" || noteTypeChar == "4") ? 1.2 : 1.0,
							image_yscale: (noteTypeChar == "3" || noteTypeChar == "4") ? 1.2 : 1.0,
							sprite_index: (noteTypeChar == "1" || noteTypeChar == "3") ? spr_noteRedSmall : spr_noteBlueSmall,
							hitsound: (noteTypeChar == "1" || noteTypeChar == "3") ? snd_don : snd_katsu,
							noteType: real(noteTypeChar)
						};

						instance_create_layer(spawn_x, y, "SpawnedNotes", obj_drumNote, varStruct);
					}
				}

				// Advance musical time by one full measure
				song_time_frames += beats * (4 / currLower) * (3600 / currBPM);
				measure_start_frame = song_time_frames;
				measure_chars = "";
			}
		}
		else // static / header data
		{
			if(string_copy(line, 1, 5) == "TITLE")
			{
				SONG_NAME = string_trim(string_replace(line, "TITLE:", ""));
			}

			if(string_copy(line, 1, 3) == "BPM")
			{
				BPM = real(string_replace(line, "BPM:", ""));
				currBPM = BPM;
			}

			if(string_copy(line, 1, 6) == "OFFSET")
			{
				TIME_OFFSET = real(string_replace(line, "OFFSET:", "")) * -1;
			}

			if(string_copy(line, 1, 6) == "COURSE")
			{
				var diff = string_trim(string_replace(line, "COURSE:", ""));
				if(diff == _difficulty_label)
				{
					DIFFICULTY = diff;
					hasFoundDifficultyStart = true;
					show_debug_message("Found correct label for difficulty: {0}", diff);
				}
			}

			if(string_copy(line, 1, 8) == "SUBTITLE")
			{
				SUBTITLE = string_replace(string_replace(string_replace(line, "SUBTITLE:", ""), "++", ""), "--", "");
			}
		}
	}
}
