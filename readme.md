# drumplayer

A feature incomplete, experimental player for .tja files.

Provides a basic song browser and gameplay experience.

# Controls
Not configurable yet, but:
- F/G : Back/Confirm || Don left/right
- J/K : Up/Down || Katsu left/right

# Song browser features
- [x] List of detected songs
- [x] Difficulty detection
- [x] Difficulty support (pick which course to load)
- [x] Play selected songs
- [x] Rainbow animation in bg

# File format features
A list of features can be found [here](https://github.com/269Seahorse/Better-taiko-web/blob/master/TJA-format.mediawiki).

- [x] TITLE metadata
- [x] SUBTITLE metadata
- [x] OFFSET metadata
- [x] BPM metadata
- [x] Standard notes (Don/Katsu)
- [x] #BPMCHANGE
- [x] #MEASURE (variable time signatures)
- [x] #SCROLL modifier
- [x] Multi-line measures
- [ ] Drumrolls
- [ ] In-game rolling subtitles

... and many more missing

# Note spacing / speed tuning
Notes are placed from musical time (frames), so arrival stays on beat. A few globals in
`obj_gamecontrol/Create_0.gml` control how they look and feel:

- `NOTE_SPACING_FACTOR` — base spread for normal (16-char) measures.
- `DENSITY_EXPONENT` — how much finer measures (24/48/96 chars) spread out relative to
  normal. Higher = more room, faster notes.
- `MAX_SPEED_RATIO` — caps note speed at this multiple of the normal-note speed so dense
  sections stay hittable. Lower = slower notes (and tighter spacing).
- `MIN_SPEED_RATIO` — floors note speed at this multiple of the normal-note speed, so
  sparse measures (4/8/12 chars) don't crawl.
- `MIN_ABS_SPEED` — hard floor on note speed (px/frame) at any tempo, for slow intros.

Position and speed always scale together, so changing these never desyncs notes from the music.

# Platform Support
Made in GameMaker 2.3, developed on Ubuntu.

Should support VM/YYC on Windows as well.

![screenshot](img/game.png)
