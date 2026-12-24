class_name RoomData
extends RefCounted
## Catalog of all 18 Interactive Sound-Emitting Objects in the Home Office:
## - 12 Noisy Office Clutter items (clearing these raises Calmness & lets golden sunlight pour in!)
## - 6 Mindful Minimalist Sound Anchors (keep any subset to sculpt your own minimalist soundscape!)

const OBJECTS := [
	# ===================== 12 NOISY OFFICE CLUTTER ITEMS =====================
	{
		"id": "fluorescent",
		"name": "Flickering Fluorescent Tube",
		"sound_tag": "120Hz Ballast Buzz",
		"category": "clutter",
		"audio": "res://assets/audio/fluorescent_buzz.wav",
		"default_vol": 0.48,
		"start_present": true,
		"pos": Vector2(0.50, 0.075),
		"size": Vector2(0.26, 0.065),
		"noise_weight": 1.15,
		"remove_msg": "The harsh fluorescent hum falls silent.",
	},
	{
		"id": "city_traffic",
		"name": "Open Street Window",
		"sound_tag": "Traffic & Distant Horns",
		"category": "clutter",
		"audio": "res://assets/audio/city_traffic.wav",
		"default_vol": 0.56,
		"start_present": true,
		"pos": Vector2(0.47, 0.30),
		"size": Vector2(0.24, 0.24),
		"noise_weight": 1.35,
		"remove_msg": "You gently latch the window shut against the city roar.",
	},
	{
		"id": "loud_clock",
		"name": "Cheap Quartz Wall Clock",
		"sound_tag": "Anxious 1s Tick-Tock",
		"category": "clutter",
		"audio": "res://assets/audio/loud_clock.wav",
		"default_vol": 0.50,
		"start_present": true,
		"pos": Vector2(0.22, 0.24),
		"size": Vector2(0.085, 0.13),
		"noise_weight": 0.90,
		"remove_msg": "Time stops hurrying you.",
	},
	{
		"id": "neon_sign",
		"name": "Buzzing 'HUSTLE' Neon Sign",
		"sound_tag": "Electrical Transformer Hum",
		"category": "clutter",
		"audio": "res://assets/audio/neon_hum.wav",
		"default_vol": 0.42,
		"start_present": true,
		"pos": Vector2(0.76, 0.21),
		"size": Vector2(0.16, 0.09),
		"noise_weight": 1.05,
		"remove_msg": "No more neon urgency glowing on the wall.",
	},
	{
		"id": "tv_news",
		"name": "Corner News Monitor",
		"sound_tag": "Muffled Broadcast Chatter",
		"category": "clutter",
		"audio": "res://assets/audio/tv_mumble.wav",
		"default_vol": 0.52,
		"start_present": true,
		"pos": Vector2(0.84, 0.37),
		"size": Vector2(0.14, 0.13),
		"noise_weight": 1.25,
		"remove_msg": "The endless news chatter fades into stillness.",
	},
	{
		"id": "printer",
		"name": "Noisy Inkjet Printer",
		"sound_tag": "Stepper Motor Whine",
		"category": "clutter",
		"audio": "res://assets/audio/printer_whine.wav",
		"default_vol": 0.46,
		"start_present": true,
		"pos": Vector2(0.17, 0.44),
		"size": Vector2(0.14, 0.11),
		"noise_weight": 1.00,
		"remove_msg": "Cleared the jamming printer and scattered paper stack.",
	},
	{
		"id": "coffee_maker",
		"name": "Sputtering Coffee Machine",
		"sound_tag": "Percolator Gurgle & Hiss",
		"category": "clutter",
		"audio": "res://assets/audio/coffee_gurgle.wav",
		"default_vol": 0.45,
		"start_present": true,
		"pos": Vector2(0.10, 0.59),
		"size": Vector2(0.095, 0.13),
		"noise_weight": 0.90,
		"remove_msg": "Unplugged the sputtering drip maker.",
	},
	{
		"id": "mini_fridge",
		"name": "Rattling Mini-Fridge",
		"sound_tag": "60Hz Compressor Drone",
		"category": "clutter",
		"audio": "res://assets/audio/fridge_hum.wav",
		"default_vol": 0.54,
		"start_present": true,
		"pos": Vector2(0.10, 0.78),
		"size": Vector2(0.12, 0.20),
		"noise_weight": 1.15,
		"remove_msg": "The deep floorboard vibration finally ceases.",
	},
	{
		"id": "smartphone",
		"name": "Buzzing Smartphone",
		"sound_tag": "Notification Pings & Buzz",
		"category": "clutter",
		"audio": "res://assets/audio/phone_pings.wav",
		"default_vol": 0.52,
		"start_present": true,
		"pos": Vector2(0.32, 0.625),
		"size": Vector2(0.065, 0.06),
		"noise_weight": 1.20,
		"remove_msg": "Tucked the buzzing phone out of sight.",
	},
	{
		"id": "keyboard_rig",
		"name": "Work Monitor & Clicky Keyboard",
		"sound_tag": "Key Clatter & Work Pings",
		"category": "clutter",
		"audio": "res://assets/audio/keyboard_chatter.wav",
		"default_vol": 0.52,
		"start_present": true,
		"pos": Vector2(0.52, 0.565),
		"size": Vector2(0.20, 0.175),
		"noise_weight": 1.30,
		"remove_msg": "Cleared the glaring screen and tangled wires from your desk.",
	},
	{
		"id": "desk_fan",
		"name": "Wheezing Plastic Desk Fan",
		"sound_tag": "Choppy Blade Flutter",
		"category": "clutter",
		"audio": "res://assets/audio/desk_fan.wav",
		"default_vol": 0.48,
		"start_present": true,
		"pos": Vector2(0.78, 0.575),
		"size": Vector2(0.105, 0.145),
		"noise_weight": 0.95,
		"remove_msg": "Stopped the rattling oscillating fan.",
	},
	{
		"id": "pc_tower",
		"name": "Loud Gaming PC Tower",
		"sound_tag": "High-RPM Cooling Whir",
		"category": "clutter",
		"audio": "res://assets/audio/pc_fan_whir.wav",
		"default_vol": 0.55,
		"start_present": true,
		"pos": Vector2(0.84, 0.77),
		"size": Vector2(0.105, 0.21),
		"noise_weight": 1.20,
		"remove_msg": "Powered down the roaring PC fans and blinking LEDs.",
	},

	# ===================== 6 MINDFUL MINIMALIST SOUND ANCHORS =====================
	{
		"id": "window_rain",
		"name": "Rain on Closed Glass",
		"sound_tag": "Soft Window Raindrops",
		"category": "calm",
		"audio": "res://assets/audio/window_rain.wav",
		"default_vol": 0.65,
		"start_present": true,
		"pos": Vector2(0.47, 0.30),
		"size": Vector2(0.24, 0.24),
		"noise_weight": 0.0,
		"remove_msg": "Cleared the rain clouds to pure quiet sky.",
	},
	{
		"id": "kettle_steam",
		"name": "Ceramic Tea Kettle",
		"sound_tag": "Whispering Tea Steam",
		"category": "calm",
		"audio": "res://assets/audio/kettle_steam.wav",
		"default_vol": 0.52,
		"start_present": true,
		"pos": Vector2(0.255, 0.60),
		"size": Vector2(0.085, 0.095),
		"noise_weight": 0.0,
		"remove_msg": "Set the ceramic tea kettle gently aside.",
	},
	{
		"id": "candle",
		"name": "Beeswax Desk Candle",
		"sound_tag": "Warm Hushed Flame",
		"category": "calm",
		"audio": "res://assets/audio/candle_hush.wav",
		"default_vol": 0.55,
		"start_present": true,
		"pos": Vector2(0.415, 0.605),
		"size": Vector2(0.06, 0.085),
		"noise_weight": 0.0,
		"remove_msg": "Snuffed the warm beeswax candle.",
	},
	{
		"id": "desk_fountain",
		"name": "Bamboo Desk Fountain",
		"sound_tag": "Crystalline Water Trickle",
		"category": "calm",
		"audio": "res://assets/audio/desk_fountain.wav",
		"default_vol": 0.56,
		"start_present": false,
		"pos": Vector2(0.67, 0.59),
		"size": Vector2(0.095, 0.105),
		"noise_weight": 0.0,
		"remove_msg": "Stilled the tabletop bamboo fountain.",
	},
	{
		"id": "vinyl_player",
		"name": "Vintage Vinyl Turntable",
		"sound_tag": "Warm Crackle & Soft Chords",
		"category": "calm",
		"audio": "res://assets/audio/vinyl_warmth.wav",
		"default_vol": 0.60,
		"start_present": false,
		"pos": Vector2(0.70, 0.39),
		"size": Vector2(0.125, 0.095),
		"noise_weight": 0.0,
		"remove_msg": "Lifted the needle from the spinning record.",
	},
	{
		"id": "window_chime",
		"name": "Brass Window Wind Chime",
		"sound_tag": "Sparse Airy Chimes",
		"category": "calm",
		"audio": "res://assets/audio/window_chime.wav",
		"default_vol": 0.52,
		"start_present": false,
		"pos": Vector2(0.605, 0.255),
		"size": Vector2(0.065, 0.14),
		"noise_weight": 0.0,
		"remove_msg": "Unhooked the hanging brass chime.",
	},
]


static func get_obj(oid: String) -> Dictionary:
	for o in OBJECTS:
		if String(o["id"]) == oid:
			return o
	return {}


static func get_total_clutter_weight() -> float:
	var s: float = 0.0
	for o in OBJECTS:
		if String(o["category"]) == "clutter":
			s += float(o["noise_weight"])
	return maxf(0.001, s)


static func get_calmness_title(calm_01: float, total_active: int) -> String:
	if total_active == 0:
		return "Pure Sunlit Silence"
	if calm_01 < 0.20:
		return "Overstimulated Office"
	if calm_01 < 0.45:
		return "Clearing the Static"
	if calm_01 < 0.72:
		return "Breathing Room"
	if calm_01 < 0.99:
		return "Quiet Intention"
	return "Curated Minimalist Sanctuary"
