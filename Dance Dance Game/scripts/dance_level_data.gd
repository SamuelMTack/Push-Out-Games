class_name DanceLevelData
extends Resource
## Configuration for a single Dance Dance Game stage inside DancePackConfig.
## Every level supports its own custom background image, custom music stream,
## BPM, sync offset, color palette, chart tuning, and optional hand-written chart.

@export_group("Stage Identity")
@export var level_title: String = "Untitled Stage"
@export var artist_label: String = "Neon Step Sound Team"
@export var genre_label: String = "Arcade Dance"
@export var difficulty_name: String = "NORMAL"
@export_range(1, 10, 1) var star_rating: int = 4

@export_group("Custom Background Image")
## Drop any PNG / JPG / WEBP texture here to customize this level's background.
@export var background_image: Texture2D
## Base darkness behind the background art (0.10 = bright & vivid, 0.80 = high contrast).
@export_range(0.10, 0.80, 0.02) var background_dim: float = 0.34
## True = edge-to-edge cover crop; False = fit entire image without cropping.
@export var background_crop_to_fill: bool = true

@export_group("Custom Music Track")
## Drop any WAV / OGG / MP3 AudioStream here to customize this level's song.
@export var music_stream: AudioStream
## Tempo of the music in Beats Per Minute (controls arrow timing & beat pulse).
@export_range(60.0, 240.0, 0.5) var bpm: float = 120.0
## Fine sync offset in seconds (positive shifts arrows later, negative shifts earlier).
@export_range(-2.0, 2.0, 0.005) var music_offset_sec: float = 0.0
## Number of count-in beats before the first dance arrow arrives (4 = 1 bar).
@export_range(0, 16, 1) var lead_in_beats: int = 4
## Per-level music loudness adjustment in decibels.
@export_range(-18.0, 6.0, 0.5) var music_volume_db: float = -1.5
## Optional preview clip start time (seconds) for the Level Select music preview.
@export_range(0.0, 180.0, 0.5) var preview_start_sec: float = 16.0

@export_group("Visual Theme")
@export var accent_color: Color = Color("#FF7A5C")
@export var secondary_color: Color = Color("#FFD15C")

@export_group("Arrow Chart Tuning")
## Base vertical arrow travel speed in pixels per second (at 1.0x speed modifier).
@export_range(260.0, 760.0, 10.0) var scroll_speed_px: float = 400.0
## Deterministic seed so the generated arrow chart stays identical every attempt.
@export var chart_seed: int = 1001
## Overall density & pattern complexity (1 = gentle quarters, 10 = intense boss streams).
@export_range(1, 10, 1) var chart_complexity: int = 3
@export var allow_jumps: bool = false
@export var allow_holds: bool = true
@export var allow_eighths: bool = false
@export var allow_sixteenths: bool = false
## Comma-separated bar counts: intro,verse,build,chorus,bridge,build2,climax
## Matches the built-in song structure; auto-scales automatically for custom songs.
@export var section_bars: String = "2,6,2,6,2,0,6"
## Optional hand-written chart override. One event per line:
##   beat:LANES         e.g.  4.0:L     5.0:LR     6.5:DU
##   beat:LANE=HOLD     e.g.  8.0:U=2.0 (2-beat freeze arrow)
## Lanes are L (Left), D (Down), U (Up), R (Right). Lines starting with # are comments.
@export_multiline var custom_chart_text: String = ""


func get_resolved_background(override_tex: Texture2D = null) -> Texture2D:
	if override_tex != null:
		return override_tex
	if background_image != null:
		return background_image
	return _build_fallback_texture()


func get_resolved_music(override_stream: AudioStream = null) -> AudioStream:
	if override_stream != null:
		return override_stream
	return music_stream


func _build_fallback_texture() -> ImageTexture:
	var w: int = 320
	var h: int = 180
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var deep := Color("#080B18")
	var mid := accent_color.darkened(0.52)
	for y in range(h):
		var ty: float = float(y) / float(h - 1)
		var row_col: Color = deep.lerp(mid, ty)
		for x in range(w):
			var tx: float = float(x) / float(w - 1)
			var dx: float = tx - 0.5
			var dy: float = ty - 0.48
			var glow: float = clampf(1.0 - sqrt(dx * dx + dy * dy) * 1.9, 0.0, 1.0)
			var wing: Color = accent_color.lerp(secondary_color, tx)
			var col: Color = row_col.lerp(wing, glow * 0.45)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
