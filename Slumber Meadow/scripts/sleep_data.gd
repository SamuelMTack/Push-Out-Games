class_name SleepData
extends RefCounted
## Static Catalog of Slumber Meadow Companions, Cozy Comfort Upgrades,
## Guided Sleep Breathing Cadences, REM Sleep Stages, and Celestial Night Palettes.

# 12 Living Meadow Companions (each physically enriches the animated moonlit scene!)
const COMPANIONS := [
	{
		"id": "meadow_sheep",
		"name": "Woolly Meadow Sheep",
		"icon": "🐑",
		"base_cost": 12.0,
		"growth": 1.15,
		"base_dps": 0.65,
		"desc": "Plump velvet-fleece sheep hopping slowly over the mossy fence one by one.",
	},
	{
		"id": "barn_cat",
		"name": "Purring Fence Cat",
		"icon": "🐈",
		"base_cost": 65.0,
		"growth": 1.16,
		"base_dps": 2.4,
		"desc": "A warm ginger cat curled atop the fence post, purring softly in steady rhythm.",
	},
	{
		"id": "firefly_jar",
		"name": "Glowing Firefly Jar",
		"icon": "✨",
		"base_cost": 260.0,
		"growth": 1.16,
		"base_dps": 8.5,
		"desc": "Releases sleepy amber fireflies weaving lazy figure-eights across the tall grass.",
	},
	{
		"id": "rain_window",
		"name": "Attic Rain Mist",
		"icon": "🌧",
		"base_cost": 1050.0,
		"growth": 1.17,
		"base_dps": 28.0,
		"desc": "Drifts silver drizzle across the twilight meadow like rain on a warm wooden roof.",
	},
	{
		"id": "willow_chime",
		"name": "Wind-Chime Willow",
		"icon": "🌿",
		"base_cost": 4200.0,
		"growth": 1.17,
		"base_dps": 92.0,
		"desc": "A weeping moon-willow swaying gently, brushing wooden wind chimes in the night breeze.",
	},
	{
		"id": "paper_lantern",
		"name": "Floating Paper Lanterns",
		"icon": "🏮",
		"base_cost": 16500.0,
		"growth": 1.18,
		"base_dps": 295.0,
		"desc": "Warm amber sky lanterns rising effortlessly into the quiet starfield.",
	},
	{
		"id": "dream_brook",
		"name": "Origami Brook Boats",
		"icon": "⛵",
		"base_cost": 64000.0,
		"growth": 1.18,
		"base_dps": 960.0,
		"desc": "Tiny glowing paper boats gliding downstream carrying whispered lullabies.",
	},
	{
		"id": "music_box",
		"name": "Grandmother's Music Box",
		"icon": "🎵",
		"base_cost": 250000.0,
		"growth": 1.18,
		"base_dps": 3100.0,
		"desc": "A tarnished brass wind-up moon box chiming soft pentatonic echoes.",
	},
	{
		"id": "constellation",
		"name": "Starlight Constellation",
		"icon": "✦",
		"base_cost": 980000.0,
		"growth": 1.19,
		"base_dps": 10200.0,
		"desc": "Delicate silver threads slowly tracing slumbering constellations overhead.",
	},
	{
		"id": "cloud_flock",
		"name": "Cloud-Pillow Flock",
		"icon": "☁",
		"base_cost": 3900000.0,
		"growth": 1.19,
		"base_dps": 34500.0,
		"desc": "Weightless sheep-shaped cumulus pillows drifting slowly across the crescent moon.",
	},
	{
		"id": "dream_whale",
		"name": "Celestial Dream Whale",
		"icon": "🐋",
		"base_cost": 16000000.0,
		"growth": 1.20,
		"base_dps": 118000.0,
		"desc": "A gentle translucent starlight whale swimming silently through the upper cosmos.",
	},
	{
		"id": "astral_glass",
		"name": "Astral Sandglass",
		"icon": "⏳",
		"base_cost": 68000000.0,
		"growth": 1.20,
		"base_dps": 410000.0,
		"desc": "Pours luminous golden sleep dust into eternity while the whole world rests.",
	},
]

# 14 Cozy Comfort & Lullaby One-Time Upgrades
const COMFORTS := [
	{"id": "soft_pillow", "name": "Down Feather Pillow", "cost": 35.0, "type": "global", "val": 1.35, "desc": "All Dream Dew +35%."},
	{"id": "chamomile_tea", "name": "Warm Chamomile Tea", "cost": 140.0, "type": "stillness_cap", "val": 1.0, "desc": "Raises Stillness Relaxation Aura cap by +1.0× (rewards not clicking!)."},
	{"id": "wool_blanket", "name": "Heavy Weighted Blanket", "cost": 480.0, "type": "global", "val": 1.45, "desc": "Warm, cocooning pressure. All Dream Dew +45%."},
	{"id": "lavender_sachet", "name": "Lavender Pillow Sachet", "cost": 1400.0, "type": "sheep_mult", "val": 2.0, "desc": "Each leaping sheep yields 2× Dream Dew & gentler golden dust."},
	{"id": "flannel_sheets", "name": "Brushed Flannel Sheets", "cost": 4600.0, "type": "global", "val": 1.50, "desc": "Fresh out of the dryer. All Dream Dew +50%."},
	{"id": "deep_exhale", "name": "Slow Exhale Cadence", "cost": 12500.0, "type": "breath_mult", "val": 1.60, "desc": "Guided breathing halo waves grant +60% stronger Serenity."},
	{"id": "cedar_attic", "name": "Cedar Shingle Attic", "cost": 38000.0, "type": "global", "val": 1.60, "desc": "Muffles every sharp sound into soft rain warmth. All Dew +60%."},
	{"id": "warm_milk", "name": "Honeyed Warm Milk", "cost": 115000.0, "type": "stillness_cap", "val": 1.5, "desc": "Raises Stillness Aura cap by another +1.5× while resting hands-free."},
	{"id": "moon_curtain", "name": "Velvet Moonbeam Curtain", "cost": 360000.0, "type": "global", "val": 1.75, "desc": "Filters night light into pure warm amber. All Dew +75%."},
	{"id": "sheep_bell", "name": "Felt-Wrapped Shepherd Bell", "cost": 1100000.0, "type": "sheep_mult", "val": 2.5, "desc": "Every counting sheep leap yields 2.5× Dream Dew."},
	{"id": "catnip_hearth", "name": "Sun-Warmed Hearth Rug", "cost": 3400000.0, "type": "global", "val": 2.0, "desc": "Doubles all Dream Dew across the entire slumbering meadow."},
	{"id": "lucid_journal", "name": "Starlit Dream Journal", "cost": 12000000.0, "type": "offline_mult", "val": 1.50, "desc": "Overnight offline sleep rewards increased by +50%."},
	{"id": "cloud_duvet", "name": "Cumulus Cloud Duvet", "cost": 45000000.0, "type": "stillness_cap", "val": 2.0, "desc": "Raises Stillness Aura cap by +2.0× — ultimate weightless drift."},
	{"id": "eternal_lullaby", "name": "Cradle of Quiet Stars", "cost": 180000000.0, "type": "global", "val": 2.5, "desc": "2.5× all Dream Dew as the entire cosmos hums you to sleep."},
]

# Guided Sleep Breathing Cadences (inhale, hold, exhale, rest in seconds)
const BREATHING_MODES := [
	{"id": 0, "label": "4-7-8 Deep Sleep", "inhale": 4.0, "hold": 7.0, "exhale": 8.0, "rest": 1.0, "desc": "Dr. Weil's parasympathetic sleep breath (4s in · 7s hold · 8s slow exhale)."},
	{"id": 1, "label": "4-4-6 Box Calm", "inhale": 4.0, "hold": 4.0, "exhale": 6.0, "rest": 2.0, "desc": "Gentle slowing cadence for unwinding a busy mind."},
	{"id": 2, "label": "Free Drift (Moon Pulse)", "inhale": 5.5, "hold": 0.5, "exhale": 6.5, "rest": 0.5, "desc": "Silent slow moon glow without text prompts."},
]

# 5 Low-Blue-Light Sleep Sky Palettes (unlock more through REM Drift!)
const SKY_PALETTES := [
	{
		"id": "indigo",
		"name": "Midnight Indigo",
		"pearls_req": 0,
		"sky_top": Color(0.035, 0.045, 0.105),
		"sky_mid": Color(0.075, 0.095, 0.195),
		"sky_horizon": Color(0.145, 0.145, 0.260),
		"hill_far": Color(0.070, 0.085, 0.165),
		"hill_mid": Color(0.055, 0.078, 0.140),
		"hill_near": Color(0.045, 0.068, 0.112),
		"moon_col": Color(0.99, 0.90, 0.68),
		"accent": Color(0.92, 0.78, 0.52),
	},
	{
		"id": "candle",
		"name": "Candlelit Hearth",
		"pearls_req": 0,
		"sky_top": Color(0.055, 0.032, 0.042),
		"sky_mid": Color(0.125, 0.068, 0.072),
		"sky_horizon": Color(0.245, 0.135, 0.105),
		"hill_far": Color(0.115, 0.068, 0.070),
		"hill_mid": Color(0.092, 0.055, 0.058),
		"hill_near": Color(0.070, 0.042, 0.046),
		"moon_col": Color(1.0, 0.84, 0.56),
		"accent": Color(0.98, 0.72, 0.42),
	},
	{
		"id": "lavender",
		"name": "Lavender Mist",
		"pearls_req": 1,
		"sky_top": Color(0.058, 0.042, 0.115),
		"sky_mid": Color(0.125, 0.095, 0.215),
		"sky_horizon": Color(0.220, 0.165, 0.295),
		"hill_far": Color(0.105, 0.082, 0.185),
		"hill_mid": Color(0.082, 0.068, 0.148),
		"hill_near": Color(0.062, 0.052, 0.118),
		"moon_col": Color(0.98, 0.92, 0.80),
		"accent": Color(0.84, 0.72, 0.96),
	},
	{
		"id": "aurora",
		"name": "Aurora Slumber",
		"pearls_req": 3,
		"sky_top": Color(0.025, 0.062, 0.095),
		"sky_mid": Color(0.055, 0.135, 0.165),
		"sky_horizon": Color(0.115, 0.210, 0.220),
		"hill_far": Color(0.048, 0.105, 0.130),
		"hill_mid": Color(0.038, 0.085, 0.105),
		"hill_near": Color(0.028, 0.065, 0.082),
		"moon_col": Color(0.92, 0.98, 0.88),
		"accent": Color(0.58, 0.88, 0.80),
	},
	{
		"id": "velvet",
		"name": "Deep Space Velvet",
		"pearls_req": 6,
		"sky_top": Color(0.018, 0.018, 0.036),
		"sky_mid": Color(0.042, 0.036, 0.072),
		"sky_horizon": Color(0.085, 0.065, 0.120),
		"hill_far": Color(0.038, 0.034, 0.064),
		"hill_mid": Color(0.030, 0.026, 0.052),
		"hill_near": Color(0.022, 0.020, 0.038),
		"moon_col": Color(0.96, 0.88, 0.72),
		"accent": Color(0.88, 0.78, 0.58),
	},
]

const REM_STAGES := [
	"Stage I · Quiet Twilight",
	"Stage II · Heavy Eyelids",
	"Stage III · Slow-Wave Drift",
	"Stage IV · Deep Velvet Slumber",
	"Stage V · Lucid Cloud Sanctuary",
	"Stage VI · Astral Cradle",
]

# Soft bedtime whispers shown quietly when breathing or resting
const WHISPERS := [
	"Unclench your jaw... let your shoulders drop.",
	"There is nowhere you need to be right now.",
	"Let each thought drift by like a wool cloud.",
	"Follow the soft rise and fall of the moon.",
	"Heavy eyelids... warm blanket... quiet breath.",
	"Every leaping sheep carries away one worry.",
	"You don't need to click. Stillness gathers more.",
	"Breathe out longer than you breathed in.",
	"Soften the muscles behind your eyes.",
	"Let the night hold everything until morning.",
]


static func get_palette(pid: String) -> Dictionary:
	for p in SKY_PALETTES:
		if String(p["id"]) == pid:
			return p
	return SKY_PALETTES[0]


static func format_num(v: float) -> String:
	if v < 1000.0:
		if v < 10.0:
			return "%.1f" % v
		return str(int(floor(v)))
	var suffixes := ["", "K", "M", "B", "T", "Qa", "Qi"]
	var idx: int = 0
	var val: float = v
	while val >= 1000.0 and idx < suffixes.size() - 1:
		val /= 1000.0
		idx += 1
	return "%.2f%s" % [val, suffixes[idx]]
