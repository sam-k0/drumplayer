/// @description Init variables
// You can write your code in this editor
globalvar CELL_COEFFICIENT; // How far to spread out cells
CELL_COEFFICIENT = 2.0;

globalvar CURRENT_SPAWNX; // starting spawnx
CURRENT_SPAWNX =x;

globalvar SPAWN_MULTIPLIER; // 
SPAWN_MULTIPLIER = 15;

globalvar NOTE_SPACING_FACTOR; // base spacing for 16-char (normal) measures
NOTE_SPACING_FACTOR = 15;

globalvar DENSITY_EXPONENT; // how fast spacing grows with grid density (0-1)
// 1.0 = linear (fast notes get very fast), 0.5 = sqrt (gentler)
DENSITY_EXPONENT = 1.0;

globalvar MAX_SPEED_RATIO; // cap note speed at base_speed * this ratio (playability)
MAX_SPEED_RATIO = 1.2;

globalvar MIN_SPEED_RATIO; // floor note speed at base_speed * this ratio
MIN_SPEED_RATIO = 0.4;

globalvar MIN_ABS_SPEED; // hard floor on note speed (px/frame), any tempo
MIN_ABS_SPEED = 6;

globalvar CURRENT_SCROLL_COEFFICIENT; // Note speed multiplier
CURRENT_SCROLL_COEFFICIENT = 1.0;

globalvar SONG_NAME, DIFFICULTY, BPM, TIME_OFFSET, SUBTITLE;

SONG_NAME = "n/a"; // Shown song name (TITLE data)
DIFFICULTY = "n/a"; //string, "Oni" (COURSE data)
TIME_OFFSET = 0; // 1 = start one second later (given by OFFSET data)
SUBTITLE = ""; // SUBTITLE field. --/++ modifier is removed
BPM = 180;// BPM of the song


globalvar TIME_OFFSET_STATIC;
TIME_OFFSET_STATIC = 2*60;// Frame offset to move notes further back (flat offset not affected by meta)
// local variables
show_debug_log(true)

// Search songfiles
show_debug_message("Reading from {0}", MAPFILE)
var result = loadTaikoMap(MAPFILE);

if(result)
{
	readTaikoMap()
	
	show_debug_message("calling interpreter with diff {0}", SELECTED_DIFF)
	
	interpretTaikoMap(TIME_OFFSET_STATIC, SELECTED_DIFF);
	// Start audio
	instance_create_depth(0,0,0,obj_audiocontrol, {
		songfile : SONGFILE,
		time_offset : TIME_OFFSET_STATIC
	});
	
}

instance_create_layer(x,y,"Instances", obj_hitField)


show_debug_message(camera_get_view_width(view_camera[0]))
show_debug_message(window_get_width())