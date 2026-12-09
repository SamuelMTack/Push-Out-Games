class_name SandFallConfig
extends Resource
## Inspector-customizable sandbox defaults (stored at config/sandfall_config.tres).

@export_group("Simulation Grid")
@export_range(128, 320, 16) var grid_width: int = 256
@export_range(80, 192, 16) var grid_height: int = 144
@export_range(1, 3, 1) var default_sim_steps_per_tick: int = 1
@export_range(1, 24, 1) var default_brush_radius: int = 6

@export_group("Visuals & Atmosphere")
@export_range(0.0, 2.0, 0.05) var default_bloom_strength: float = 1.15
@export var default_show_grid: bool = false
@export var default_screen_shake: bool = true
@export var default_preset_id: String = "terrarium"

@export_group("Physics Limits")
@export_range(100, 1200, 50) var max_free_pixels: int = 560
@export_range(200, 2000, 100) var max_fx_sparks: int = 950
@export_range(8, 64, 4) var max_active_rockets: int = 36
