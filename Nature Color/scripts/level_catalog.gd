class_name LevelCatalog
extends RefCounted

const CHAPTERS := [
	{
		"index": 0,
		"name": "Sunny Meadows",
		"tier": "Beginner",
		"accent": Color("#5CA85B"),
		"desc": "Simple hills, blossoms, clouds & sunlit orchards",
	},
	{
		"index": 1,
		"name": "Whispering Woods",
		"tier": "Easy",
		"accent": Color("#3A7D44"),
		"desc": "Pine clearings, woodland tents, owls & autumn leaves",
	},
	{
		"index": 2,
		"name": "Lakes & Shores",
		"tier": "Moderate",
		"accent": Color("#3888B5"),
		"desc": "Lily ponds, coastal lighthouses, waterfalls & reefs",
	},
	{
		"index": 3,
		"name": "Mountain Peaks",
		"tier": "Challenging",
		"accent": Color("#6C63A8"),
		"desc": "Alpine sunrises, red canyons, glaciers & balloons",
	},
	{
		"index": 4,
		"name": "Botanical & Wildlife",
		"tier": "Intricate",
		"accent": Color("#C95D42"),
		"desc": "Monarch mosaics, hummingbirds, sea turtles & bouquets",
	},
	{
		"index": 5,
		"name": "Grand Vistas",
		"tier": "Master",
		"accent": Color("#C78D24"),
		"desc": "Auroras, Zen gardens, treehouses & botanical mandalas",
	},
]

# Master Nature Studio Swatches (36 curated artist pigments for Free-Coloring tab)
const STUDIO_SWATCHES := [
	# Sky & Water
	Color("#D6F0FF"), Color("#8ED0F5"), Color("#4FA3D9"), Color("#2E6BA8"), Color("#1E3C72"), Color("#14224A"),
	# Meadow & Pine Greens
	Color("#CDE89B"), Color("#8FD16A"), Color("#56AB54"), Color("#2E7D47"), Color("#1F5738"), Color("#709B7E"),
	# Sun & Autumn Ochres
	Color("#FFF2A6"), Color("#FFD44D"), Color("#F5A623"), Color("#E67629"), Color("#C84E28"), Color("#8C3B2B"),
	# Floral & Sunset Pinks/Purples
	Color("#FFD1DC"), Color("#F48FB1"), Color("#E85D75"), Color("#C23B5A"), Color("#9E77C9"), Color("#5E4B8B"),
	# Earth, Sand & Bark
	Color("#F6E4C1"), Color("#E0BE86"), Color("#BD8F5E"), Color("#8E5F3E"), Color("#63402A"), Color("#4A3224"),
	# Stone, Cloud & Snow Neutrals
	Color("#FFFFFF"), Color("#EBF1F5"), Color("#C7D3DC"), Color("#8F9FA9"), Color("#58656E"), Color("#2F383F"),
]

const LEVELS := [
	# CHAPTER 1: SUNNY MEADOWS (1-10)
	{"id": 1, "chapter": 0, "title": "Morning Hill", "subtitle": "First sunlit meadow"},
	{"id": 2, "chapter": 0, "title": "Lone Daisy", "subtitle": "Simple meadow bloom"},
	{"id": 3, "chapter": 0, "title": "Rainbow Clouds", "subtitle": "After a spring shower"},
	{"id": 4, "chapter": 0, "title": "Rolling Pastures", "subtitle": "Winding country lane"},
	{"id": 5, "chapter": 0, "title": "Tulip Trio", "subtitle": "Three spring tulips"},
	{"id": 6, "chapter": 0, "title": "Red Toadstool", "subtitle": "Spotted garden mushroom"},
	{"id": 7, "chapter": 0, "title": "Clover & Bee", "subtitle": "Busy meadow polinator"},
	{"id": 8, "chapter": 0, "title": "Apple Orchard", "subtitle": "Ripe harvest tree"},
	{"id": 9, "chapter": 0, "title": "Windmill Valley", "subtitle": "Breezy sunlit hills"},
	{"id": 10, "chapter": 0, "title": "Golden Sunflower", "subtitle": "Radiant summer bloom"},

	# CHAPTER 2: WHISPERING WOODS (11-20)
	{"id": 11, "chapter": 1, "title": "Pine Clearing", "subtitle": "Evergreen hillside"},
	{"id": 12, "chapter": 1, "title": "Acorn & Oak", "subtitle": "Autumn branch study"},
	{"id": 13, "chapter": 1, "title": "Forest Stream", "subtitle": "Stepping stones & pines"},
	{"id": 14, "chapter": 1, "title": "Woodland Camp", "subtitle": "Campfire under the moon"},
	{"id": 15, "chapter": 1, "title": "Mushroom Ring", "subtitle": "Mossy fairy glade"},
	{"id": 16, "chapter": 1, "title": "Birch Grove", "subtitle": "Golden autumn trunks"},
	{"id": 17, "chapter": 1, "title": "Midnight Owl", "subtitle": "Perched beneath the moon"},
	{"id": 18, "chapter": 1, "title": "Covered Bridge", "subtitle": "Timber span over creek"},
	{"id": 19, "chapter": 1, "title": "Stag in the Glade", "subtitle": "Misty woodland dawn"},
	{"id": 20, "chapter": 1, "title": "Maple Canopy", "subtitle": "Crimson & amber leaves"},

	# CHAPTER 3: LAKES & SHORES (21-30)
	{"id": 21, "chapter": 2, "title": "Lotus Pond", "subtitle": "Floating pads & blossom"},
	{"id": 22, "chapter": 2, "title": "Sailboat Cove", "subtitle": "Breezes over the bay"},
	{"id": 23, "chapter": 2, "title": "Coastal Lighthouse", "subtitle": "Guiding beam at dusk"},
	{"id": 24, "chapter": 2, "title": "Palm Island", "subtitle": "Tropical sunset lagoon"},
	{"id": 25, "chapter": 2, "title": "Koi Sanctuary", "subtitle": "Twin carp & ripples"},
	{"id": 26, "chapter": 2, "title": "Seashell Shore", "subtitle": "Tidepool treasures"},
	{"id": 27, "chapter": 2, "title": "Misty Waterfall", "subtitle": "Cascading emerald plunge"},
	{"id": 28, "chapter": 2, "title": "Pelican Pier", "subtitle": "Quiet harbor boardwalk"},
	{"id": 29, "chapter": 2, "title": "Coral Lagoon", "subtitle": "Sunlit reef garden"},
	{"id": 30, "chapter": 2, "title": "Sunset Fjord", "subtitle": "Mirrored glacier waters"},

	# CHAPTER 4: MOUNTAIN PEAKS (31-40)
	{"id": 31, "chapter": 3, "title": "Alpine Sunrise", "subtitle": "Sunburst over jagged peaks"},
	{"id": 32, "chapter": 3, "title": "Terraced Valley", "subtitle": "Sunlit hillside fields"},
	{"id": 33, "chapter": 3, "title": "Canyon Arches", "subtitle": "Red-rock desert span"},
	{"id": 34, "chapter": 3, "title": "Glacier Lake", "subtitle": "Turquoise icebergs & peaks"},
	{"id": 35, "chapter": 3, "title": "Balloon Horizon", "subtitle": "Dawn flight over ridges"},
	{"id": 36, "chapter": 3, "title": "Caldera Peak", "subtitle": "Glowing volcanic ridge"},
	{"id": 37, "chapter": 3, "title": "Alpine Chalet", "subtitle": "Snowy twilight cabin"},
	{"id": 38, "chapter": 3, "title": "Canyon Falls", "subtitle": "Stratified cliffs & plunge"},
	{"id": 39, "chapter": 3, "title": "Soaring Eagle", "subtitle": "High above the timberline"},
	{"id": 40, "chapter": 3, "title": "Four Seasons Ridge", "subtitle": "Spring to winter panorama"},

	# CHAPTER 5: BOTANICAL & WILDLIFE (41-50)
	{"id": 41, "chapter": 4, "title": "Monarch Mosaic", "subtitle": "Stained-glass wings"},
	{"id": 42, "chapter": 4, "title": "Hibiscus & Hummer", "subtitle": "Emerald wings at nectar"},
	{"id": 43, "chapter": 4, "title": "Tree of Life", "subtitle": "Radiant roots & crown"},
	{"id": 44, "chapter": 4, "title": "Garden Peacock", "subtitle": "Fan of emerald plumes"},
	{"id": 45, "chapter": 4, "title": "Autumn Fox", "subtitle": "Curled among fern fronds"},
	{"id": 46, "chapter": 4, "title": "Sea Turtle Reef", "subtitle": "Mosaic ocean voyager"},
	{"id": 47, "chapter": 4, "title": "Dragonfly Marsh", "subtitle": "Iridescent reed wings"},
	{"id": 48, "chapter": 4, "title": "Wildflower Bouquet", "subtitle": "Botanical vase study"},
	{"id": 49, "chapter": 4, "title": "Blossom Songbirds", "subtitle": "Spring cherry branch"},
	{"id": 50, "chapter": 4, "title": "Terrarium Dome", "subtitle": "Glass botanical world"},

	# CHAPTER 6: GRAND VISTAS & MANDALAS (51-60)
	{"id": 51, "chapter": 5, "title": "Sun & Moon Wheel", "subtitle": "Day meets starry night"},
	{"id": 52, "chapter": 5, "title": "Rainforest Canopy", "subtitle": "Toucan, orchids & vines"},
	{"id": 53, "chapter": 5, "title": "Northern Lights", "subtitle": "Aurora over frozen pines"},
	{"id": 54, "chapter": 5, "title": "Oasis Starlight", "subtitle": "Dunes, palms & moonlit pool"},
	{"id": 55, "chapter": 5, "title": "Zen Blossom Garden", "subtitle": "Torii, pagoda & Mount Fuji"},
	{"id": 56, "chapter": 5, "title": "Reef Sanctuary", "subtitle": "Manta ray & coral vault"},
	{"id": 57, "chapter": 5, "title": "Alpine Viaduct", "subtitle": "Steam train over the gorge"},
	{"id": 58, "chapter": 5, "title": "Ancient Treehouse", "subtitle": "Lanterns in the giant oak"},
	{"id": 59, "chapter": 5, "title": "Botanical Mandala", "subtitle": "Twelve-fold floral sun"},
	{"id": 60, "chapter": 5, "title": "Earth's Symphony", "subtitle": "Grand stained-glass finale"},
]


static func get_level_info(level_id: int) -> Dictionary:
	var idx := clampi(level_id - 1, 0, LEVELS.size() - 1)
	return LEVELS[idx]


static func get_chapter_info(chapter_idx: int) -> Dictionary:
	var idx := clampi(chapter_idx, 0, CHAPTERS.size() - 1)
	return CHAPTERS[idx]


static func get_chapter_levels(chapter_idx: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for info in LEVELS:
		if int(info["chapter"]) == chapter_idx:
			out.append(info)
	return out
