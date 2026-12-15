class_name MangaCatalog
extends RefCounted
## Master catalog of all 10 fake Manga series, rarity grades, issue profiles,
## condition tiers, advance hype brief templates, and resilient cover texture loading.

const RARITIES: Array[Dictionary] = [
	{
		"id": 0,
		"label": "COMMON",
		"short": "CMN",
		"mult": 1.00,
		"vol_mult": 0.88,
		"color": Color("#8FA4BD"),
		"holo": 0.0,
		"rainbow": 0.0,
		"weight": 26,
	},
	{
		"id": 1,
		"label": "UNCOMMON",
		"short": "UNC",
		"mult": 1.38,
		"vol_mult": 1.00,
		"color": Color("#38E096"),
		"holo": 0.16,
		"rainbow": 0.0,
		"weight": 24,
	},
	{
		"id": 2,
		"label": "RARE",
		"short": "RARE",
		"mult": 1.95,
		"vol_mult": 1.18,
		"color": Color("#3CA8FF"),
		"holo": 0.36,
		"rainbow": 0.08,
		"weight": 20,
	},
	{
		"id": 3,
		"label": "ULTRA RARE",
		"short": "UR",
		"mult": 2.85,
		"vol_mult": 1.38,
		"color": Color("#B96BFF"),
		"holo": 0.58,
		"rainbow": 0.35,
		"weight": 14,
	},
	{
		"id": 4,
		"label": "1ST-PRINT FOIL",
		"short": "FOIL",
		"mult": 4.25,
		"vol_mult": 1.60,
		"color": Color("#FFD24C"),
		"holo": 0.80,
		"rainbow": 0.62,
		"weight": 10,
	},
	{
		"id": 5,
		"label": "MYTHIC GRAIL",
		"short": "GRAIL",
		"mult": 6.40,
		"vol_mult": 1.85,
		"color": Color("#FF4785"),
		"holo": 0.96,
		"rainbow": 1.00,
		"weight": 6,
	},
]

const ISSUE_PROFILES: Array[Dictionary] = [
	{"code": "Vol. 1", "tag": "DEBUT #1", "mult": 1.65, "weight": 14, "is_key": true},
	{"code": "Vol. 0", "tag": "PREQUEL #0", "mult": 1.50, "weight": 10, "is_key": true},
	{"code": "FINAL VOL.", "tag": "SERIES FINALE", "mult": 1.45, "weight": 10, "is_key": true},
	{"code": "Vol. 50", "tag": "ANNIV. SPEC.", "mult": 1.32, "weight": 11, "is_key": true},
	{"code": "Vol. 12", "tag": "KEY ARC", "mult": 1.18, "weight": 15, "is_key": false},
	{"code": "Vol. 7", "tag": "TOURNAMENT ARC", "mult": 1.15, "weight": 14, "is_key": false},
	{"code": "Vol. 4", "tag": "STANDARD PRINT", "mult": 1.00, "weight": 18, "is_key": false},
	{"code": "Vol. 19", "tag": "MID-RUN ISSUE", "mult": 0.96, "weight": 16, "is_key": false},
	{"code": "Vol. 3 (2nd)", "tag": "REPRINT ED.", "mult": 0.80, "weight": 14, "is_key": false},
]

const CONDITIONS: Array[Dictionary] = [
	{"grade": "8.5 VF", "mult": 0.90, "weight": 14},
	{"grade": "9.2 NM", "mult": 1.00, "weight": 28},
	{"grade": "9.6 NM+", "mult": 1.08, "weight": 26},
	{"grade": "9.8 MINT", "mult": 1.16, "weight": 22},
	{"grade": "10.0 PRISTINE", "mult": 1.28, "weight": 10},
]

const SERIES: Array[Dictionary] = [
	{
		"id": &"katana_ramen",
		"ticker": "KNTR",
		"title": "KATANA RAMEN",
		"author": "Chef Kenji Blade",
		"imprint": "SHONEN NOODLE WEEKLY",
		"genre": "SHONEN BATTLE",
		"cover_path": "res://assets/covers/cover_katana_ramen.png",
		"accent": Color("#FF594F"),
		"secondary": Color("#FFD24C"),
		"base_price": 24.0,
		"volatility": 0.048,
		"synopsis": "To save his family's midnight ramen stall, hot-blooded chef Ren masters the forbidden 9-Broth Sword Style and duels billionaire soup syndicates.",
		"bull_briefs": [
			"Studio sakuga clip of the Ramen Dragon slash leaked online — anime greenlight imminent!",
			"400 Tokyo ramen chains announce official KATANA RAMEN collector bowl promo!",
			"Creator reveals secret Chapter 100 recipe arc — pre-orders exploding across Akihabara!",
		],
		"bear_briefs": [
			"Publisher announces surprise budget omnibus reprint flooding comic shelves!",
			"Rival dumpling battle manga steals Weekly Cover spot — hype cooling fast!",
		],
	},
	{
		"id": &"mecha_shiba",
		"ticker": "MCH9",
		"title": "MECHA SHIBA 9000",
		"author": "Barko Hideo",
		"imprint": "NEO-SHIBUYA MECHA PRESS",
		"genre": "CYBER MECHA",
		"cover_path": "res://assets/covers/cover_mecha_shiba.png",
		"accent": Color("#FF993B"),
		"secondary": Color("#FF3D5A"),
		"base_price": 30.0,
		"volatility": 0.054,
		"synopsis": "When orbital kaiju threaten Earth, humanity's last hope is Biscuit — a stubborn Shiba Inu wired into a 90-meter solar-powered war mech.",
		"bull_briefs": [
			"Life-size 1:1 Mecha Shiba statue spotted under tarps in Odaiba harbor!",
			"Premium chrome model kit sells out in 4 seconds — collectors hunting original volumes!",
			"Hollywood streaming giant bids for MECHA SHIBA animated movie trilogy!",
		],
		"bear_briefs": [
			"Author takes sudden 3-week dog-park hiatus — short sellers piling in!",
			"Warehouse misprint recall delays next volume launch!",
		],
	},
	{
		"id": &"slice_of_void",
		"ticker": "SLCE",
		"title": "SLICE OF VOID",
		"author": "Sora Boba",
		"imprint": "INDIE NEBULA COMIX",
		"genre": "COSMIC SLICE",
		"cover_path": "res://assets/covers/cover_slice_of_void.png",
		"accent": Color("#5DE6DF"),
		"secondary": Color("#D28BFF"),
		"base_price": 27.0,
		"volatility": 0.045,
		"synopsis": "Mina commutes to cram school aboard the Astral Yamanote Line, sipping taro boba while chatting with polite cosmic jellyfish between galaxies.",
		"bull_briefs": [
			"Lo-fi chillwave playlist featuring SLICE OF VOID hits 40M views overnight!",
			"Cult indie bookstore award names SLICE OF VOID Manga of the Year!",
			"Viral pastel boba cafe pop-up sparks huge collector rush on back-issues!",
		],
		"bear_briefs": [
			"Mass digital free-to-read weekend cuts into physical tankobon demand!",
			"Critics complain latest volume had 30 pages of silent space clouds!",
		],
	},
	{
		"id": &"turbo_tofu",
		"ticker": "DRFT",
		"title": "TURBO TOFU DRIFT",
		"author": "Takumi Soy",
		"imprint": "MIDNIGHT TOUGE YOUNG",
		"genre": "STREET RACING",
		"cover_path": "res://assets/covers/cover_turbo_tofu.png",
		"accent": Color("#38D6FF"),
		"secondary": Color("#FF8F38"),
		"base_price": 33.0,
		"volatility": 0.056,
		"synopsis": "Before sunrise every morning, teen courier Ken blasts down fog-drenched mountain hairpins at 180 km/h without spilling a single drop of silky tofu.",
		"bull_briefs": [
			"Iconic JDM automaker unveils official TURBO TOFU DRIFT special-edition coupe!",
			"Eurobeat soundtrack remix goes #1 worldwide — fans snapping up every issue!",
			"Arcade racing cabinet sequel revealed with limited manga cover cards!",
		],
		"bear_briefs": [
			"License dispute pauses overseas racing collab — traders taking profits!",
			"Cheap convenience-store reprint wave hits every station kiosk!",
		],
	},
	{
		"id": &"necro_barista",
		"ticker": "NECR",
		"title": "NECRO BARISTA",
		"author": "Gothika Roast",
		"imprint": "MIDNIGHT BREW SEINEN",
		"genre": "DARK FANTASY",
		"cover_path": "res://assets/covers/cover_necro_barista.png",
		"accent": Color("#2CE897"),
		"secondary": Color("#B86BFF"),
		"base_price": 38.0,
		"volatility": 0.060,
		"synopsis": "At 3:33 AM in a hidden Shinjuku alley, witch-barista Evelyn brews necromantic espresso that grants restless ghosts one last conversation.",
		"bull_briefs": [
			"Prestigious anime studio drops jaw-dropping 90-second NECRO BARISTA PV teaser!",
			"Spooky autumn cosplay trend floods Akiba — early print copies vanishing!",
			"Collector box-set with metallic tarot bookmarks leaked by distributor!",
		],
		"bear_briefs": [
			"Distributor dumps surplus convention stock onto secondary exchange!",
			"Rival occult cafe manga launches big ad blitz, siphoning hype!",
		],
	},
	{
		"id": &"cyber_shogun",
		"ticker": "SHGN",
		"title": "CYBER SHOGUN ZERO",
		"author": "Kuro Volt",
		"imprint": "AKIBA CYBER JUMP",
		"genre": "CYBER SAMURAI",
		"cover_path": "res://assets/covers/cover_cyber_shogun.png",
		"accent": Color("#FF3D8A"),
		"secondary": Color("#39E5FF"),
		"base_price": 44.0,
		"volatility": 0.064,
		"synopsis": "In rain-drenched Neo-Edo 2099, a rogue chrome ronin hunts corrupted corporate daimyos with an overclocked plasma nodachi.",
		"bull_briefs": [
			"AAA game studio hints at CYBER SHOGUN ZERO open-world RPG crossover!",
			"Rare signed variant cover fetches record sum at Shibuya auction house!",
			"Major anime streaming platform buys global exclusivity rights!",
		],
		"bear_briefs": [
			"Plot twist leak sparks heated forum debate — nervous holders dumping!",
			"Printing press doubles monthly run — scarcity premium shrinking!",
		],
	},
	{
		"id": &"galaxy_idol",
		"ticker": "NOVA",
		"title": "GALAXY IDOL NOVA",
		"author": "Stardust Miku",
		"imprint": "STARLIGHT SHOJO",
		"genre": "SPACE IDOL",
		"cover_path": "res://assets/covers/cover_galaxy_idol.png",
		"accent": Color("#FF66C4"),
		"secondary": Color("#FFD24C"),
		"base_price": 41.0,
		"volatility": 0.062,
		"synopsis": "Pop prodigy Nova unites warring star systems by staging zero-gravity holographic concerts powered by pure orbital harmony.",
		"bull_briefs": [
			"Virtual hologram dome concert sells 80,000 tickets — manga volume hype rockets!",
			"Chart-topping J-pop star posts photo reading GALAXY IDOL NOVA backstage!",
			"Limited glitter-foil promo obi-strip drives collectors into a buying frenzy!",
		],
		"bear_briefs": [
			"Rival idol franchise announces surprise tour — fans rotating wallets!",
			"Merchandise delay dampens short-term collector sentiment!",
		],
	},
	{
		"id": &"abyssal_fishing",
		"ticker": "ABYS",
		"title": "ABYSSAL FISHING CLUB",
		"author": "Captain Krill",
		"imprint": "DEEP TIDE SHONEN",
		"genre": "ELDRITCH SEA",
		"cover_path": "res://assets/covers/cover_abyssal_fishing.png",
		"accent": Color("#2BE4C5"),
		"secondary": Color("#FFE04F"),
		"base_price": 48.0,
		"volatility": 0.068,
		"synopsis": "Three high-school fishing club misfits accidentally cast their carbon-fiber rods into a glowing ocean trench teeming with ancient cosmic leviathans.",
		"bull_briefs": [
			"Mind-blowing Leviathan Arc double-page spread trends #1 across social media!",
			"Aquarium collab & limited tackle-box collector edition announced!",
			"Famous manga director praises ABYSSAL FISHING CLUB as generational masterpiece!",
		],
		"bear_briefs": [
			"2-week golden week break stalls chapter buzz — dips incoming!",
			"Bulk used bookstore estate lot floods the floor with extra copies!",
		],
	},
	{
		"id": &"chrono_alchemist",
		"ticker": "CHRN",
		"title": "CHRONO ALCHEMIST",
		"author": "Tick-Tock Mori",
		"imprint": "ROYAL BRASS FANTASY",
		"genre": "STEAMPUNK RPG",
		"cover_path": "res://assets/covers/cover_chrono_alchemist.png",
		"accent": Color("#FFD24C"),
		"secondary": Color("#E05353"),
		"base_price": 58.0,
		"volatility": 0.072,
		"synopsis": "Clockwork scholar Aurelius rewinds fractured centuries using forbidden brass astrolabes to prevent the Grand Library from erasing history.",
		"bull_briefs": [
			"Symphony orchestra announces CHRONO ALCHEMIST world tour & hardcover vault!",
			"Early printings confirmed out-of-print — collector scarcity sky-high!",
			"Prestige anime adaptation confirmed for 24-episode prime-time run!",
		],
		"bear_briefs": [
			"Collector's pocket paperback edition announced at half price!",
			"Whale syndicate liquidates vault holdings — sharp dip ahead!",
		],
	},
	{
		"id": &"dragon_emperor",
		"ticker": "DRGN",
		"title": "DRAGON EMPEROR",
		"author": "Kurogane Ryuu",
		"imprint": "IMPERIAL GRAIL PRESS",
		"genre": "MYTHIC SHONEN",
		"cover_path": "res://assets/covers/cover_dragon_emperor.png",
		"accent": Color("#FF477E"),
		"secondary": Color("#FFC93C"),
		"base_price": 76.0,
		"volatility": 0.080,
		"synopsis": "Beneath a shattered crimson moon, the last mortal blade-bearer challenges the Celestial Obsidian Dragon to reclaim the stolen sky.",
		"bull_briefs": [
			"LEGENDARY AUCTION: Mint copy breaks all-time Tokyo Manga Exchange price record!",
			"Final Battle theatrical movie teaser crashes ticket servers nationwide!",
			"Author announces definitive grand finale — collector mania ignites!",
		],
		"bear_briefs": [
			"Speculator bubble warning — whale brokers preparing rapid sell-off!",
			"Surprise 10th-Anniversary box reprint shakes scarce back-issue prices!",
		],
	},
]

static var _texture_cache: Dictionary = {}


static func get_series_count() -> int:
	return SERIES.size()


static func get_series_by_id(series_id: StringName) -> Dictionary:
	for s in SERIES:
		if s["id"] == series_id:
			return s
	return SERIES[0]


static func get_series_by_index(idx: int) -> Dictionary:
	if SERIES.is_empty():
		return {}
	return SERIES[posmod(idx, SERIES.size())]


static func get_rarity(rarity_id: int) -> Dictionary:
	var clamped: int = clampi(rarity_id, 0, RARITIES.size() - 1)
	return RARITIES[clamped]


static func pick_weighted_rarity(rng: RandomNumberGenerator, grail_bonus_level: int = 0, day_num: int = 1) -> Dictionary:
	var total_w: float = 0.0
	var weights: Array[float] = []
	var high_boost: float = 1.0 + float(grail_bonus_level) * 0.28 + float(maxi(0, day_num - 1)) * 0.16
	for r in RARITIES:
		var w: float = float(r["weight"])
		var rid: int = int(r["id"])
		if rid >= 3:
			w *= high_boost
		elif rid == 0:
			w *= maxf(0.45, 1.0 - float(grail_bonus_level) * 0.08)
		weights.append(w)
		total_w += w
	var roll: float = rng.randf() * total_w
	var acc: float = 0.0
	for i in range(RARITIES.size()):
		acc += weights[i]
		if roll <= acc:
			return RARITIES[i]
	return RARITIES[0]


static func pick_weighted_issue(rng: RandomNumberGenerator, prefer_key: bool = false) -> Dictionary:
	var total_w: float = 0.0
	var weights: Array[float] = []
	for p in ISSUE_PROFILES:
		var w: float = float(p["weight"])
		if prefer_key and bool(p["is_key"]):
			w *= 1.65
		weights.append(w)
		total_w += w
	var roll: float = rng.randf() * total_w
	var acc: float = 0.0
	for i in range(ISSUE_PROFILES.size()):
		acc += weights[i]
		if roll <= acc:
			return ISSUE_PROFILES[i]
	return ISSUE_PROFILES[0]


static func pick_weighted_condition(rng: RandomNumberGenerator, rarity_id: int) -> Dictionary:
	var total_w: float = 0.0
	var weights: Array[float] = []
	for i in range(CONDITIONS.size()):
		var w: float = float(CONDITIONS[i]["weight"])
		if rarity_id >= 4 and i >= 3:
			w *= 1.5
		weights.append(w)
		total_w += w
	var roll: float = rng.randf() * total_w
	var acc: float = 0.0
	for i in range(CONDITIONS.size()):
		acc += weights[i]
		if roll <= acc:
			return CONDITIONS[i]
	return CONDITIONS[1]


static func get_cover_texture(series_id: StringName) -> Texture2D:
	if _texture_cache.has(series_id):
		return _texture_cache[series_id] as Texture2D

	var s: Dictionary = get_series_by_id(series_id)
	var path: String = str(s.get("cover_path", ""))
	var tex: Texture2D = null

	if not path.is_empty():
		if ResourceLoader.exists(path):
			var loaded: Resource = ResourceLoader.load(path)
			if loaded is Texture2D:
				tex = loaded as Texture2D
		if tex == null:
			var abs_path: String = ProjectSettings.globalize_path(path)
			if FileAccess.file_exists(abs_path):
				var img := Image.new()
				if img.load(abs_path) == OK:
					tex = ImageTexture.create_from_image(img)

	if tex == null:
		tex = _build_fallback_cover(s)

	_texture_cache[series_id] = tex
	return tex


static func _build_fallback_cover(series: Dictionary) -> ImageTexture:
	var w: int = 240
	var h: int = 360
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var c1: Color = series.get("accent", Color("#FF3D8A")) as Color
	var c2: Color = series.get("secondary", Color("#39E5FF")) as Color
	var deep := Color("#0D1220")
	for y in range(h):
		var ty: float = float(y) / float(h - 1)
		for x in range(w):
			var tx: float = float(x) / float(w - 1)
			var dx: float = tx - 0.5
			var dy: float = ty - 0.52
			var rad: float = sqrt(dx * dx + dy * dy)
			var rays: float = 0.5 + 0.5 * sin(atan2(dy, dx) * 14.0)
			var base: Color = deep.lerp(c1.darkened(0.35), clampf(1.0 - rad * 1.35, 0.0, 1.0))
			base = base.lerp(c2, rays * 0.22 * clampf(1.2 - rad * 1.4, 0.0, 1.0))
			if x < 6 or x >= w - 6 or y < 6 or y >= h - 6:
				base = c1.lightened(0.25)
			img.set_pixel(x, y, base)
	return ImageTexture.create_from_image(img)
