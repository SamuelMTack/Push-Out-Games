class_name TechData
extends RefCounted

const NET_RED := Color(1.0, 0.36, 0.36, 1.0)
const NET_CYAN := Color(0.22, 0.90, 0.96, 1.0)
const NET_AMBER := Color(1.0, 0.78, 0.24, 1.0)
const NET_LIME := Color(0.36, 0.96, 0.48, 1.0)
const NET_MAGENTA := Color(0.94, 0.44, 0.96, 1.0)


static func get_device_ids() -> Array[String]:
	return [
		"brick_3310",
		"gamebuddy_dmg",
		"flipstar_v9",
		"novaphone_x12",
		"pocket_sp",
		"aerobook_16",
	]


static func get_all_devices() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in get_device_ids():
		out.append(get_device(id))
	return out


static func get_device(device_id: String) -> Dictionary:
	match device_id:
		"brick_3310":
			return _device_brick_3310()
		"gamebuddy_dmg":
			return _device_gamebuddy_dmg()
		"flipstar_v9":
			return _device_flipstar_v9()
		"novaphone_x12":
			return _device_novaphone_x12()
		"pocket_sp":
			return _device_pocket_sp()
		"aerobook_16":
			return _device_aerobook_16()
		_:
			return _device_brick_3310()


static func _v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)


static func _path(coords: Array) -> Array[Vector2i]:
	var res: Array[Vector2i] = []
	for c in coords:
		res.append(Vector2i(int(c[0]), int(c[1])))
	return res


# ============================================================================
# LEVEL 1: POCKET BRICK 3310 (CLASSIC CELLPHONE)
# ============================================================================
static func _device_brick_3310() -> Dictionary:
	return {
		"id": "brick_3310",
		"name": "Pocket Brick 3310",
		"category": "Classic Cellphone",
		"era": "2000",
		"difficulty": 1,
		"par_time": 95.0,
		"reward": 120,
		"description": "Indestructible candybar cellphone. Repair the severed RF mainboard traces and snap all 5 modules into place.",
		"boot_sfx": "boot_brick",
		"boot_style": "brick_mono",
		"chassis_style": "brick_phone",
		"chassis_size": Vector2(280, 470),
		"shell_color": Color(0.18, 0.24, 0.34, 1.0),
		"trim_color": Color(0.76, 0.80, 0.85, 1.0),
		"accent_color": Color(0.48, 0.86, 0.52, 1.0),
		"screen_rect": Rect2(44, 72, 192, 124),
		"components": [
			{
				"id": "rf_pcb",
				"name": "Main RF PCB",
				"part_type": "pcb",
				"pcb_tint": Color(0.10, 0.44, 0.24, 1.0),
				"rect": Rect2(46, 206, 188, 120),
				"layer": 0,
				"requires": [],
				"start_rot": 90,
				"pcb_puzzle": {
					"title": "3310 Main RF Board",
					"subtitle": "Redraw the 3 broken copper traces around the RF chip.",
					"mask_color": Color(0.08, 0.32, 0.19, 1.0),
					"cols": 5,
					"rows": 5,
					"show_ghost_hint": true,
					"ic_blocks": [
						{"rect": Rect2i(2, 2, 1, 1), "label": "RF"},
					],
					"obstacles": [_v(2, 2)],
					"nets": [
						{
							"id": "pwr", "label": "PWR", "color": NET_RED,
							"start": _v(0, 0), "end": _v(4, 1),
							"solution": _path([[0,0],[1,0],[2,0],[3,0],[4,0],[4,1]]),
						},
						{
							"id": "rf", "label": "RF", "color": NET_CYAN,
							"start": _v(0, 2), "end": _v(4, 3),
							"solution": _path([[0,2],[1,2],[1,1],[2,1],[3,1],[3,2],[3,3],[4,3]]),
						},
						{
							"id": "gnd", "label": "GND", "color": NET_AMBER,
							"start": _v(0, 4), "end": _v(3, 4),
							"solution": _path([[0,4],[1,4],[1,3],[2,3],[2,4],[3,4]]),
						},
					],
				},
			},
			{
				"id": "ear_speaker",
				"name": "Earpiece Capsule",
				"part_type": "speaker",
				"rect": Rect2(86, 24, 108, 38),
				"layer": 0,
				"requires": [],
				"start_rot": 0,
			},
			{
				"id": "mono_lcd",
				"name": "Monochrome LCD",
				"part_type": "lcd_mono",
				"rect": Rect2(44, 72, 192, 124),
				"layer": 1,
				"requires": ["rf_pcb"],
				"start_rot": 180,
			},
			{
				"id": "t9_keypad",
				"name": "Rubber T9 Keypad",
				"part_type": "keypad",
				"rect": Rect2(48, 336, 184, 108),
				"layer": 0,
				"requires": [],
				"start_rot": 270,
			},
			{
				"id": "nimh_battery",
				"name": "NiMH Battery Pack",
				"part_type": "battery",
				"rect": Rect2(64, 218, 152, 96),
				"layer": 2,
				"requires": ["rf_pcb"],
				"start_rot": 0,
			},
		],
	}


# ============================================================================
# LEVEL 2: GAMEBUDDY DMG-89 (RETRO GAME BOY)
# ============================================================================
static func _device_gamebuddy_dmg() -> Dictionary:
	return {
		"id": "gamebuddy_dmg",
		"name": "GameBuddy DMG-89",
		"category": "Retro Handheld",
		"era": "1989",
		"difficulty": 2,
		"par_time": 125.0,
		"reward": 170,
		"description": "Iconic olive-screen portable console. Restore the 8-bit CPU & sound traces, seat the cartridge bus, and test the dot-matrix boot!",
		"boot_sfx": "boot_retro",
		"boot_style": "gameboy_dmg",
		"chassis_style": "gameboy",
		"chassis_size": Vector2(330, 480),
		"shell_color": Color(0.80, 0.79, 0.74, 1.0),
		"trim_color": Color(0.36, 0.37, 0.42, 1.0),
		"accent_color": Color(0.56, 0.14, 0.34, 1.0),
		"screen_rect": Rect2(44, 52, 242, 174),
		"components": [
			{
				"id": "dmg_cpu_pcb",
				"name": "CPU & Sound PCB",
				"part_type": "pcb",
				"pcb_tint": Color(0.24, 0.42, 0.18, 1.0),
				"rect": Rect2(40, 236, 250, 122),
				"layer": 0,
				"requires": [],
				"start_rot": 180,
				"pcb_puzzle": {
					"title": "DMG-89 CPU & Sound Board",
					"subtitle": "Route VCC, CLK, AUD & LCD traces around the 8-bit CPU.",
					"mask_color": Color(0.16, 0.31, 0.13, 1.0),
					"cols": 6,
					"rows": 6,
					"show_ghost_hint": false,
					"ic_blocks": [
						{"rect": Rect2i(2, 2, 2, 2), "label": "CPU-8"},
					],
					"obstacles": [_v(2,2), _v(3,2), _v(2,3), _v(3,3)],
					"nets": [
						{
							"id": "vcc", "label": "VCC", "color": NET_RED,
							"start": _v(0, 0), "end": _v(5, 1),
							"solution": _path([[0,0],[1,0],[2,0],[3,0],[4,0],[5,0],[5,1]]),
						},
						{
							"id": "clk", "label": "CLK", "color": NET_AMBER,
							"start": _v(0, 2), "end": _v(4, 2),
							"solution": _path([[0,2],[0,1],[1,1],[2,1],[3,1],[4,1],[4,2]]),
						},
						{
							"id": "aud", "label": "AUD", "color": NET_CYAN,
							"start": _v(1, 3), "end": _v(5, 3),
							"solution": _path([[1,3],[1,4],[2,4],[3,4],[4,4],[4,3],[5,3]]),
						},
						{
							"id": "lcd", "label": "LCD", "color": NET_LIME,
							"start": _v(0, 4), "end": _v(5, 5),
							"solution": _path([[0,4],[0,5],[1,5],[2,5],[3,5],[4,5],[5,5]]),
						},
					],
				},
			},
			{
				"id": "dmg_lcd",
				"name": "Dot-Matrix LCD",
				"part_type": "lcd_dmg",
				"rect": Rect2(44, 52, 242, 174),
				"layer": 1,
				"requires": ["dmg_cpu_pcb"],
				"start_rot": 90,
			},
			{
				"id": "cart_slot",
				"name": "Cartridge Reader",
				"part_type": "cartridge",
				"rect": Rect2(76, 12, 178, 34),
				"layer": 0,
				"requires": [],
				"start_rot": 180,
			},
			{
				"id": "dpad_controls",
				"name": "D-Pad & A/B Deck",
				"part_type": "dpad",
				"rect": Rect2(36, 368, 176, 86),
				"layer": 0,
				"requires": [],
				"start_rot": 270,
			},
			{
				"id": "piezo_speaker",
				"name": "Piezo Speaker Disc",
				"part_type": "speaker",
				"rect": Rect2(224, 374, 72, 72),
				"layer": 0,
				"requires": [],
				"start_rot": 90,
			},
			{
				"id": "aa_rail",
				"name": "AA Power Rail",
				"part_type": "battery",
				"rect": Rect2(76, 250, 178, 92),
				"layer": 2,
				"requires": ["dmg_cpu_pcb"],
				"start_rot": 90,
			},
		],
	}


# ============================================================================
# LEVEL 3: FLIPSTAR V9 (CLAMSHELL CELLPHONE)
# ============================================================================
static func _device_flipstar_v9() -> Dictionary:
	return {
		"id": "flipstar_v9",
		"name": "FlipStar V9",
		"category": "Clamshell Phone",
		"era": "2005",
		"difficulty": 3,
		"par_time": 160.0,
		"reward": 230,
		"description": "Razor-thin metallic flip phone unfolded on the bench. Repair BOTH the corroded logic board and the creased hinge flex ribbon!",
		"boot_sfx": "boot_modern",
		"boot_style": "flip_cyan",
		"chassis_style": "flip_phone",
		"chassis_size": Vector2(290, 500),
		"shell_color": Color(0.24, 0.25, 0.30, 1.0),
		"trim_color": Color(0.86, 0.32, 0.56, 1.0),
		"accent_color": Color(0.26, 0.88, 0.96, 1.0),
		"screen_rect": Rect2(44, 58, 202, 152),
		"components": [
			{
				"id": "flip_logic",
				"name": "Main Logic Board",
				"part_type": "pcb",
				"pcb_tint": Color(0.08, 0.24, 0.44, 1.0),
				"rect": Rect2(44, 276, 202, 102),
				"layer": 0,
				"requires": [],
				"start_rot": 90,
				"pcb_puzzle": {
					"title": "FlipStar Logic Board",
					"subtitle": "Dodge the 3 scorched pads to reconnect all 4 logic rails.",
					"mask_color": Color(0.08, 0.18, 0.36, 1.0),
					"cols": 6,
					"rows": 6,
					"show_ghost_hint": false,
					"ic_blocks": [],
					"obstacles": [_v(1,1), _v(3,3), _v(4,5)],
					"nets": [
						{
							"id": "pwr", "label": "PWR", "color": NET_RED,
							"start": _v(0, 0), "end": _v(3, 2),
							"solution": _path([[0,0],[1,0],[2,0],[3,0],[3,1],[3,2]]),
						},
						{
							"id": "sim", "label": "SIM", "color": NET_CYAN,
							"start": _v(4, 0), "end": _v(5, 4),
							"solution": _path([[4,0],[4,1],[4,2],[5,2],[5,3],[5,4]]),
						},
						{
							"id": "data", "label": "DATA", "color": NET_AMBER,
							"start": _v(0, 1), "end": _v(3, 5),
							"solution": _path([[0,1],[0,2],[1,2],[1,3],[1,4],[1,5],[2,5],[3,5]]),
						},
						{
							"id": "clk", "label": "CLK", "color": NET_MAGENTA,
							"start": _v(2, 1), "end": _v(4, 3),
							"solution": _path([[2,1],[2,2],[2,3],[2,4],[3,4],[4,4],[4,3]]),
						},
					],
				},
			},
			{
				"id": "hinge_ribbon",
				"name": "Hinge Flex Ribbon",
				"part_type": "ribbon",
				"rect": Rect2(88, 218, 114, 52),
				"layer": 1,
				"requires": ["flip_logic"],
				"start_rot": 180,
				"pcb_puzzle": {
					"title": "Hinge Polyimide Flex Cable",
					"subtitle": "Bridge all 3 display & camera lines around the hinge tear holes.",
					"mask_color": Color(0.46, 0.25, 0.06, 1.0),
					"cols": 6,
					"rows": 5,
					"show_ghost_hint": false,
					"ic_blocks": [],
					"obstacles": [_v(2,2), _v(3,3)],
					"nets": [
						{
							"id": "bl", "label": "BL+", "color": NET_RED,
							"start": _v(0, 1), "end": _v(5, 1),
							"solution": _path([[0,1],[0,0],[1,0],[2,0],[3,0],[4,0],[5,0],[5,1]]),
						},
						{
							"id": "dsi", "label": "DSI", "color": NET_CYAN,
							"start": _v(0, 2), "end": _v(5, 2),
							"solution": _path([[0,2],[1,2],[1,1],[2,1],[3,1],[4,1],[4,2],[5,2]]),
						},
						{
							"id": "cam", "label": "CAM", "color": NET_LIME,
							"start": _v(0, 3), "end": _v(5, 3),
							"solution": _path([[0,3],[1,3],[2,3],[2,4],[3,4],[4,4],[4,3],[5,3]]),
						},
					],
				},
			},
			{
				"id": "cam_eye",
				"name": "VGA Camera Eye",
				"part_type": "camera_single",
				"rect": Rect2(114, 16, 62, 36),
				"layer": 0,
				"requires": [],
				"start_rot": 270,
			},
			{
				"id": "flip_oled",
				"name": "Clamshell OLED",
				"part_type": "oled",
				"rect": Rect2(44, 58, 202, 152),
				"layer": 2,
				"requires": ["hinge_ribbon"],
				"start_rot": 90,
			},
			{
				"id": "etched_keypad",
				"name": "Etched Metal Pad",
				"part_type": "keypad",
				"rect": Rect2(46, 386, 198, 94),
				"layer": 0,
				"requires": [],
				"start_rot": 180,
			},
			{
				"id": "slim_liion",
				"name": "Slim Li-Ion Cell",
				"part_type": "battery",
				"rect": Rect2(64, 286, 162, 82),
				"layer": 2,
				"requires": ["flip_logic"],
				"start_rot": 270,
			},
		],
	}


# ============================================================================
# LEVEL 4: NOVAPHONE X12 (MODERN SMARTPHONE)
# ============================================================================
static func _device_novaphone_x12() -> Dictionary:
	return {
		"id": "novaphone_x12",
		"name": "NovaPhone X12",
		"category": "Flagship Smartphone",
		"era": "2026",
		"difficulty": 3,
		"par_time": 185.0,
		"reward": 290,
		"description": "Titanium unibody smartphone with stacked internal layers. Repair the SoC logic board and USB-C daughterboard, then layer the wireless coil!",
		"boot_sfx": "boot_modern",
		"boot_style": "smartphone_nova",
		"chassis_style": "smartphone",
		"chassis_size": Vector2(288, 504),
		"shell_color": Color(0.11, 0.13, 0.17, 1.0),
		"trim_color": Color(0.62, 0.68, 0.76, 1.0),
		"accent_color": Color(0.38, 0.72, 1.0, 1.0),
		"screen_rect": Rect2(22, 26, 244, 452),
		"components": [
			{
				"id": "triple_cam",
				"name": "Triple-Lens Camera",
				"part_type": "camera_triple",
				"rect": Rect2(26, 28, 108, 108),
				"layer": 0,
				"requires": [],
				"start_rot": 90,
			},
			{
				"id": "soc_board",
				"name": "A12 Logic Board",
				"part_type": "pcb",
				"pcb_tint": Color(0.12, 0.14, 0.18, 1.0),
				"rect": Rect2(142, 28, 120, 224),
				"layer": 0,
				"requires": [],
				"start_rot": 180,
				"pcb_puzzle": {
					"title": "NovaPhone A12 Logic Board",
					"subtitle": "Route VDD, MIPI, I2C & RF lines around the A12 SoC die.",
					"mask_color": Color(0.10, 0.11, 0.15, 1.0),
					"cols": 7,
					"rows": 7,
					"show_ghost_hint": false,
					"ic_blocks": [
						{"rect": Rect2i(2, 2, 3, 2), "label": "A12 SoC"},
					],
					"obstacles": [_v(2,2), _v(3,2), _v(4,2), _v(2,3), _v(3,3), _v(4,3), _v(3,5)],
					"nets": [
						{
							"id": "vdd", "label": "VDD", "color": NET_RED,
							"start": _v(0, 1), "end": _v(6, 1),
							"solution": _path([[0,1],[0,0],[1,0],[2,0],[3,0],[4,0],[5,0],[6,0],[6,1]]),
						},
						{
							"id": "mipi", "label": "MIPI", "color": NET_CYAN,
							"start": _v(1, 2), "end": _v(5, 2),
							"solution": _path([[1,2],[1,1],[2,1],[3,1],[4,1],[5,1],[5,2]]),
						},
						{
							"id": "i2c", "label": "I2C", "color": NET_AMBER,
							"start": _v(0, 3), "end": _v(6, 3),
							"solution": _path([[0,3],[0,4],[1,4],[2,4],[3,4],[4,4],[5,4],[6,4],[6,3]]),
						},
						{
							"id": "rf", "label": "RF", "color": NET_MAGENTA,
							"start": _v(0, 5), "end": _v(6, 5),
							"solution": _path([[0,5],[1,5],[2,5],[2,6],[3,6],[4,6],[4,5],[5,5],[6,5]]),
						},
					],
				},
			},
			{
				"id": "lipo_cell",
				"name": "High-Density Li-Po",
				"part_type": "battery",
				"rect": Rect2(26, 146, 108, 250),
				"layer": 0,
				"requires": [],
				"start_rot": 270,
			},
			{
				"id": "usbc_sub",
				"name": "USB-C Sub-Board",
				"part_type": "usb_board",
				"rect": Rect2(142, 412, 120, 66),
				"layer": 0,
				"requires": [],
				"start_rot": 90,
				"pcb_puzzle": {
					"title": "USB-C Power & Data Board",
					"subtitle": "Repair the fast-charge VBUS, D+, CC & GND rails.",
					"mask_color": Color(0.11, 0.13, 0.16, 1.0),
					"cols": 6,
					"rows": 5,
					"show_ghost_hint": false,
					"ic_blocks": [
						{"rect": Rect2i(2, 2, 2, 1), "label": "PD-IC"},
					],
					"obstacles": [_v(2,2), _v(3,2)],
					"nets": [
						{
							"id": "vbus", "label": "VBUS", "color": NET_RED,
							"start": _v(0, 0), "end": _v(5, 1),
							"solution": _path([[0,0],[1,0],[2,0],[3,0],[4,0],[5,0],[5,1]]),
						},
						{
							"id": "dp", "label": "D+", "color": NET_CYAN,
							"start": _v(0, 2), "end": _v(4, 2),
							"solution": _path([[0,2],[0,1],[1,1],[2,1],[3,1],[4,1],[4,2]]),
						},
						{
							"id": "gnd", "label": "GND", "color": NET_LIME,
							"start": _v(1, 3), "end": _v(4, 3),
							"solution": _path([[1,3],[2,3],[3,3],[4,3]]),
						},
						{
							"id": "cc", "label": "CC", "color": NET_AMBER,
							"start": _v(0, 3), "end": _v(5, 3),
							"solution": _path([[0,3],[0,4],[1,4],[2,4],[3,4],[4,4],[5,4],[5,3]]),
						},
					],
				},
			},
			{
				"id": "taptic",
				"name": "Haptic Engine",
				"part_type": "haptic",
				"rect": Rect2(26, 412, 108, 66),
				"layer": 0,
				"requires": [],
				"start_rot": 180,
			},
			{
				"id": "rf_antenna",
				"name": "5G mmWave Module",
				"part_type": "wifi_card",
				"rect": Rect2(142, 262, 120, 140),
				"layer": 1,
				"requires": ["soc_board"],
				"start_rot": 270,
			},
			{
				"id": "wireless_coil",
				"name": "MagCharge Copper Coil",
				"part_type": "coil",
				"rect": Rect2(56, 184, 176, 168),
				"layer": 2,
				"requires": ["lipo_cell", "soc_board", "rf_antenna"],
				"start_rot": 90,
			},
		],
	}


# ============================================================================
# LEVEL 5: POCKETADVANCE SP (PRO HANDHELD CONSOLE)
# ============================================================================
static func _device_pocket_sp() -> Dictionary:
	return {
		"id": "pocket_sp",
		"name": "PocketAdvance SP",
		"category": "32-Bit Handheld",
		"era": "2003",
		"difficulty": 4,
		"par_time": 215.0,
		"reward": 350,
		"description": "High-density cobalt 32-bit portable console. Restore the 5-net ARM7 mainboard and power regulator before sealing the backlit IPS deck.",
		"boot_sfx": "boot_retro",
		"boot_style": "advance_ips",
		"chassis_style": "pocket_sp",
		"chassis_size": Vector2(476, 304),
		"shell_color": Color(0.14, 0.26, 0.56, 1.0),
		"trim_color": Color(0.75, 0.80, 0.88, 1.0),
		"accent_color": Color(0.66, 0.44, 1.0, 1.0),
		"screen_rect": Rect2(126, 50, 224, 152),
		"components": [
			{
				"id": "sp_shoulders",
				"name": "L/R Shoulder Rail",
				"part_type": "shoulders",
				"rect": Rect2(24, 12, 428, 30),
				"layer": 0,
				"requires": [],
				"start_rot": 180,
			},
			{
				"id": "sp_mainboard",
				"name": "32-Bit ARM Mainboard",
				"part_type": "pcb",
				"pcb_tint": Color(0.28, 0.16, 0.44, 1.0),
				"rect": Rect2(122, 50, 232, 152),
				"layer": 0,
				"requires": [],
				"start_rot": 90,
				"pcb_puzzle": {
					"title": "PocketAdvance 32-Bit Mainboard",
					"subtitle": "High-density 5-net routing around the ARM7 CPU & crystal.",
					"mask_color": Color(0.22, 0.12, 0.36, 1.0),
					"cols": 7,
					"rows": 7,
					"show_ghost_hint": false,
					"ic_blocks": [
						{"rect": Rect2i(2, 2, 2, 2), "label": "ARM7"},
					],
					"obstacles": [_v(2,2), _v(3,2), _v(2,3), _v(3,3), _v(5,2), _v(1,5)],
					"nets": [
						{
							"id": "v33", "label": "3V3", "color": NET_RED,
							"start": _v(0, 0), "end": _v(6, 1),
							"solution": _path([[0,0],[1,0],[2,0],[3,0],[4,0],[5,0],[6,0],[6,1]]),
						},
						{
							"id": "vram", "label": "VRAM", "color": NET_CYAN,
							"start": _v(0, 2), "end": _v(4, 2),
							"solution": _path([[0,2],[0,1],[1,1],[2,1],[3,1],[4,1],[4,2]]),
						},
						{
							"id": "snd", "label": "SND", "color": NET_AMBER,
							"start": _v(1, 3), "end": _v(6, 3),
							"solution": _path([[1,3],[1,4],[2,4],[3,4],[4,4],[4,3],[5,3],[6,3]]),
						},
						{
							"id": "bus", "label": "BUS", "color": NET_LIME,
							"start": _v(0, 4), "end": _v(6, 5),
							"solution": _path([[0,4],[0,5],[0,6],[1,6],[2,6],[3,6],[4,6],[5,6],[6,6],[6,5]]),
						},
						{
							"id": "irq", "label": "IRQ", "color": NET_MAGENTA,
							"start": _v(2, 5), "end": _v(5, 4),
							"solution": _path([[2,5],[3,5],[4,5],[5,5],[5,4]]),
						},
					],
				},
			},
			{
				"id": "sp_reg_board",
				"name": "Power Regulator PCB",
				"part_type": "reg_board",
				"rect": Rect2(122, 212, 232, 74),
				"layer": 0,
				"requires": [],
				"start_rot": 270,
				"pcb_puzzle": {
					"title": "Power Regulator & Charge PCB",
					"subtitle": "Connect BAT, REG, LED & CHG lines past the regulator IC.",
					"mask_color": Color(0.24, 0.14, 0.38, 1.0),
					"cols": 6,
					"rows": 6,
					"show_ghost_hint": false,
					"ic_blocks": [
						{"rect": Rect2i(2, 2, 2, 1), "label": "PMIC"},
					],
					"obstacles": [_v(2,2), _v(3,2), _v(2,4)],
					"nets": [
						{
							"id": "bat", "label": "BAT", "color": NET_RED,
							"start": _v(0, 1), "end": _v(5, 1),
							"solution": _path([[0,1],[0,0],[1,0],[2,0],[3,0],[4,0],[5,0],[5,1]]),
						},
						{
							"id": "reg", "label": "REG", "color": NET_AMBER,
							"start": _v(1, 2), "end": _v(4, 2),
							"solution": _path([[1,2],[1,1],[2,1],[3,1],[4,1],[4,2]]),
						},
						{
							"id": "led", "label": "LED", "color": NET_CYAN,
							"start": _v(0, 3), "end": _v(4, 4),
							"solution": _path([[0,3],[1,3],[2,3],[3,3],[4,3],[4,4]]),
						},
						{
							"id": "chg", "label": "CHG", "color": NET_LIME,
							"start": _v(0, 4), "end": _v(5, 4),
							"solution": _path([[0,4],[0,5],[1,5],[2,5],[3,5],[4,5],[5,5],[5,4]]),
						},
					],
				},
			},
			{
				"id": "sp_left_pad",
				"name": "Left D-Pad Module",
				"part_type": "dpad",
				"rect": Rect2(20, 56, 92, 140),
				"layer": 0,
				"requires": [],
				"start_rot": 90,
			},
			{
				"id": "sp_right_pad",
				"name": "Right A/B Action Pad",
				"part_type": "keypad",
				"rect": Rect2(364, 56, 92, 140),
				"layer": 0,
				"requires": [],
				"start_rot": 270,
			},
			{
				"id": "sp_speakers",
				"name": "Stereo Audio Driver",
				"part_type": "speaker",
				"rect": Rect2(20, 212, 92, 74),
				"layer": 0,
				"requires": [],
				"start_rot": 180,
			},
			{
				"id": "sp_battery",
				"name": "Rechargeable Li-Ion",
				"part_type": "battery",
				"rect": Rect2(364, 212, 92, 74),
				"layer": 1,
				"requires": ["sp_reg_board"],
				"start_rot": 90,
			},
			{
				"id": "sp_ips",
				"name": "Backlit IPS Display",
				"part_type": "ips_screen",
				"rect": Rect2(126, 50, 224, 152),
				"layer": 2,
				"requires": ["sp_mainboard", "sp_reg_board"],
				"start_rot": 180,
			},
		],
	}


# ============================================================================
# LEVEL 6: AEROBOOK PRO 16 (ULTRABOOK LAPTOP)
# ============================================================================
static func _device_aerobook_16() -> Dictionary:
	return {
		"id": "aerobook_16",
		"name": "AeroBook Pro 16",
		"category": "Ultrabook Laptop",
		"era": "2026",
		"difficulty": 5,
		"par_time": 280.0,
		"reward": 480,
		"description": "Flagship aluminum workstation laptop! Rebuild 3 faulty circuit boards (8×8 System Motherboard, DDR5 RAM, Trackpad Controller), seat the NVMe SSD & Dual-Fan Vapor Cooler, and pass full BIOS POST!",
		"boot_sfx": "boot_laptop",
		"boot_style": "laptop_bios",
		"chassis_style": "laptop",
		"chassis_size": Vector2(540, 384),
		"shell_color": Color(0.56, 0.60, 0.66, 1.0),
		"trim_color": Color(0.18, 0.21, 0.26, 1.0),
		"accent_color": Color(0.24, 0.90, 0.78, 1.0),
		"screen_rect": Rect2(100, 36, 340, 210),
		"components": [
			{
				"id": "laptop_mobo",
				"name": "System Motherboard",
				"part_type": "laptop_mobo",
				"rect": Rect2(26, 22, 488, 178),
				"layer": 0,
				"requires": [],
				"start_rot": 180,
				"pcb_puzzle": {
					"title": "AeroBook Main System Motherboard",
					"subtitle": "Master 8×8 routing: reconnect all 5 high-speed buses around CPU & GPU dies!",
					"mask_color": Color(0.06, 0.22, 0.28, 1.0),
					"cols": 8,
					"rows": 8,
					"show_ghost_hint": false,
					"ic_blocks": [
						{"rect": Rect2i(2, 2, 2, 2), "label": "CPU"},
						{"rect": Rect2i(5, 4, 2, 2), "label": "GPU"},
					],
					"obstacles": [
						_v(2,2), _v(3,2), _v(2,3), _v(3,3),
						_v(5,4), _v(6,4), _v(5,5), _v(6,5),
						_v(1,6),
					],
					"nets": [
						{
							"id": "vcore", "label": "VCORE", "color": NET_RED,
							"start": _v(0, 1), "end": _v(7, 1),
							"solution": _path([[0,1],[0,0],[1,0],[2,0],[3,0],[4,0],[5,0],[6,0],[7,0],[7,1]]),
						},
						{
							"id": "pcie", "label": "PCIe", "color": NET_CYAN,
							"start": _v(1, 2), "end": _v(7, 3),
							"solution": _path([[1,2],[1,1],[2,1],[3,1],[4,1],[5,1],[6,1],[6,2],[6,3],[7,3]]),
						},
						{
							"id": "ddr", "label": "DDR", "color": NET_AMBER,
							"start": _v(0, 3), "end": _v(4, 3),
							"solution": _path([[0,3],[0,4],[1,4],[2,4],[3,4],[4,4],[4,3]]),
						},
						{
							"id": "edp", "label": "EDP", "color": NET_LIME,
							"start": _v(0, 5), "end": _v(6, 6),
							"solution": _path([[0,5],[1,5],[2,5],[3,5],[4,5],[4,6],[5,6],[6,6]]),
						},
						{
							"id": "usb", "label": "USB", "color": NET_MAGENTA,
							"start": _v(0, 6), "end": _v(7, 5),
							"solution": _path([[0,6],[0,7],[1,7],[2,7],[3,7],[4,7],[5,7],[6,7],[7,7],[7,6],[7,5]]),
						},
					],
				},
			},
			{
				"id": "ddr5_ram",
				"name": "DDR5 SO-DIMM 32GB",
				"part_type": "ddr5_ram",
				"rect": Rect2(44, 118, 152, 62),
				"layer": 1,
				"requires": ["laptop_mobo"],
				"start_rot": 90,
				"pcb_puzzle": {
					"title": "DDR5 Memory Module PCB",
					"subtitle": "Repair VDD, DQ0, CLK & DQ1 memory lanes around the DRAM pads.",
					"mask_color": Color(0.08, 0.14, 0.30, 1.0),
					"cols": 6,
					"rows": 6,
					"show_ghost_hint": false,
					"ic_blocks": [],
					"obstacles": [_v(2,1), _v(3,4)],
					"nets": [
						{
							"id": "vdd", "label": "VDD", "color": NET_RED,
							"start": _v(0, 1), "end": _v(4, 1),
							"solution": _path([[0,1],[0,0],[1,0],[2,0],[3,0],[4,0],[4,1]]),
						},
						{
							"id": "dq0", "label": "DQ0", "color": NET_CYAN,
							"start": _v(0, 2), "end": _v(4, 2),
							"solution": _path([[0,2],[1,2],[2,2],[3,2],[4,2]]),
						},
						{
							"id": "clk", "label": "CLK", "color": NET_AMBER,
							"start": _v(1, 3), "end": _v(5, 1),
							"solution": _path([[1,3],[2,3],[3,3],[4,3],[5,3],[5,2],[5,1]]),
						},
						{
							"id": "dq1", "label": "DQ1", "color": NET_LIME,
							"start": _v(0, 4), "end": _v(5, 4),
							"solution": _path([[0,4],[0,5],[1,5],[2,5],[3,5],[4,5],[5,5],[5,4]]),
						},
					],
				},
			},
			{
				"id": "nvme_ssd",
				"name": "2TB NVMe Gen5 SSD",
				"part_type": "nvme_ssd",
				"rect": Rect2(214, 126, 150, 48),
				"layer": 1,
				"requires": ["laptop_mobo"],
				"start_rot": 270,
			},
			{
				"id": "wifi7_card",
				"name": "Wi-Fi 7 / BT Module",
				"part_type": "wifi_card",
				"rect": Rect2(382, 122, 108, 56),
				"layer": 1,
				"requires": ["laptop_mobo"],
				"start_rot": 90,
			},
			{
				"id": "vapor_cooler",
				"name": "Dual-Fan Vapor Cooler",
				"part_type": "vapor_cooler",
				"rect": Rect2(44, 30, 452, 82),
				"layer": 2,
				"requires": ["laptop_mobo"],
				"start_rot": 180,
			},
			{
				"id": "laptop_speakers",
				"name": "Acoustic Woofer Wings",
				"part_type": "speaker",
				"rect": Rect2(26, 212, 82, 148),
				"layer": 0,
				"requires": [],
				"start_rot": 90,
			},
			{
				"id": "trackpad_ctrl",
				"name": "Haptic Trackpad PCB",
				"part_type": "trackpad_board",
				"rect": Rect2(432, 212, 82, 148),
				"layer": 0,
				"requires": [],
				"start_rot": 270,
				"pcb_puzzle": {
					"title": "Haptic Trackpad Controller",
					"subtitle": "Restore 5V, SDA, INT & HAP traces around the touch controller.",
					"mask_color": Color(0.08, 0.28, 0.20, 1.0),
					"cols": 6,
					"rows": 5,
					"show_ghost_hint": false,
					"ic_blocks": [
						{"rect": Rect2i(2, 2, 2, 1), "label": "TCH"},
					],
					"obstacles": [_v(2,2), _v(3,2)],
					"nets": [
						{
							"id": "v5", "label": "5V", "color": NET_RED,
							"start": _v(0, 0), "end": _v(5, 1),
							"solution": _path([[0,0],[1,0],[2,0],[3,0],[4,0],[5,0],[5,1]]),
						},
						{
							"id": "sda", "label": "SDA", "color": NET_CYAN,
							"start": _v(0, 2), "end": _v(4, 2),
							"solution": _path([[0,2],[0,1],[1,1],[2,1],[3,1],[4,1],[4,2]]),
						},
						{
							"id": "hap", "label": "HAP", "color": NET_MAGENTA,
							"start": _v(1, 3), "end": _v(4, 3),
							"solution": _path([[1,3],[2,3],[3,3],[4,3]]),
						},
						{
							"id": "int", "label": "INT", "color": NET_AMBER,
							"start": _v(0, 3), "end": _v(5, 3),
							"solution": _path([[0,3],[0,4],[1,4],[2,4],[3,4],[4,4],[5,4],[5,3]]),
						},
					],
				},
			},
			{
				"id": "laptop_battery",
				"name": "99Wh 6-Cell Battery",
				"part_type": "laptop_battery",
				"rect": Rect2(120, 212, 300, 148),
				"layer": 1,
				"requires": ["laptop_mobo"],
				"start_rot": 180,
			},
		],
	}


# ============================================================================
# PROCEDURAL TRACE LAB GENERATOR (GUARANTEED SOLVABLE PCB PUZZLES)
# ============================================================================
static func generate_trace_lab_puzzle(difficulty: String, seed_val: int = -1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	if seed_val >= 0:
		rng.seed = seed_val
	else:
		rng.randomize()

	var cols := 6
	var rows := 6
	var target_nets := 4
	var min_path_len := 4
	var max_obstacles := 3
	var mask_palette := [
		Color(0.08, 0.30, 0.19, 1.0),
		Color(0.09, 0.18, 0.36, 1.0),
		Color(0.11, 0.12, 0.16, 1.0),
		Color(0.22, 0.12, 0.35, 1.0),
		Color(0.06, 0.24, 0.28, 1.0),
	]

	match difficulty:
		"easy":
			cols = 5; rows = 5; target_nets = 3; min_path_len = 4; max_obstacles = 2
		"medium":
			cols = 6; rows = 6; target_nets = 4; min_path_len = 5; max_obstacles = 3
		"hard":
			cols = 7; rows = 7; target_nets = 5; min_path_len = 6; max_obstacles = 4
		"expert":
			cols = 8; rows = 8; target_nets = 5; min_path_len = 7; max_obstacles = 6

	var label_pool := ["VCC", "CLK", "DATA", "BUS", "IRQ", "SDA", "PWR", "RF", "AUD"]
	var color_pool := [NET_RED, NET_CYAN, NET_AMBER, NET_LIME, NET_MAGENTA]

	for _attempt in range(60):
		var occupied: Dictionary = {}
		var nets: Array = []

		for n_idx in range(target_nets):
			var carved := _carve_random_path(rng, cols, rows, occupied, min_path_len, min_path_len + 5)
			if carved.is_empty():
				break
			for cell in carved:
				occupied[cell] = n_idx
			nets.append({
				"id": "net_%d" % n_idx,
				"label": label_pool[n_idx % label_pool.size()],
				"color": color_pool[n_idx % color_pool.size()],
				"start": carved[0],
				"end": carved[carved.size() - 1],
				"solution": carved,
			})

		if nets.size() == target_nets:
			var free_cells: Array[Vector2i] = []
			for y in range(rows):
				for x in range(cols):
					var c := Vector2i(x, y)
					if not occupied.has(c):
						free_cells.append(c)
			var obstacles: Array[Vector2i] = []
			var obs_count := mini(max_obstacles, free_cells.size())
			for _o in range(obs_count):
				var pick := rng.randi_range(0, free_cells.size() - 1)
				obstacles.append(free_cells[pick])
				free_cells.remove_at(pick)

			return {
				"title": "Trace Lab — %s %d×%d PCB" % [difficulty.capitalize(), cols, rows],
				"subtitle": "Connect all %d signal nets without crossing traces or damaged pads." % target_nets,
				"mask_color": mask_palette[rng.randi_range(0, mask_palette.size() - 1)],
				"cols": cols,
				"rows": rows,
				"show_ghost_hint": false,
				"ic_blocks": [],
				"obstacles": obstacles,
				"nets": nets,
			}

	# Fallback to verified level puzzle if RNG ever exhausts attempts
	return get_device("gamebuddy_dmg")["components"][0]["pcb_puzzle"]


static func _carve_random_path(
	rng: RandomNumberGenerator,
	cols: int,
	rows: int,
	occupied: Dictionary,
	min_len: int,
	max_len: int
) -> Array[Vector2i]:
	var free_starts: Array[Vector2i] = []
	for y in range(rows):
		for x in range(cols):
			var p := Vector2i(x, y)
			if not occupied.has(p):
				free_starts.append(p)
	if free_starts.is_empty():
		return []

	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for _try in range(28):
		var cur: Vector2i = free_starts[rng.randi_range(0, free_starts.size() - 1)]
		var path: Array[Vector2i] = [cur]
		var local_used: Dictionary = {cur: true}
		var target_len := rng.randi_range(min_len, max_len)

		while path.size() < target_len:
			var candidates: Array[Vector2i] = []
			for d in dirs:
				var nxt: Vector2i = cur + d
				if nxt.x < 0 or nxt.x >= cols or nxt.y < 0 or nxt.y >= rows:
					continue
				if occupied.has(nxt) or local_used.has(nxt):
					continue
				# Avoid self-touching (non-trivial paths) so the trace doesn't fold tightly on itself
				var adj_self := 0
				for d2 in dirs:
					var nb: Vector2i = nxt + d2
					if nb != cur and local_used.has(nb):
						adj_self += 1
				if adj_self == 0:
					candidates.append(nxt)
			if candidates.is_empty():
				break
			cur = candidates[rng.randi_range(0, candidates.size() - 1)]
			path.append(cur)
			local_used[cur] = true

		# Ensure endpoints aren't trivially adjacent
		if path.size() >= min_len:
			var dist := absi(path[0].x - path[path.size() - 1].x) + absi(path[0].y - path[path.size() - 1].y)
			if dist >= 2:
				return path
	return []


# ============================================================================
# PUZZLE INTEGRITY VALIDATOR (USED BY AUTOMATED TESTS)
# ============================================================================
static func validate_puzzle(puzzle: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var cols: int = int(puzzle.get("cols", 0))
	var rows: int = int(puzzle.get("rows", 0))
	var obs_set: Dictionary = {}
	for o in puzzle.get("obstacles", []):
		obs_set[o] = true

	var claimed: Dictionary = {}
	for net in puzzle.get("nets", []):
		var nid: String = str(net.get("id", "?"))
		var sol: Array = net.get("solution", [])
		if sol.size() < 2:
			errors.append("Net %s solution too short" % nid)
			continue
		if sol[0] != net["start"]:
			errors.append("Net %s start mismatch" % nid)
		if sol[sol.size() - 1] != net["end"]:
			errors.append("Net %s end mismatch" % nid)
		for i in range(sol.size()):
			var c: Vector2i = sol[i]
			if c.x < 0 or c.x >= cols or c.y < 0 or c.y >= rows:
				errors.append("Net %s cell out of bounds: %s" % [nid, str(c)])
			if obs_set.has(c):
				errors.append("Net %s overlaps obstacle at %s" % [nid, str(c)])
			if claimed.has(c):
				errors.append("Net %s collides with %s at %s" % [nid, str(claimed[c]), str(c)])
			claimed[c] = nid
			if i > 0:
				var prev: Vector2i = sol[i - 1]
				var manhattan := absi(c.x - prev.x) + absi(c.y - prev.y)
				if manhattan != 1:
					errors.append("Net %s non-orthogonal step %s -> %s" % [nid, str(prev), str(c)])
	return errors
