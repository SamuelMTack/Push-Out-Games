class_name SceneGenCh3Ch4
extends RefCounted

const SB := preload("res://scripts/shape_builder.gd")


static func build(level_id: int) -> Array:
	var r: Array = []
	match level_id:
		21: _lv21_lotus_pond(r)
		22: _lv22_sailboat_cove(r)
		23: _lv23_coastal_lighthouse(r)
		24: _lv24_palm_island(r)
		25: _lv25_koi_sanctuary(r)
		26: _lv26_seashell_shore(r)
		27: _lv27_misty_waterfall(r)
		28: _lv28_pelican_pier(r)
		29: _lv29_coral_lagoon(r)
		30: _lv30_sunset_fjord(r)
		31: _lv31_alpine_sunrise(r)
		32: _lv32_terraced_valley(r)
		33: _lv33_canyon_arches(r)
		34: _lv34_glacier_lake(r)
		35: _lv35_balloon_horizon(r)
		36: _lv36_caldera_peak(r)
		37: _lv37_alpine_chalet(r)
		38: _lv38_canyon_falls(r)
		39: _lv39_soaring_eagle(r)
		40: _lv40_four_seasons_ridge(r)
	return r


# ===================== CHAPTER 3: LAKES & SHORES (21-30) =====================

# LV 21: Lotus Pond (27 parts)
static func _lv21_lotus_pond(r: Array) -> void:
	SB.add_region(r, "Deep Pond Water", SB.rect(0, 0, 800, 600), Color("#377BA6"))
	SB.add_region(r, "Outer Ripple", SB.ellipse(400, 315, 340, 235), Color("#4A92BD"))
	SB.add_region(r, "Mid Ripple", SB.ellipse(400, 315, 255, 175), Color("#63ACCF"))
	# 6 Lily pads around the central lotus
	var pads := [
		[155.0, 155.0, 88.0, 66.0, 0.4, Color("#4D9A52")],
		[650.0, 145.0, 86.0, 64.0, 2.7, Color("#3F8948")],
		[125.0, 445.0, 96.0, 72.0, -0.5, Color("#3F8948")],
		[675.0, 455.0, 96.0, 72.0, -2.5, Color("#4D9A52")],
		[400.0, 105.0, 76.0, 50.0, 1.5, Color("#5AA85B")],
		[400.0, 520.0, 82.0, 52.0, -1.5, Color("#5AA85B")],
	]
	for i in range(pads.size()):
		SB.add_region(r, "Lily Pad %d" % (i + 1), SB.lily_pad(pads[i][0], pads[i][1], pads[i][2], pads[i][3], pads[i][4]), pads[i][5])
	# Outer lotus petals (8)
	for i in range(8):
		var ang := TAU * float(i) / 8.0
		SB.add_region(r, "Outer Lotus Petal %d" % (i + 1), SB.petal(400, 315, 145, 62, ang), Color("#F288A8"))
	# Inner lotus petals (6)
	for i in range(6):
		var ang := TAU * float(i) / 6.0 + PI / 6.0
		SB.add_region(r, "Inner Lotus Petal %d" % (i + 1), SB.petal(400, 315, 98, 48, ang), Color("#FFB7CE"))
	SB.add_region(r, "Lotus Heart", SB.circle(400, 315, 36), Color("#FFD84F"))
	# 3 Corner buds / dragonflies
	SB.add_region(r, "Bud Left", SB.petal(155, 155, 42, 26, -0.8), Color("#F59CB6"))
	SB.add_region(r, "Bud Right", SB.petal(650, 145, 42, 26, -2.3), Color("#F59CB6"))
	SB.add_region(r, "Pond Stone", SB.rock(265, 520, 44, 24, 1.2), Color("#8B9BA3"))


# LV 22: Sailboat Cove (28 parts)
static func _lv22_sailboat_cove(r: Array) -> void:
	SB.add_region(r, "Harbor Sky", SB.rect(0, 0, 800, 315), Color("#9FD7F7"))
	SB.add_region(r, "Sky Horizon Band", SB.rect(0, 215, 800, 115), Color("#CBEBFB"))
	SB.add_region(r, "Cove Sun", SB.circle(135, 105, 50), Color("#FFE05A"))
	SB.add_region(r, "Cloud Left", SB.cloud(355, 98, 0.95, 0.78), Color("#FFFFFF"))
	SB.add_region(r, "Cloud Right", SB.cloud(635, 115, 1.05, 0.85), Color("#FFFFFF"))
	SB.add_region(r, "Far Headland L", SB.hill(315, 225, 130, -10, 420, 210, 340), Color("#73A675"))
	SB.add_region(r, "Far Headland R", SB.hill(315, 235, 675, 390, 810, 200, 340), Color("#5D9464"))
	# 4 Ocean wave bands
	SB.add_region(r, "Deep Bay", SB.wave_band(310, 380, 6, 3.0, 0.0, 8, 3.0, 0.8), Color("#387EB5"))
	SB.add_region(r, "Mid Bay", SB.wave_band(375, 445, 8, 3.0, 0.8, 10, 3.0, 1.6), Color("#4A95CC"))
	SB.add_region(r, "Shallow Surf", SB.wave_band(440, 505, 10, 3.0, 1.6, 10, 2.5, 2.4), Color("#6BB4DE"))
	SB.add_region(r, "Sea Foam", SB.wave_band(500, 540, 10, 2.5, 2.4, 8, 2.5, 0.2), Color("#E3F5FC"))
	SB.add_region(r, "Sandy Cove Beach", SB.rect(0, 532, 800, 75), Color("#EDD29F"))
	# 3 Sailboats (each: hull, stripe, main sail, jib sail = 4 parts -> 12 parts)
	var boats := [
		[225.0, 420.0, 1.05, Color("#C94E3E"), Color("#FFFFFF"), Color("#FFE599")],
		[440.0, 365.0, 0.80, Color("#2E6BA8"), Color("#FFF7E6"), Color("#F2A65A")],
		[615.0, 445.0, 1.0, Color("#4D8C57"), Color("#FFFFFF"), Color("#F2889B")],
	]
	for i in range(boats.size()):
		var bx: float = boats[i][0]
		var by: float = boats[i][1]
		var sc: float = boats[i][2]
		SB.add_region(r, "Boat %d Hull" % (i + 1), SB.boat_hull(bx, by, 132 * sc, 36 * sc), boats[i][3])
		SB.add_region(r, "Boat %d Trim" % (i + 1), SB.rect(bx - 52 * sc, by - 12 * sc, 104 * sc, 11 * sc), Color("#F7F3E9"))
		SB.add_region(r, "Boat %d Main Sail" % (i + 1), SB.sail(bx - 4 * sc, by - 135 * sc, by - 22 * sc, bx + 54 * sc, 14 * sc), boats[i][4])
		SB.add_region(r, "Boat %d Jib Sail" % (i + 1), SB.sail(bx - 12 * sc, by - 110 * sc, by - 22 * sc, bx - 56 * sc, -10 * sc), boats[i][5])
	# 4 Beach details (starfish, umbrella/shells/rocks)
	SB.add_region(r, "Beach Starfish", SB.star(140, 565, 24, 11, 5), Color("#E8764B"))
	SB.add_region(r, "Cove Boulder L", SB.rock(55, 555, 48, 30, 1.0), Color("#8D99A0"))
	SB.add_region(r, "Cove Boulder R", SB.rock(740, 555, 52, 32, 2.2), Color("#7D8A91"))
	SB.add_region(r, "Beach Shell", SB.mushroom_cap(655, 570, 24, 20), Color("#F7C6C7"))


# LV 23: Coastal Lighthouse (29 parts)
static func _lv23_coastal_lighthouse(r: Array) -> void:
	SB.add_region(r, "Dusk Top Sky", SB.rect(0, 0, 800, 165), Color("#5E6DA8"))
	SB.add_region(r, "Dusk Mid Sky", SB.rect(0, 155, 800, 145), Color("#C97B84"))
	SB.add_region(r, "Dusk Horizon", SB.rect(0, 290, 800, 115), Color("#F6B77A"))
	SB.add_region(r, "Setting Sun", SB.circle(175, 315, 72), Color("#FFE270"))
	SB.add_region(r, "Light Beam L", PackedVector2Array([Vector2(500, 168), Vector2(0, 60), Vector2(0, 235)]), Color("#FFF4B8"))
	SB.add_region(r, "Light Beam R", PackedVector2Array([Vector2(550, 168), Vector2(800, 95), Vector2(800, 245)]), Color("#FFF4B8"))
	SB.add_region(r, "Dusk Cloud", SB.cloud(305, 110, 1.05, 0.8), Color("#F7D4C0"))
	# 3 Sea bands
	SB.add_region(r, "Deep Sea", SB.wave_band(375, 445, 7, 3.0, 0.2, 9, 3.0, 1.0), Color("#2C5D8A"))
	SB.add_region(r, "Sunset Reflection", SB.ellipse(175, 445, 95, 22), Color("#F7B86E"))
	SB.add_region(r, "Rolling Waves", SB.wave_band(440, 520, 10, 3.5, 1.2, 12, 3.5, 2.2), Color("#3E77A6"))
	SB.add_region(r, "Crashing Surf", SB.wave_band(515, 605, 12, 3.5, 2.2, 6, 2.0, 0.0), Color("#6AA7CE"))
	# Rocky headland cliff (3 facets)
	SB.add_region(r, "Cliff Base", SB.hill(595, 425, 580, 300, 810, 210), Color("#6E737A"))
	SB.add_region(r, "Cliff Top Grass", SB.hill(495, 420, 585, 365, 810, 190, 520), Color("#588E56"))
	SB.add_region(r, "Cliff Boulder", SB.rock(395, 540, 62, 38, 1.8), Color("#575D64"))
	# Striped Lighthouse (9 parts)
	SB.add_region(r, "Tower Stripe 1", SB.trapezoid(525, 375, 445, 72, 84), Color("#D6453A"))
	SB.add_region(r, "Tower Stripe 2", SB.trapezoid(525, 315, 378, 62, 72), Color("#FAF7F0"))
	SB.add_region(r, "Tower Stripe 3", SB.trapezoid(525, 255, 318, 52, 62), Color("#D6453A"))
	SB.add_region(r, "Tower Stripe 4", SB.trapezoid(525, 200, 258, 44, 52), Color("#FAF7F0"))
	SB.add_region(r, "Lantern Gallery", SB.rect(492, 188, 66, 16), Color("#3A434D"))
	SB.add_region(r, "Lantern Glass", SB.rect(502, 145, 46, 45), Color("#FFE985"))
	SB.add_region(r, "Lantern Dome", SB.mushroom_cap(525, 148, 30, 30), Color("#B83B32"))
	SB.add_region(r, "Tower Door", SB.arch_dome(525, 445, 28, 40), Color("#593A27"))
	SB.add_region(r, "Tower Window", SB.circle(525, 286, 12), Color("#FFE27A"))
	# Keeper's Cottage (6 parts)
	SB.add_region(r, "Cottage Wall", SB.rect(605, 385, 130, 75), Color("#F2E6D5"))
	SB.add_region(r, "Cottage Roof", SB.trapezoid(670, 338, 388, 110, 152), Color("#B84738"))
	SB.add_region(r, "Cottage Chimney", SB.rect(695, 312, 22, 34), Color("#7D533C"))
	SB.add_region(r, "Cottage Window 1", SB.rect(625, 405, 26, 26), Color("#FFE58A"))
	SB.add_region(r, "Cottage Window 2", SB.rect(690, 405, 26, 26), Color("#FFE58A"))
	SB.add_region(r, "Cottage Door", SB.rect(658, 412, 24, 48), Color("#6E462C"))


# LV 24: Palm Island (30 parts)
static func _lv24_palm_island(r: Array) -> void:
	SB.add_region(r, "Tropical Top Sky", SB.rect(0, 0, 800, 155), Color("#FF9E7D"))
	SB.add_region(r, "Tropical Mid Sky", SB.rect(0, 150, 800, 135), Color("#FFC57A"))
	SB.add_region(r, "Horizon Glow", SB.rect(0, 280, 800, 95), Color("#FFE7A0"))
	SB.add_region(r, "Lagoon Sun", SB.circle(400, 290, 76), Color("#FFF39E"))
	SB.add_region(r, "Sunset Cloud L", SB.cloud(145, 115, 0.95, 0.72), Color("#FFE3CC"))
	SB.add_region(r, "Sunset Cloud R", SB.cloud(655, 120, 0.95, 0.72), Color("#FFE3CC"))
	# 3 Lagoon bands
	SB.add_region(r, "Far Ocean", SB.wave_band(360, 430, 7, 3.0, 0.0, 9, 3.0, 1.0), Color("#2E86AB"))
	SB.add_region(r, "Turquoise Lagoon", SB.wave_band(425, 510, 9, 3.0, 1.0, 10, 3.0, 2.0), Color("#48B5C4"))
	SB.add_region(r, "Lagoon Shallows", SB.wave_band(505, 605, 10, 3.0, 2.0, 6, 2.0, 0.0), Color("#7DD6D8"))
	# Sandy island + tide ring
	SB.add_region(r, "Island Foam Ring", SB.ellipse(400, 485, 270, 68), Color("#E3F7F5"))
	SB.add_region(r, "Sandy Island", SB.hill(515, 415, 400, 155, 645, 165, 520), Color("#F0D398"))
	# 2 Curved Palm Trunks (segmented? 2 trunks + 10 fronds + 4 coconuts = 16 parts)
	SB.add_region(r, "Left Palm Trunk", SB.curved_stalk(Vector2(325, 455), Vector2(245, 215), -38, 30, 18), Color("#9C6B43"))
	SB.add_region(r, "Right Palm Trunk", SB.curved_stalk(Vector2(470, 455), Vector2(545, 200), 38, 30, 18), Color("#8B5C38"))
	# 5 fronds left palm
	var lf_ang := [-2.75, -2.05, -1.25, -0.45, 0.35]
	for i in range(5):
		SB.add_region(r, "Left Palm Frond %d" % (i + 1), SB.petal(245, 215, 138, 42, lf_ang[i]), Color("#3E9A4E") if i % 2 == 0 else Color("#5AB35B"))
	# 5 fronds right palm
	var rf_ang := [-2.95, -2.25, -1.55, -0.75, 0.15]
	for i in range(5):
		SB.add_region(r, "Right Palm Frond %d" % (i + 1), SB.petal(545, 200, 142, 42, rf_ang[i]), Color("#3E9A4E") if i % 2 == 0 else Color("#5AB35B"))
	# 4 Coconuts
	SB.add_region(r, "Coconut 1", SB.circle(232, 232, 16), Color("#6E4427"))
	SB.add_region(r, "Coconut 2", SB.circle(260, 234, 16), Color("#7D4F2E"))
	SB.add_region(r, "Coconut 3", SB.circle(532, 218, 16), Color("#6E4427"))
	SB.add_region(r, "Coconut 4", SB.circle(560, 220, 16), Color("#7D4F2E"))
	# 3 Foreground tropical touches
	SB.add_region(r, "Island Starfish", SB.star(405, 480, 24, 10, 5), Color("#EE6C4D"))
	SB.add_region(r, "Island Rock", SB.rock(250, 480, 44, 24, 1.5), Color("#929DA3"))
	SB.add_region(r, "Tropical Shell", SB.circle(525, 485, 20), Color("#F7B7C2"))


# LV 25: Koi Sanctuary (31 parts)
static func _lv25_koi_sanctuary(r: Array) -> void:
	SB.add_region(r, "Deep Koi Pond", SB.rect(0, 0, 800, 600), Color("#26587A"))
	SB.add_region(r, "Pond Ring Outer", SB.circle(400, 300, 275), Color("#347096"))
	SB.add_region(r, "Pond Ring Mid", SB.circle(400, 300, 185), Color("#468BB3"))
	SB.add_region(r, "Pond Ring Center", SB.circle(400, 300, 95), Color("#5DA5CA"))
	# 4 Corner Lily Pads + 2 Lotus Flowers (4 pads + 2*5 petals + 2 centers? Keep clean at 31 total!)
	SB.add_region(r, "Lily Pad NW", SB.lily_pad(135, 130, 86, 66, 0.5), Color("#489550"))
	SB.add_region(r, "Lily Pad NE", SB.lily_pad(665, 130, 86, 66, 2.6), Color("#3C8446"))
	SB.add_region(r, "Lily Pad SW", SB.lily_pad(135, 470, 86, 66, -0.5), Color("#3C8446"))
	SB.add_region(r, "Lily Pad SE", SB.lily_pad(665, 470, 86, 66, -2.6), Color("#489550"))
	# 2 Corner mini lotuses (4 parts each = 8 parts -> running total 16)
	for k in range(2):
		var lx := 135.0 if k == 0 else 665.0
		var ly := 130.0 if k == 0 else 470.0
		for p in range(3):
			SB.add_region(r, "Lotus %d Petal %d" % [k + 1, p + 1], SB.petal(lx, ly, 46, 26, -PI * 0.5 + float(p) * TAU / 3.0), Color("#F79CB8"))
		SB.add_region(r, "Lotus %d Center" % (k + 1), SB.circle(lx, ly, 14), Color("#FFD84F"))
	# Two Yin-Yang Swimming Koi Fish! (Each: tail, 2 side fins, body, 3 pattern spots = 7 parts * 2 = 14 -> running total 30 + 1 stepping stone = 31!)
	# Top Koi (swimming right)
	SB.add_region(r, "Gold Koi Tail", SB.fish_tail(285, 215, 72, 84, 1.0), Color("#F2883A"))
	SB.add_region(r, "Gold Koi Top Fin", SB.petal(410, 175, 62, 34, -2.2), Color("#F7B365"))
	SB.add_region(r, "Gold Koi Bot Fin", SB.petal(410, 252, 62, 34, 2.2), Color("#F7B365"))
	SB.add_region(r, "Gold Koi Body", SB.fish_body(405, 215, 128, 48, 1.0), Color("#FAF5EC"))
	SB.add_region(r, "Gold Koi Patch 1", SB.circle(465, 212, 26), Color("#E85A34"))
	SB.add_region(r, "Gold Koi Patch 2", SB.ellipse(395, 205, 32, 20, -0.2), Color("#F28C38"))
	SB.add_region(r, "Gold Koi Patch 3", SB.circle(335, 222, 18), Color("#2D353C"))
	# Bottom Koi (swimming left)
	SB.add_region(r, "Crimson Koi Tail", SB.fish_tail(515, 385, 72, 84, -1.0), Color("#E35243"))
	SB.add_region(r, "Crimson Koi Top Fin", SB.petal(390, 345, 62, 34, -0.9), Color("#F5957E"))
	SB.add_region(r, "Crimson Koi Bot Fin", SB.petal(390, 422, 62, 34, 0.9), Color("#F5957E"))
	SB.add_region(r, "Crimson Koi Body", SB.fish_body(395, 385, 128, 48, -1.0), Color("#FFE2B8"))
	SB.add_region(r, "Crimson Koi Patch 1", SB.circle(335, 382, 26), Color("#D63E38"))
	SB.add_region(r, "Crimson Koi Patch 2", SB.ellipse(405, 392, 32, 20, 0.2), Color("#F0743A"))
	SB.add_region(r, "Crimson Koi Patch 3", SB.circle(465, 378, 18), Color("#FAF7F0"))
	SB.add_region(r, "Garden Pond Stone", SB.rock(655, 130, 38, 24, 3.0), Color("#909EA6"))


# LV 26: Seashell Shore (32 parts)
static func _lv26_seashell_shore(r: Array) -> void:
	SB.add_region(r, "Ocean Surf", SB.rect(0, 0, 800, 175), Color("#4FA3D4"))
	SB.add_region(r, "White Sea Foam", SB.wave_band(125, 195, 16, 2.5, 0.0, 18, 2.5, 0.8), Color("#E8F7FC"))
	SB.add_region(r, "Wet Beach Sand", SB.wave_band(185, 310, 18, 2.5, 0.8, 12, 2.0, 1.5), Color("#DFB984"))
	SB.add_region(r, "Warm Dry Sand", SB.rect(0, 295, 800, 310), Color("#F2D9A8"))
	SB.add_region(r, "Tidepool", SB.ellipse(630, 245, 105, 48), Color("#6CC0DE"))
	# Hero Scallop Shell (base + 7 radiating fluted ribs = 8 parts -> 13)
	SB.add_region(r, "Scallop Hinge", SB.trapezoid(255, 435, 478, 72, 112), Color("#E89D88"))
	for i in range(7):
		var ang := -PI + 0.35 + float(i) * ((PI - 0.70) / 6.0)
		var col := Color("#F7C2B2") if i % 2 == 0 else Color("#FDE4DA")
		SB.add_region(r, "Scallop Rib %d" % (i + 1), SB.petal(255, 445, 162, 46, ang), col)
	# Spiral Conch Shell (6 stepped segments -> 19)
	var conch_x := 555.0
	var conch_y := 425.0
	SB.add_region(r, "Conch Spire 1", SB.ellipse(conch_x + 115, conch_y - 36, 24, 18, -0.2), Color("#E6A47E"))
	SB.add_region(r, "Conch Spire 2", SB.ellipse(conch_x + 82, conch_y - 24, 34, 28, -0.2), Color("#F2BD96"))
	SB.add_region(r, "Conch Spire 3", SB.ellipse(conch_x + 42, conch_y - 10, 46, 40, -0.2), Color("#F7D4B5"))
	SB.add_region(r, "Conch Body", SB.ellipse(conch_x - 24, conch_y + 12, 74, 58, -0.2), Color("#FCE7D2"))
	SB.add_region(r, "Conch Lip", SB.ellipse(conch_x - 52, conch_y + 24, 42, 32, -0.2), Color("#F2929A"))
	SB.add_region(r, "Conch Accent", SB.ellipse(conch_x + 12, conch_y + 2, 24, 36, -0.2), Color("#E88E72"))
	# Five-armed Starfish (5 arms + center = 6 parts -> 25)
	for i in range(5):
		var ang := -PI * 0.5 + TAU * float(i) / 5.0
		SB.add_region(r, "Starfish Arm %d" % (i + 1), SB.petal(410, 265, 86, 36, ang), Color("#EC6F4C"))
	SB.add_region(r, "Starfish Center", SB.circle(410, 265, 24), Color("#F6A476"))
	# 7 Sea Pebbles, Pearl & Sand Dollar (total 32!)
	SB.add_region(r, "Sand Dollar", SB.circle(130, 265, 48), Color("#F5EFE4"))
	SB.add_region(r, "Sand Dollar Star", SB.star(130, 265, 32, 12, 5), Color("#DFC9AD"))
	var pebs := [Vector2(105, 535), Vector2(215, 550), Vector2(365, 540), Vector2(465, 555), Vector2(695, 535)]
	var pcols := [Color("#8EA2AD"), Color("#C9A98D"), Color("#768B96"), Color("#D9B89C"), Color("#99ADB6")]
	for i in range(pebs.size()):
		SB.add_region(r, "Beach Pebble %d" % (i + 1), SB.rock(pebs[i].x, pebs[i].y, 34, 20, float(i + 1)), pcols[i])


# LV 27: Misty Waterfall (33 parts)
static func _lv27_misty_waterfall(r: Array) -> void:
	SB.add_region(r, "Mountain Sky", SB.rect(0, 0, 800, 260), Color("#A7DCF8"))
	SB.add_region(r, "Sun", SB.circle(135, 95, 46), Color("#FFE05A"))
	SB.add_region(r, "Cloud", SB.cloud(625, 95, 1.0, 0.8), Color("#FFFFFF"))
	# Left & Right layered cliffs (4 parts)
	SB.add_region(r, "Left Upper Cliff", PackedVector2Array([Vector2(0, 145), Vector2(315, 165), Vector2(335, 465), Vector2(0, 485)]), Color("#6E7D85"))
	SB.add_region(r, "Right Upper Cliff", PackedVector2Array([Vector2(485, 165), Vector2(800, 145), Vector2(800, 485), Vector2(465, 465)]), Color("#5E6E76"))
	SB.add_region(r, "Left Cliff Moss", SB.hill(205, 130, 150, -10, 325, 145, 225), Color("#4E9952"))
	SB.add_region(r, "Right Cliff Moss", SB.hill(205, 130, 650, 475, 810, 145, 225), Color("#41884A"))
	# 4 Waterfall Streams (top lip + 3 cascades)
	SB.add_region(r, "Upper River Lip", SB.rect(305, 155, 190, 38), Color("#4BA1D4"))
	SB.add_region(r, "Cascade Left", SB.trapezoid(342, 185, 455, 52, 68), Color("#79C7ED"))
	SB.add_region(r, "Cascade Center", SB.trapezoid(400, 185, 465, 56, 74), Color("#BBE8FC"))
	SB.add_region(r, "Cascade Right", SB.trapezoid(458, 185, 455, 52, 68), Color("#62B6E3"))
	# Plunge pool + 2 ripple rings + rainbow mist arc
	SB.add_region(r, "Emerald Plunge Pool", SB.rect(0, 450, 800, 155), Color("#388AA8"))
	SB.add_region(r, "Pool Ripple Outer", SB.ellipse(400, 515, 225, 58), Color("#58B2CC"))
	SB.add_region(r, "Pool Ripple Inner", SB.ellipse(400, 505, 135, 32), Color("#9CE0F2"))
	SB.add_region(r, "Mist Rainbow 1", SB.rainbow_arc(400, 465, 125, 150, PI * 1.12, PI * 1.88, 24), Color("#F2888A"))
	SB.add_region(r, "Mist Rainbow 2", SB.rainbow_arc(400, 465, 100, 125, PI * 1.12, PI * 1.88, 24), Color("#FCE07A"))
	# 5 Mist puffs at waterfall base
	var mp := [Vector2(290, 455), Vector2(345, 445), Vector2(400, 458), Vector2(455, 445), Vector2(510, 455)]
	for i in range(5):
		SB.add_region(r, "Mist Cloud %d" % (i + 1), SB.circle(mp[i].x, mp[i].y, 38), Color("#F2FAFD"))
	# 6 Pines along cliff tops (3 left, 3 right)
	var px := [75.0, 165.0, 245.0, 555.0, 635.0, 725.0]
	for i in range(6):
		SB.add_region(r, "Cliff Pine %d" % (i + 1), SB.pine_tier(px[i], 68 + (i % 2) * 22, 82, 102), Color("#2B6E41") if i % 2 == 0 else Color("#3A854D"))
	# 6 Foreground boulders & ferns (total 33!)
	var br := [Vector2(85, 535), Vector2(185, 560), Vector2(615, 560), Vector2(715, 535)]
	for i in range(4):
		SB.add_region(r, "Pool Boulder %d" % (i + 1), SB.rock(br[i].x, br[i].y, 58, 36, float(i + 2)), Color("#7B8A91") if i % 2 == 0 else Color("#66757C"))
	SB.add_region(r, "Left Bank Fern", SB.grass_tuft(115, 475, 88, 86), Color("#46924E"))
	SB.add_region(r, "Right Bank Fern", SB.grass_tuft(685, 475, 88, 86), Color("#46924E"))


# LV 28: Pelican Pier (34 parts)
static func _lv28_pelican_pier(r: Array) -> void:
	SB.add_region(r, "Harbor Top Sky", SB.rect(0, 0, 800, 175), Color("#8CC8F0"))
	SB.add_region(r, "Harbor Horizon", SB.rect(0, 170, 800, 165), Color("#CDEBFB"))
	SB.add_region(r, "Harbor Sun", SB.circle(635, 115, 50), Color("#FFE05D"))
	SB.add_region(r, "Harbor Cloud 1", SB.cloud(175, 95, 0.95, 0.78), Color("#FFFFFF"))
	SB.add_region(r, "Harbor Cloud 2", SB.cloud(425, 120, 0.85, 0.7), Color("#FFFFFF"))
	SB.add_region(r, "Distant Island", SB.hill(335, 255, 225, 20, 440, 150, 355), Color("#79A882"))
	# 3 Water bands + sun shimmer
	SB.add_region(r, "Harbor Water Top", SB.wave_band(330, 420, 6, 3.0, 0.0, 8, 3.0, 1.0), Color("#4288B8"))
	SB.add_region(r, "Harbor Water Mid", SB.wave_band(415, 510, 8, 3.0, 1.0, 10, 3.0, 2.0), Color("#54A0CF"))
	SB.add_region(r, "Harbor Water Low", SB.wave_band(505, 605, 10, 3.0, 2.0, 6, 2.0, 0.0), Color("#3675A3"))
	SB.add_region(r, "Sun Shimmer", SB.ellipse(635, 385, 78, 16), Color("#FFE996"))
	# Wooden Pier pilings (5) + Deck planks (5) = 10 parts -> 20
	var pilings := [115.0, 235.0, 355.0, 475.0, 595.0]
	for i in range(5):
		SB.add_region(r, "Pier Piling %d" % (i + 1), SB.rect(pilings[i] - 18, 375, 36, 225), Color("#7A5236") if i % 2 == 0 else Color("#69442B"))
	for i in range(5):
		SB.add_region(r, "Deck Plank %d" % (i + 1), SB.rect(40 + float(i) * 118, 425, 114, 34), Color("#B88454") if i % 2 == 0 else Color("#A57448"))
	# Hero Post for Pelican + Rope swags (3)
	SB.add_region(r, "Bollard Post", SB.rounded_rect(570, 315, 52, 118, 10), Color("#8E613E"))
	SB.add_region(r, "Pier Rope 1", SB.curved_stalk(Vector2(235, 395), Vector2(355, 395), 26, 12, 12), Color("#DEC394"))
	SB.add_region(r, "Pier Rope 2", SB.curved_stalk(Vector2(355, 395), Vector2(475, 395), 26, 12, 12), Color("#DEC394"))
	# Perched Pelican (7 parts -> 30)
	SB.add_region(r, "Pelican Tail", SB.petal(622, 275, 52, 26, 0.45), Color("#CBD4DB"))
	SB.add_region(r, "Pelican Body", SB.ellipse(585, 272, 54, 42), Color("#F8F6F0"))
	SB.add_region(r, "Pelican Wing", SB.ellipse(592, 275, 42, 26, 0.18), Color("#D8E0E6"))
	SB.add_region(r, "Pelican Neck", SB.curved_stalk(Vector2(562, 255), Vector2(548, 185), -14, 26, 22), Color("#F8F6F0"))
	SB.add_region(r, "Pelican Head", SB.circle(545, 178, 24), Color("#FFFFFF"))
	SB.add_region(r, "Pelican Upper Bill", PackedVector2Array([Vector2(528, 172), Vector2(435, 186), Vector2(528, 190)]), Color("#F2A83B"))
	SB.add_region(r, "Pelican Pouch", PackedVector2Array([Vector2(532, 188), Vector2(445, 188), Vector2(472, 224), Vector2(525, 218)]), Color("#F5C45E"))
	# 4 Floating Buoys & Harbor Birds (total 34!)
	SB.add_region(r, "Harbor Buoy Base", SB.trapezoid(165, 495, 545, 48, 62), Color("#D94B3E"))
	SB.add_region(r, "Harbor Buoy Top", SB.trapezoid(165, 465, 498, 26, 48), Color("#FAF7F0"))
	SB.add_region(r, "Seagull 1", SB.petal(275, 195, 56, 18, -0.22), Color("#FFFFFF"))
	SB.add_region(r, "Seagull 2", SB.petal(355, 225, 52, 16, 0.18), Color("#FFFFFF"))


# LV 29: Coral Lagoon (35 parts)
static func _lv29_coral_lagoon(r: Array) -> void:
	SB.add_region(r, "Deep Reef Water", SB.rect(0, 0, 800, 600), Color("#1E5F8A"))
	# 4 Sunlit Underwater Light Shafts
	for i in range(4):
		var sx := 145.0 + float(i) * 165.0
		SB.add_region(r, "Light Shaft %d" % (i + 1), PackedVector2Array([Vector2(sx, 0), Vector2(sx + 68, 0), Vector2(sx + 130, 480), Vector2(sx + 25, 480)]), Color("#3789B5"))
	# Sandy Seabed + Mound
	SB.add_region(r, "Far Reef Ridge", SB.hill(455, 375, 420, -10, 810, 360), Color("#589BB0"))
	SB.add_region(r, "Sandy Seabed", SB.hill(525, 470, 380, -10, 810, 420), Color("#E8CA93"))
	# 6 Kelp Fronds on left & right
	var kelps := [65.0, 125.0, 185.0, 635.0, 695.0, 745.0]
	for i in range(6):
		var kx: float = kelps[i]
		SB.add_region(r, "Kelp Frond %d" % (i + 1), SB.curved_stalk(Vector2(kx, 545), Vector2(kx + (18.0 if i % 2 == 0 else -18.0), 265 + (i % 3) * 40), 22, 26, 12), Color("#38965E") if i % 2 == 0 else Color("#4FB372"))
	# 6 Colorful Corals across seabed
	SB.add_region(r, "Brain Coral", SB.mushroom_cap(275, 515, 68, 56), Color("#E88E54"))
	SB.add_region(r, "Pink Sea Fan", SB.canopy(415, 465, 76, 62, 8, 0.16), Color("#EB6E8D"))
	SB.add_region(r, "Coral Branch 1", SB.petal(515, 515, 115, 32, -1.95), Color("#F0654A"))
	SB.add_region(r, "Coral Branch 2", SB.petal(525, 515, 125, 32, -1.55), Color("#F2884B"))
	SB.add_region(r, "Coral Branch 3", SB.petal(535, 515, 110, 32, -1.15), Color("#F0654A"))
	SB.add_region(r, "Violet Anemone", SB.canopy(195, 535, 58, 42, 7, 0.18), Color("#9B6BC2"))
	# 3 Striped Tropical Fish (each: tail, body, stripe = 3 parts -> 9 parts -> 28)
	var fishes := [
		[280.0, 215.0, 1.0, Color("#FFBF3F"), Color("#FFFFFF")],
		[525.0, 275.0, -1.0, Color("#F26C4F"), Color("#FFF6E5")],
		[395.0, 340.0, 1.0, Color("#56C4D4"), Color("#FFE05A")],
	]
	for i in range(3):
		var fx: float = fishes[i][0]
		var fy: float = fishes[i][1]
		var fd: float = fishes[i][2]
		SB.add_region(r, "Reef Fish %d Tail" % (i + 1), SB.fish_tail(fx - 46 * fd, fy, 38, 46, fd), fishes[i][4])
		SB.add_region(r, "Reef Fish %d Body" % (i + 1), SB.fish_body(fx, fy, 56, 32, fd), fishes[i][3])
		SB.add_region(r, "Reef Fish %d Stripe" % (i + 1), SB.rect(fx - 10, fy - 27, 20, 54), fishes[i][4])
	# 7 Rising Air Bubbles & Sea Star (total 35!)
	var bubs := [Vector2(215, 115), Vector2(365, 130), Vector2(465, 155), Vector2(585, 120), Vector2(310, 385), Vector2(615, 385)]
	for i in range(6):
		SB.add_region(r, "Bubble %d" % (i + 1), SB.circle(bubs[i].x, bubs[i].y, 18 + (i % 2) * 6), Color("#B8EBF7"))
	SB.add_region(r, "Reef Starfish", SB.star(405, 555, 28, 12, 5), Color("#F5B841"))


# LV 30: Sunset Fjord (36 parts)
static func _lv30_sunset_fjord(r: Array) -> void:
	# 4 Sunset sky bands
	SB.add_region(r, "Zenith Sky", SB.rect(0, 0, 800, 95), Color("#4A568C"))
	SB.add_region(r, "Rose Sky", SB.rect(0, 90, 800, 95), Color("#B36B88"))
	SB.add_region(r, "Coral Sky", SB.rect(0, 180, 800, 95), Color("#EB906B"))
	SB.add_region(r, "Golden Horizon", SB.rect(0, 270, 800, 95), Color("#FAD07D"))
	SB.add_region(r, "Fjord Sun", SB.circle(400, 290, 62), Color("#FFF3A6"))
	# 4 Steep Fjord Cliffs (2 left, 2 right) + 4 Snowfields = 8 parts -> 13
	SB.add_region(r, "Far Cliff Left", SB.mountain(-40, 370, 135, 105, 375), Color("#586882"))
	SB.add_region(r, "Far Cliff Right", SB.mountain(430, 840, 665, 115, 375), Color("#4E5D78"))
	SB.add_region(r, "Near Cliff Left", SB.mountain(-60, 315, 75, 180, 445), Color("#3D4E63"))
	SB.add_region(r, "Near Cliff Right", SB.mountain(485, 860, 725, 185, 445), Color("#344459"))
	SB.add_region(r, "Snowcap Left 1", SB.mountain_snowcap(-40, 370, 135, 105, 375, 0.34), Color("#F7EDE8"))
	SB.add_region(r, "Snowcap Right 1", SB.mountain_snowcap(430, 840, 665, 115, 375, 0.34), Color("#F7EDE8"))
	SB.add_region(r, "Snowcap Left 2", SB.mountain_snowcap(-60, 315, 75, 180, 445, 0.30), Color("#E8DFE3"))
	SB.add_region(r, "Snowcap Right 2", SB.mountain_snowcap(485, 860, 725, 185, 445, 0.30), Color("#E8DFE3"))
	# Mirrored Fjord Water (5 horizontal reflection bands + 3 sun reflections = 8 parts -> 21)
	SB.add_region(r, "Water Mirror 1", SB.rect(0, 360, 800, 52), Color("#E8A776"))
	SB.add_region(r, "Water Mirror 2", SB.rect(0, 410, 800, 50), Color("#B87B8C"))
	SB.add_region(r, "Water Mirror 3", SB.rect(0, 458, 800, 50), Color("#6C6E96"))
	SB.add_region(r, "Water Mirror 4", SB.rect(0, 506, 800, 50), Color("#445D85"))
	SB.add_region(r, "Water Deep Front", SB.rect(0, 554, 800, 52), Color("#2D466E"))
	SB.add_region(r, "Sun Mirror 1", SB.ellipse(400, 392, 92, 13), Color("#FFEBA0"))
	SB.add_region(r, "Sun Mirror 2", SB.ellipse(400, 436, 72, 12), Color("#FFE08A"))
	SB.add_region(r, "Sun Mirror 3", SB.ellipse(400, 480, 54, 11), Color("#F7C476"))
	# Pine-lined Rocky Foreground Shores (2 shores + 6 pines + 4 rocks + 3 kayak parts = 15 parts -> total 36!)
	SB.add_region(r, "Left Pine Point", SB.hill(565, 470, 95, -10, 290, 145), Color("#2D5744"))
	SB.add_region(r, "Right Pine Point", SB.hill(565, 470, 705, 510, 810, 145), Color("#264A3B"))
	var spx := [55.0, 125.0, 195.0, 605.0, 675.0, 745.0]
	for i in range(6):
		SB.add_region(r, "Fjord Pine %d" % (i + 1), SB.pine_tier(spx[i], 380 + (i % 2) * 35, 76, 115), Color("#1E4235") if i % 2 == 0 else Color("#2B5C47"))
	SB.add_region(r, "Shore Rock L1", SB.rock(110, 560, 50, 28, 1.2), Color("#647078"))
	SB.add_region(r, "Shore Rock L2", SB.rock(210, 575, 42, 24, 2.3), Color("#7D8991"))
	SB.add_region(r, "Shore Rock R1", SB.rock(690, 560, 50, 28, 3.4), Color("#647078"))
	SB.add_region(r, "Shore Rock R2", SB.rock(590, 575, 42, 24, 4.5), Color("#7D8991"))
	# Explorer Kayak on calm water
	SB.add_region(r, "Kayak Hull", SB.boat_hull(400, 540, 136, 26), Color("#E35A3B"))
	SB.add_region(r, "Kayaker", SB.circle(400, 514, 15), Color("#2E3B46"))
	SB.add_region(r, "Kayak Paddle", SB.rounded_rect(355, 518, 92, 10, 4), Color("#E6C07B"))


# ===================== CHAPTER 4: MOUNTAIN PEAKS (31-40) =====================

# LV 31: Alpine Sunrise (37 parts)
static func _lv31_alpine_sunrise(r: Array) -> void:
	SB.add_region(r, "Alpine Sky", SB.rect(0, 0, 800, 360), Color("#F6C28B"))
	# 9 Radiant Sunrise Rays!
	for i in range(9):
		var ang := PI + 0.08 + float(i) * ((PI - 0.16) / 8.0)
		SB.add_region(r, "Sunrise Ray %d" % (i + 1), SB.sun_ray(400, 155, 52, 560, ang, 0.08, 0.08), Color("#FFE596") if i % 2 == 0 else Color("#F7AC7E"))
	SB.add_region(r, "Alpine Sun", SB.circle(400, 118, 56), Color("#FFF3A6"))
	# 5 Layered Mountains + 5 Snowcaps = 10 parts -> 21
	var mts := [
		[-40.0, 340.0, 145.0, 155.0, 420.0, Color("#7D86A8")],
		[460.0, 840.0, 655.0, 150.0, 420.0, Color("#737DA0")],
		[130.0, 560.0, 335.0, 115.0, 445.0, Color("#5E6B8F")],
		[330.0, 720.0, 525.0, 135.0, 445.0, Color("#505D80")],
		[220.0, 595.0, 405.0, 195.0, 465.0, Color("#425070")],
	]
	for i in range(5):
		SB.add_region(r, "Peak %d" % (i + 1), SB.mountain(mts[i][0], mts[i][1], mts[i][2], mts[i][3], mts[i][4]), mts[i][5])
		SB.add_region(r, "Snowcap %d" % (i + 1), SB.mountain_snowcap(mts[i][0], mts[i][1], mts[i][2], mts[i][3], mts[i][4], 0.34), Color("#FAF5F2"))
	# Foothills + Alpine Meadow + Trail (4 parts -> 25)
	SB.add_region(r, "Foothill Left", SB.hill(465, 385, 165, -10, 520, 240), Color("#4E8E57"))
	SB.add_region(r, "Foothill Right", SB.hill(465, 390, 640, 280, 810, 240), Color("#427E4D"))
	SB.add_region(r, "Alpine Valley", SB.hill(535, 470, 400, -10, 810, 420), Color("#6AB45E"))
	SB.add_region(r, "Alpine Creek", SB.winding_ribbon(400, 465, 36, 400, 605, 135, 38, 0.7), Color("#58AEE0"))
	# 8 Alpine Pines + 4 Wildflower Clusters (total 37!)
	var pxs := [65.0, 140.0, 215.0, 290.0, 510.0, 585.0, 660.0, 735.0]
	for i in range(8):
		SB.add_region(r, "Alpine Pine %d" % (i + 1), SB.pine_tier(pxs[i], 395 + (i % 2) * 28, 72, 108), Color("#265E3B") if i % 2 == 0 else Color("#337548"))
	var fxs := [105.0, 260.0, 540.0, 695.0]
	for i in range(4):
		SB.add_region(r, "Alpine Bloom %d" % (i + 1), SB.circle(fxs[i], 555, 22), Color("#FFD84D") if i % 2 == 0 else Color("#F288A4"))


# LV 32: Terraced Valley (38 parts)
static func _lv32_terraced_valley(r: Array) -> void:
	SB.add_region(r, "Tuscan Sky", SB.rect(0, 0, 800, 265), Color("#A6DCFA"))
	SB.add_region(r, "Warm Sun", SB.circle(675, 92, 48), Color("#FFE05A"))
	SB.add_region(r, "Cloud 1", SB.cloud(175, 85, 0.9, 0.72), Color("#FFFFFF"))
	SB.add_region(r, "Cloud 2", SB.cloud(445, 105, 0.85, 0.68), Color("#FFFFFF"))
	SB.add_region(r, "Far Blue Ridge", SB.hill(265, 175, 260, -10, 810, 360, 320), Color("#8AA8BD"))
	# 10 Patchwork Terraced Hillside Fields! (5 rows x 2 halves = 10 -> 15)
	var row_cols := [
		[Color("#A2CF6D"), Color("#E6C667")],
		[Color("#7BB858"), Color("#D4A955")],
		[Color("#E3C264"), Color("#63A44E")],
		[Color("#56964B"), Color("#C98E48")],
		[Color("#78B557"), Color("#4B8744")],
	]
	for i in range(5):
		var yt := 245.0 + float(i) * 70.0
		var yb := yt + 78.0
		SB.add_region(r, "West Terrace %d" % (i + 1), SB.wave_band(yt, yb, 14, 1.0, float(i) * 0.7, 14, 1.0, float(i) * 0.7 + 0.5, -10, 425), row_cols[i][0])
		SB.add_region(r, "East Terrace %d" % (i + 1), SB.wave_band(yt, yb, 14, 1.0, float(i) * 0.7 + 1.4, 14, 1.0, float(i) * 0.7 + 1.9, 385, 810), row_cols[i][1])
	# Winding Golden Valley Road (1 -> 16)
	SB.add_region(r, "Valley Road", SB.winding_ribbon(410, 245, 18, 395, 605, 98, 52, 1.2), Color("#EAD3A4"))
	# Stone Farmhouse on ridge (7 parts -> 23)
	SB.add_region(r, "Villa Main Wall", SB.rect(195, 225, 122, 74), Color("#F5E6CE"))
	SB.add_region(r, "Villa Side Wing", SB.rect(314, 248, 58, 51), Color("#EAD5B5"))
	SB.add_region(r, "Villa Main Roof", SB.trapezoid(256, 192, 228, 108, 138), Color("#C75A3C"))
	SB.add_region(r, "Villa Wing Roof", SB.trapezoid(343, 225, 250, 48, 68), Color("#B54E34"))
	SB.add_region(r, "Villa Window 1", SB.rect(215, 245, 22, 24), Color("#6BA8CE"))
	SB.add_region(r, "Villa Window 2", SB.rect(275, 245, 22, 24), Color("#6BA8CE"))
	SB.add_region(r, "Villa Door", SB.arch_dome(256, 299, 24, 34), Color("#7A4D30"))
	# 10 Tall Italian Cypress Trees lining the road & hills -> 33
	var cyps := [
		Vector2(145, 290), Vector2(175, 285), Vector2(540, 285), Vector2(585, 290), Vector2(635, 305),
		Vector2(290, 405), Vector2(495, 420), Vector2(215, 515), Vector2(585, 520), Vector2(685, 505),
	]
	for i in range(10):
		SB.add_region(r, "Cypress Tree %d" % (i + 1), SB.ellipse(cyps[i].x, cyps[i].y - 36, 17, 52), Color("#2D663E") if i % 2 == 0 else Color("#3B7A4A"))
	# 5 Sunlit Hay Bales across foreground fields (total 38!)
	var bales := [Vector2(105, 485), Vector2(145, 555), Vector2(495, 545), Vector2(655, 435), Vector2(735, 560)]
	for i in range(5):
		SB.add_region(r, "Hay Bale %d" % (i + 1), SB.circle(bales[i].x, bales[i].y, 24), Color("#EBC35B"))


# LV 33: Canyon Arches (39 parts)
static func _lv33_canyon_arches(r: Array) -> void:
	SB.add_region(r, "Desert Top Sky", SB.rect(0, 0, 800, 145), Color("#69AEE0"))
	SB.add_region(r, "Desert Warm Sky", SB.rect(0, 140, 800, 170), Color("#F6C994"))
	SB.add_region(r, "Desert Sun", SB.circle(400, 225, 56), Color("#FFF199"))
	# 4 Distant Mesas (4 parts -> 7)
	SB.add_region(r, "Far Mesa 1", SB.trapezoid(120, 215, 355, 130, 210), Color("#C97D5D"))
	SB.add_region(r, "Far Mesa 2", SB.trapezoid(680, 205, 355, 140, 220), Color("#BD7052"))
	SB.add_region(r, "Mid Butte L", SB.trapezoid(220, 265, 385, 95, 165), Color("#B86245"))
	SB.add_region(r, "Mid Butte R", SB.trapezoid(585, 270, 385, 105, 175), Color("#B86245"))
	# 3 Stratified Canyon Floor Bands + River (4 parts -> 11)
	SB.add_region(r, "Canyon Rim", SB.wave_band(345, 425, 10, 2.0, 0.3, 12, 2.0, 1.1), Color("#D68554"))
	SB.add_region(r, "Red Sand Floor", SB.wave_band(420, 515, 12, 2.0, 1.1, 10, 2.0, 2.0), Color("#E39E68"))
	SB.add_region(r, "Foreground Sand", SB.rect(0, 510, 800, 95), Color("#C97B4B"))
	SB.add_region(r, "Canyon River", SB.winding_ribbon(400, 355, 34, 400, 605, 150, 44, 0.8), Color("#4695C2"))
	# Iconic Natural Sandstone Arch built from 7 distinct carved rock segments! -> 18
	SB.add_region(r, "Arch Pillar L Base", SB.trapezoid(145, 355, 515, 105, 148), Color("#B85035"))
	SB.add_region(r, "Arch Pillar L Mid", SB.trapezoid(155, 225, 360, 95, 112), Color("#CC6242"))
	SB.add_region(r, "Arch Pillar R Base", SB.trapezoid(655, 355, 515, 105, 148), Color("#A8462E"))
	SB.add_region(r, "Arch Pillar R Mid", SB.trapezoid(645, 225, 360, 95, 112), Color("#C25A3C"))
	SB.add_region(r, "Arch Span Left", SB.rainbow_arc(400, 355, 200, 278, PI * 1.04, PI * 1.38, 12), Color("#D9724B"))
	SB.add_region(r, "Arch Span Crown", SB.rainbow_arc(400, 355, 200, 278, PI * 1.38, PI * 1.62, 12), Color("#E68B5A"))
	SB.add_region(r, "Arch Span Right", SB.rainbow_arc(400, 355, 200, 278, PI * 1.62, PI * 1.96, 12), Color("#D16944"))
	# 4 Saguaro Cacti (each: main trunk + 2 arms = 3 parts -> 12 parts -> 30)
	var cacti := [
		[75.0, 555.0, 0.95], [265.0, 540.0, 0.82], [535.0, 540.0, 0.82], [725.0, 555.0, 0.95]
	]
	for i in range(4):
		var cx: float = cacti[i][0]
		var cy: float = cacti[i][1]
		var sc: float = cacti[i][2]
		SB.add_region(r, "Saguaro %d Stem" % (i + 1), SB.rounded_rect(cx - 14 * sc, cy - 125 * sc, 28 * sc, 130 * sc, 12 * sc), Color("#468F50"))
		SB.add_region(r, "Saguaro %d Left Arm" % (i + 1), SB.curved_stalk(Vector2(cx - 12 * sc, cy - 55 * sc), Vector2(cx - 44 * sc, cy - 102 * sc), -14 * sc, 18 * sc, 15 * sc), Color("#58A35E"))
		SB.add_region(r, "Saguaro %d Right Arm" % (i + 1), SB.curved_stalk(Vector2(cx + 12 * sc, cy - 72 * sc), Vector2(cx + 44 * sc, cy - 115 * sc), 14 * sc, 18 * sc, 15 * sc), Color("#3A7D46"))
	# 9 Desert Boulders, Agave & Clouds (total 39!)
	SB.add_region(r, "Desert Cloud L", SB.cloud(265, 80, 0.72, 0.58), Color("#FFF4E6"))
	SB.add_region(r, "Desert Cloud R", SB.cloud(545, 78, 0.72, 0.58), Color("#FFF4E6"))
	var rocks := [Vector2(175, 565), Vector2(325, 565), Vector2(475, 565), Vector2(625, 565)]
	for i in range(4):
		SB.add_region(r, "Sandstone Rock %d" % (i + 1), SB.rock(rocks[i].x, rocks[i].y, 38, 22, float(i + 1)), Color("#9E4D36") if i % 2 == 0 else Color("#B56345"))
	SB.add_region(r, "Agave Center", SB.grass_tuft(400, 585, 66, 56), Color("#529E6E"))
	SB.add_region(r, "Desert Sun Halo", SB.circle(400, 148, 16), Color("#FFE28A"))
	SB.add_region(r, "Canyon Hawk", SB.petal(400, 108, 52, 16, -0.1), Color("#5C3A2C"))


# LV 34: Glacier Lake (40 parts)
static func _lv34_glacier_lake(r: Array) -> void:
	SB.add_region(r, "Arctic Sky", SB.rect(0, 0, 800, 320), Color("#98D2F5"))
	SB.add_region(r, "Crisp Horizon", SB.rect(0, 130, 800, 210), Color("#D2EEFC"))
	SB.add_region(r, "Arctic Sun", SB.circle(155, 82, 44), Color("#FFF19C"))
	SB.add_region(r, "Cloud 1", SB.cloud(395, 72, 0.88, 0.62), Color("#FFFFFF"))
	SB.add_region(r, "Cloud 2", SB.cloud(655, 82, 0.82, 0.60), Color("#FFFFFF"))
	# 4 Jagged Peaks + 4 Snowcaps + 4 Shadow Facets = 12 parts -> 17
	var gmt := [
		[-30.0, 295.0, 125.0, 145.0, 340.0],
		[155.0, 505.0, 325.0, 120.0, 340.0],
		[355.0, 685.0, 515.0, 130.0, 340.0],
		[540.0, 840.0, 695.0, 155.0, 340.0],
	]
	for i in range(4):
		SB.add_region(r, "Glacier Peak %d" % (i + 1), SB.mountain(gmt[i][0], gmt[i][1], gmt[i][2], gmt[i][3], gmt[i][4]), Color("#6A84A3"))
		SB.add_region(r, "Peak Shade %d" % (i + 1), PackedVector2Array([Vector2(gmt[i][2], gmt[i][3]), Vector2(gmt[i][1], gmt[i][4]), Vector2(gmt[i][2] + 15.0, gmt[i][4])]), Color("#4E6887"))
		SB.add_region(r, "Peak Snow %d" % (i + 1), SB.mountain_snowcap(gmt[i][0], gmt[i][1], gmt[i][2], gmt[i][3], gmt[i][4], 0.36), Color("#F6FAFC"))
	# Turquoise Lake base before glacier wall so glacier meets the water cleanly
	SB.add_region(r, "Lake Far Water", SB.rect(0, 335, 800, 140), Color("#3FA5BF"))
	SB.add_region(r, "Lake Near Water", SB.rect(0, 470, 800, 135), Color("#2B87A6"))
	# Winding Blue Glacier Tongue flowing down into lake (3 facets -> 22)
	SB.add_region(r, "Glacier Upper", SB.trapezoid(420, 245, 315, 76, 135), Color("#BBEAF7"))
	SB.add_region(r, "Glacier Mid", SB.trapezoid(420, 310, 365, 132, 185), Color("#8CD4EE"))
	SB.add_region(r, "Glacier Wall", SB.rect(325, 355, 190, 34), Color("#5DB7DB"))
	# 4 Icebergs (2 facets each = 8 -> 30)
	var bergs := [[215.0, 435.0, 1.0], [585.0, 430.0, 0.95], [355.0, 495.0, 1.1], [525.0, 525.0, 0.88]]
	for i in range(4):
		var bx: float = bergs[i][0]
		var by: float = bergs[i][1]
		var sc: float = bergs[i][2]
		SB.add_region(r, "Iceberg %d Top" % (i + 1), PackedVector2Array([Vector2(bx - 52 * sc, by), Vector2(bx - 16 * sc, by - 46 * sc), Vector2(bx + 24 * sc, by - 34 * sc), Vector2(bx + 54 * sc, by)]), Color("#EFFAFF"))
		SB.add_region(r, "Iceberg %d Shade" % (i + 1), PackedVector2Array([Vector2(bx - 52 * sc, by), Vector2(bx + 54 * sc, by), Vector2(bx + 42 * sc, by + 20 * sc), Vector2(bx - 42 * sc, by + 20 * sc)]), Color("#8CD8ED"))
	# Rocky Shoreline + 6 Frosted Pines + 2 Shore Rocks (total 40!)
	SB.add_region(r, "Left Rocky Shore", SB.hill(580, 485, 85, -10, 275, 135), Color("#6D7F8A"))
	SB.add_region(r, "Right Rocky Shore", SB.hill(580, 485, 715, 525, 810, 135), Color("#5E707B"))
	var fpx := [48.0, 112.0, 175.0, 625.0, 688.0, 752.0]
	for i in range(6):
		SB.add_region(r, "Spruce %d" % (i + 1), SB.pine_tier(fpx[i], 405 + (i % 2) * 32, 68, 108), Color("#2A6B52") if i % 2 == 0 else Color("#398265"))
	SB.add_region(r, "Shore Boulder L", SB.rock(115, 565, 50, 28, 1.5), Color("#8B9CA6"))
	SB.add_region(r, "Shore Boulder R", SB.rock(685, 565, 50, 28, 2.5), Color("#8B9CA6"))


# LV 35: Balloon Horizon (41 parts)
static func _lv35_balloon_horizon(r: Array) -> void:
	SB.add_region(r, "Dawn Sky 1", SB.rect(0, 0, 800, 135), Color("#7FAEE3"))
	SB.add_region(r, "Dawn Sky 2", SB.rect(0, 130, 800, 135), Color("#B8D7F5"))
	SB.add_region(r, "Dawn Sky 3", SB.rect(0, 260, 800, 140), Color("#FCE3BE"))
	SB.add_region(r, "Morning Sun", SB.circle(400, 355, 62), Color("#FFF094"))
	SB.add_region(r, "Cloud Left", SB.cloud(135, 315, 0.9, 0.65), Color("#FFFFFF"))
	SB.add_region(r, "Cloud Right", SB.cloud(665, 310, 0.9, 0.65), Color("#FFFFFF"))
	# 5 Layered Mountain Ridges across bottom (5 parts -> 11)
	SB.add_region(r, "Ridge 1", SB.hill(425, 340, 180, -10, 810, 340), Color("#90A5BF"))
	SB.add_region(r, "Ridge 2", SB.hill(455, 365, 610, -10, 810, 340), Color("#7591AD"))
	SB.add_region(r, "Ridge 3", SB.hill(495, 415, 290, -10, 810, 360), Color("#5D8E6B"))
	SB.add_region(r, "Ridge 4", SB.hill(535, 465, 560, -10, 810, 380), Color("#4A8054"))
	SB.add_region(r, "Valley Floor", SB.hill(575, 520, 240, -10, 810, 420), Color("#3A6E47"))
	# 4 Patterned Hot Air Balloons (each: envelope + 3 decorative horizontal/vertical panels + basket = 5 parts -> 20 parts -> 31)
	var b_specs := [
		[195.0, 165.0, 74.0, 86.0, Color("#E3524A"), Color("#FFD44D"), Color("#FAF5EC")],
		[415.0, 130.0, 84.0, 96.0, Color("#3E85C2"), Color("#F5A623"), Color("#FFFFFF")],
		[615.0, 185.0, 68.0, 78.0, Color("#8D5FB8"), Color("#F288A8"), Color("#FFE596")],
		[315.0, 295.0, 52.0, 60.0, Color("#49A66A"), Color("#FFCB47"), Color("#FFF7E6")],
	]
	for i in range(4):
		var bx: float = b_specs[i][0]
		var by: float = b_specs[i][1]
		var rx: float = b_specs[i][2]
		var ry: float = b_specs[i][3]
		SB.add_region(r, "Balloon %d Body" % (i + 1), SB.hot_air_balloon(bx, by, rx, ry), b_specs[i][4])
		SB.add_region(r, "Balloon %d Band 1" % (i + 1), SB.ellipse(bx, by - ry * 0.25, rx * 0.90, ry * 0.20), b_specs[i][5])
		SB.add_region(r, "Balloon %d Band 2" % (i + 1), SB.ellipse(bx, by + ry * 0.12, rx * 0.82, ry * 0.18), b_specs[i][6])
		SB.add_region(r, "Balloon %d Stripe" % (i + 1), SB.ellipse(bx, by - ry * 0.08, rx * 0.30, ry * 0.78), b_specs[i][5])
		SB.add_region(r, "Balloon %d Basket" % (i + 1), SB.trapezoid(bx, by + ry + 12, by + ry + 36, rx * 0.44, rx * 0.34), Color("#9E6D43"))
	# 10 Valley Pines & Distant Tiny Balloons (total 41!)
	var vpx := [70.0, 145.0, 225.0, 495.0, 575.0, 655.0, 730.0]
	for i in range(7):
		SB.add_region(r, "Ridge Pine %d" % (i + 1), SB.pine_tier(vpx[i], 485 + (i % 2) * 20, 62, 92), Color("#255438") if i % 2 == 0 else Color("#326B46"))
	SB.add_region(r, "Distant Balloon 1", SB.circle(525, 295, 22), Color("#F06A5B"))
	SB.add_region(r, "Distant Balloon 2", SB.circle(105, 215, 20), Color("#F5C249"))
	SB.add_region(r, "Distant Balloon 3", SB.circle(725, 240, 20), Color("#59B3A2"))


# LV 36: Caldera Peak (42 parts)
static func _lv36_caldera_peak(r: Array) -> void:
	SB.add_region(r, "Volcanic Sky Top", SB.rect(0, 0, 800, 155), Color("#3A355C"))
	SB.add_region(r, "Volcanic Sky Mid", SB.rect(0, 150, 800, 155), Color("#8C4E63"))
	SB.add_region(r, "Volcanic Horizon", SB.rect(0, 300, 800, 140), Color("#D97A54"))
	# 6 Rising Plume Clouds from Crater (6 parts -> 9)
	var plumes := [
		[400.0, 165.0, 56.0], [345.0, 125.0, 50.0], [455.0, 118.0, 52.0],
		[395.0, 78.0, 58.0], [290.0, 78.0, 46.0], [515.0, 72.0, 46.0],
	]
	for i in range(6):
		SB.add_region(r, "Plume Cloud %d" % (i + 1), SB.circle(plumes[i][0], plumes[i][1], plumes[i][2]), Color("#C4B7BF") if i % 2 == 0 else Color("#9C8F9B"))
	# Flanking Ridges + Main Volcano Cone + Caldera Rim (5 parts -> 14)
	SB.add_region(r, "West Ridge", SB.mountain(-40, 325, 115, 245, 455), Color("#5A4A5E"))
	SB.add_region(r, "East Ridge", SB.mountain(475, 840, 685, 235, 455), Color("#4E3F54"))
	SB.add_region(r, "Volcano Cone Left", PackedVector2Array([Vector2(115, 465), Vector2(335, 195), Vector2(400, 195), Vector2(400, 465)]), Color("#52454C"))
	SB.add_region(r, "Volcano Cone Right", PackedVector2Array([Vector2(400, 195), Vector2(465, 195), Vector2(685, 465), Vector2(400, 465)]), Color("#3E343B"))
	SB.add_region(r, "Glowing Caldera", SB.ellipse(400, 200, 68, 20), Color("#FFCB3D"))
	# 6 Glowing Lava Streams cascading down slopes -> 20
	SB.add_region(r, "Lava Stream 1", SB.curved_stalk(Vector2(375, 205), Vector2(280, 445), -24, 24, 34), Color("#F25C2A"))
	SB.add_region(r, "Lava Core 1", SB.curved_stalk(Vector2(375, 210), Vector2(292, 425), -20, 12, 16), Color("#FFE05A"))
	SB.add_region(r, "Lava Stream 2", SB.curved_stalk(Vector2(425, 205), Vector2(525, 445), 24, 24, 34), Color("#F25C2A"))
	SB.add_region(r, "Lava Core 2", SB.curved_stalk(Vector2(425, 210), Vector2(512, 425), 20, 12, 16), Color("#FFE05A"))
	SB.add_region(r, "Lava Stream 3", SB.curved_stalk(Vector2(400, 210), Vector2(405, 455), 14, 22, 32), Color("#E84A27"))
	SB.add_region(r, "Lava Pool", SB.ellipse(400, 455, 145, 28), Color("#FF9436"))
	# Foothill Forest & Crater Lake (4 parts -> 24)
	SB.add_region(r, "Crater Lake", SB.rect(0, 455, 800, 150), Color("#2B5A7A"))
	SB.add_region(r, "Lake Lava Glow", SB.ellipse(400, 520, 185, 36), Color("#EB8852"))
	SB.add_region(r, "Left Foothill", SB.hill(565, 445, 115, -10, 310, 145), Color("#386E4A"))
	SB.add_region(r, "Right Foothill", SB.hill(565, 445, 685, 490, 810, 145), Color("#2E5E40"))
	# 10 Pines + 8 Volcanic Sparks/Stones (total 42!)
	var px := [45.0, 95.0, 148.0, 200.0, 250.0, 550.0, 600.0, 652.0, 705.0, 755.0]
	for i in range(10):
		SB.add_region(r, "Foothill Pine %d" % (i + 1), SB.pine_tier(px[i], 395 + (i % 2) * 28, 62, 96), Color("#214D35") if i % 2 == 0 else Color("#2E6645"))
	var embers := [Vector2(215, 145), Vector2(595, 150), Vector2(260, 215), Vector2(545, 220)]
	for i in range(4):
		SB.add_region(r, "Volcanic Ember %d" % (i + 1), SB.star(embers[i].x, embers[i].y, 18, 8, 4), Color("#FFD954"))
	var bld := [Vector2(100, 560), Vector2(225, 570), Vector2(575, 570), Vector2(700, 560)]
	for i in range(4):
		SB.add_region(r, "Basalt Rock %d" % (i + 1), SB.rock(bld[i].x, bld[i].y, 44, 24, float(i + 1)), Color("#4C545C"))


# LV 37: Alpine Chalet (43 parts)
static func _lv37_alpine_chalet(r: Array) -> void:
	SB.add_region(r, "Winter Twilight Sky", SB.rect(0, 0, 800, 345), Color("#1E325C"))
	SB.add_region(r, "Aurora Band 1", SB.wave_band(55, 118, 18, 1.5, 0.0, 16, 1.5, 0.5), Color("#5FD4A6"))
	SB.add_region(r, "Aurora Band 2", SB.wave_band(115, 165, 16, 1.5, 0.5, 14, 1.5, 1.1), Color("#7B8CE0"))
	SB.add_region(r, "Winter Moon", SB.circle(135, 95, 42), Color("#FFF3BA"))
	for i in range(4):
		var st: Vector2 = [Vector2(275, 58), Vector2(465, 52), Vector2(615, 72), Vector2(720, 118)][i]
		SB.add_region(r, "Winter Star %d" % (i + 1), SB.star(st.x, st.y, 16, 7, 5), Color("#FFF6C4"))
	# 3 Snowy Mountains + 3 Snowcaps = 6 parts -> 14
	SB.add_region(r, "Alpine Peak L", SB.mountain(-30, 365, 155, 145, 395), Color("#4A628A"))
	SB.add_region(r, "Alpine Peak C", SB.mountain(195, 615, 405, 115, 395), Color("#3D5378"))
	SB.add_region(r, "Alpine Peak R", SB.mountain(445, 835, 650, 145, 395), Color("#4A628A"))
	SB.add_region(r, "Snowcap L", SB.mountain_snowcap(-30, 365, 155, 145, 395, 0.40), Color("#F0F6FA"))
	SB.add_region(r, "Snowcap C", SB.mountain_snowcap(195, 615, 405, 115, 395, 0.42), Color("#FFFFFF"))
	SB.add_region(r, "Snowcap R", SB.mountain_snowcap(445, 835, 650, 145, 395, 0.40), Color("#F0F6FA"))
	# 3 Snow Slopes + Path (4 parts -> 18)
	SB.add_region(r, "Back Snow Slope", SB.hill(410, 345, 225, -10, 810, 350), Color("#D8EBF7"))
	SB.add_region(r, "Chalet Snow Mound", SB.hill(495, 415, 425, -10, 810, 380), Color("#EBF5FC"))
	SB.add_region(r, "Front Snowdrift", SB.hill(560, 505, 615, -10, 810, 410), Color("#FFFFFF"))
	SB.add_region(r, "Lantern Path", SB.winding_ribbon(400, 470, 46, 365, 605, 132, 36, 0.6), Color("#B8D4E8"))
	# Detailed Alpine Chalet (13 parts -> 31)
	SB.add_region(r, "Chalet Stone Base", SB.rect(285, 425, 230, 52), Color("#8B969E"))
	SB.add_region(r, "Chalet Timber Wall", SB.rect(295, 335, 210, 92), Color("#A66B41"))
	SB.add_region(r, "Chalet Gable", PackedVector2Array([Vector2(285, 338), Vector2(400, 245), Vector2(515, 338)]), Color("#BD7E4E"))
	SB.add_region(r, "Chalet Chimney", SB.rect(455, 235, 28, 62), Color("#7D5645"))
	SB.add_region(r, "Chimney Smoke 1", SB.circle(475, 210, 18), Color("#E3ECF2"))
	SB.add_region(r, "Chimney Smoke 2", SB.circle(498, 182, 22), Color("#EEF5FA"))
	SB.add_region(r, "Roof Left Snow", PackedVector2Array([Vector2(252, 345), Vector2(400, 225), Vector2(400, 252), Vector2(272, 355)]), Color("#FFFFFF"))
	SB.add_region(r, "Roof Right Snow", PackedVector2Array([Vector2(400, 225), Vector2(548, 345), Vector2(528, 355), Vector2(400, 252)]), Color("#E6F2FA"))
	SB.add_region(r, "Chalet Balcony", SB.rect(342, 336, 116, 22), Color("#75482B"))
	SB.add_region(r, "Gable Window", SB.circle(400, 295, 20), Color("#FFE278"))
	SB.add_region(r, "Chalet Window L", SB.rect(318, 370, 44, 42), Color("#FFE278"))
	SB.add_region(r, "Chalet Window R", SB.rect(438, 370, 44, 42), Color("#FFE278"))
	SB.add_region(r, "Chalet Door", SB.arch_dome(400, 477, 42, 62), Color("#633C24"))
	# 6 Frosted Pines (each: green body + snow crown = 2 parts -> 12 parts -> total 43!)
	var spx := [78.0, 155.0, 225.0, 575.0, 645.0, 722.0]
	for i in range(6):
		var ty := 355.0 + (i % 2) * 32.0
		SB.add_region(r, "Winter Pine %d" % (i + 1), SB.pine_tier(spx[i], ty, 82, 132), Color("#235442") if i % 2 == 0 else Color("#2E6952"))
		SB.add_region(r, "Pine Snow %d" % (i + 1), SB.pine_tier(spx[i], ty, 52, 54), Color("#F7FBFF"))


# LV 38: Canyon Falls (44 parts)
static func _lv38_canyon_falls(r: Array) -> void:
	SB.add_region(r, "Canyon Sky", SB.rect(0, 0, 800, 210), Color("#98D4F5"))
	SB.add_region(r, "Canyon Sun", SB.circle(400, 95, 48), Color("#FFE05D"))
	SB.add_region(r, "Cloud Left", SB.cloud(175, 78, 0.85, 0.65), Color("#FFFFFF"))
	SB.add_region(r, "Cloud Right", SB.cloud(625, 78, 0.85, 0.65), Color("#FFFFFF"))
	# 6 Horizontal Stratified Cliff Bands Left + 6 Right = 12 parts -> 16
	var strata_cols := [Color("#D67A4B"), Color("#E6A367"), Color("#B8583B"), Color("#D98852"), Color("#9E4A34"), Color("#C97448")]
	for i in range(6):
		var y0 := 155.0 + float(i) * 52.0
		var y1 := y0 + 56.0
		var inset := float(i) * 10.0
		SB.add_region(r, "West Stratum %d" % (i + 1), PackedVector2Array([Vector2(0, y0), Vector2(315 - inset * 0.4, y0 + 8), Vector2(305 - inset * 0.4, y1), Vector2(0, y1)]), strata_cols[i])
		SB.add_region(r, "East Stratum %d" % (i + 1), PackedVector2Array([Vector2(485 + inset * 0.4, y0 + 8), Vector2(800, y0), Vector2(800, y1), Vector2(495 + inset * 0.4, y1)]), strata_cols[(i + 1) % 6])
	# Multi-tier Turquoise Waterfall (9 parts -> 25)
	SB.add_region(r, "Upper Canyon Creek", SB.rect(300, 155, 200, 36), Color("#3FA5BF"))
	SB.add_region(r, "Upper Fall L", SB.trapezoid(350, 185, 315, 58, 72), Color("#6ED0E0"))
	SB.add_region(r, "Upper Fall R", SB.trapezoid(450, 185, 315, 58, 72), Color("#9CE8F2"))
	SB.add_region(r, "Middle Ledge", SB.ellipse(400, 318, 128, 28), Color("#B86744"))
	SB.add_region(r, "Lower Fall L", SB.trapezoid(332, 330, 472, 48, 62), Color("#7DD6E6"))
	SB.add_region(r, "Lower Fall C", SB.trapezoid(400, 330, 478, 56, 70), Color("#C7F4FA"))
	SB.add_region(r, "Lower Fall R", SB.trapezoid(468, 330, 472, 48, 62), Color("#58BDD1"))
	SB.add_region(r, "Splash Foam L", SB.circle(345, 470, 34), Color("#F0FBFC"))
	SB.add_region(r, "Splash Foam R", SB.circle(455, 470, 34), Color("#F0FBFC"))
	# Turquoise Canyon Pool + 2 Ripples + 2 Banks = 5 parts -> 30
	SB.add_region(r, "Canyon Pool", SB.rect(0, 465, 800, 140), Color("#2C8BA6"))
	SB.add_region(r, "Pool Shimmer 1", SB.ellipse(400, 520, 215, 44), Color("#4DB3C7"))
	SB.add_region(r, "Pool Shimmer 2", SB.ellipse(400, 520, 125, 24), Color("#8CE0EB"))
	SB.add_region(r, "Left Bank Shelf", SB.hill(585, 465, 95, -10, 275, 135), Color("#C7774B"))
	SB.add_region(r, "Right Bank Shelf", SB.hill(585, 465, 705, 525, 810, 135), Color("#B86A40"))
	# 6 Rim Pines + 4 Agave/Cacti + 4 Pool Boulders (total 44!)
	var rpx := [55.0, 135.0, 215.0, 585.0, 665.0, 745.0]
	for i in range(6):
		SB.add_region(r, "Rim Pine %d" % (i + 1), SB.pine_tier(rpx[i], 85 + (i % 2) * 16, 68, 86), Color("#2E7348") if i % 2 == 0 else Color("#3E8A57"))
	var ag := [Vector2(70, 515), Vector2(165, 540), Vector2(635, 540), Vector2(730, 515)]
	for i in range(4):
		SB.add_region(r, "Canyon Agave %d" % (i + 1), SB.grass_tuft(ag[i].x, ag[i].y, 68, 66), Color("#4D9C66"))
	var br := [Vector2(105, 565), Vector2(220, 575), Vector2(580, 575), Vector2(695, 565)]
	for i in range(4):
		SB.add_region(r, "Canyon Boulder %d" % (i + 1), SB.rock(br[i].x, br[i].y, 44, 24, float(i + 1)), Color("#9E5338"))


# LV 39: Soaring Eagle (45 parts)
static func _lv39_soaring_eagle(r: Array) -> void:
	SB.add_region(r, "High Sky Top", SB.rect(0, 0, 800, 165), Color("#5E9ED6"))
	SB.add_region(r, "High Sky Mid", SB.rect(0, 160, 800, 185), Color("#9CD0F2"))
	SB.add_region(r, "Sun Halo Outer", SB.circle(400, 225, 165), Color("#F6E7B8"))
	SB.add_region(r, "Sun Halo Inner", SB.circle(400, 225, 108), Color("#FFF1A6"))
	SB.add_region(r, "Cloud Left", SB.cloud(110, 125, 0.85, 0.65), Color("#FFFFFF"))
	SB.add_region(r, "Cloud Right", SB.cloud(690, 125, 0.85, 0.65), Color("#FFFFFF"))
	# 3 Distant Peaks + 3 Snowcaps + 2 Pine Ridges = 8 parts -> 14
	SB.add_region(r, "West Peak", SB.mountain(-40, 355, 145, 295, 520), Color("#637C9E"))
	SB.add_region(r, "Center Peak", SB.mountain(195, 605, 400, 265, 520), Color("#526B8C"))
	SB.add_region(r, "East Peak", SB.mountain(445, 840, 655, 295, 520), Color("#637C9E"))
	SB.add_region(r, "West Snow", SB.mountain_snowcap(-40, 355, 145, 295, 520, 0.35), Color("#F2F7FA"))
	SB.add_region(r, "Center Snow", SB.mountain_snowcap(195, 605, 400, 265, 520, 0.35), Color("#FFFFFF"))
	SB.add_region(r, "East Snow", SB.mountain_snowcap(445, 840, 655, 295, 520, 0.35), Color("#F2F7FA"))
	SB.add_region(r, "Timberline L", SB.hill(545, 450, 185, -10, 540, 260), Color("#38734A"))
	SB.add_region(r, "Timberline R", SB.hill(545, 455, 625, 260, 810, 260), Color("#2D6340"))
	# 8 Timberline Pines -> 22
	var tpx := [60.0, 140.0, 225.0, 315.0, 485.0, 575.0, 660.0, 740.0]
	for i in range(8):
		SB.add_region(r, "Ridge Pine %d" % (i + 1), SB.pine_tier(tpx[i], 465 + (i % 2) * 22, 66, 98), Color("#1E4D32") if i % 2 == 0 else Color("#2B6341"))
	# Grand Soaring Eagle (23 detailed feather & body sections -> total 45!)
	# 5 Tail feathers
	for i in range(5):
		var ang := PI * 0.5 + (float(i) - 2.0) * 0.22
		SB.add_region(r, "Tail Feather %d" % (i + 1), SB.petal(400, 255, 108, 32, ang), Color("#FAF7F0"))
	# 6 Left primary wing feathers + 6 Right primary wing feathers = 12
	for i in range(6):
		var ang := -PI + 0.12 + float(i) * 0.16
		var len_f := 275.0 - float(i) * 26.0
		SB.add_region(r, "Left Feather %d" % (i + 1), SB.petal(360, 210, len_f, 36, ang), Color("#593B28") if i % 2 == 0 else Color("#734D34"))
	for i in range(6):
		var ang := -0.12 - float(i) * 0.16
		var len_f := 275.0 - float(i) * 26.0
		SB.add_region(r, "Right Feather %d" % (i + 1), SB.petal(440, 210, len_f, 36, ang), Color("#593B28") if i % 2 == 0 else Color("#734D34"))
	# Wing shoulders, body, head, beak, talons (6 parts)
	SB.add_region(r, "Left Wing Shoulder", SB.ellipse(275, 185, 98, 42, 0.22), Color("#855A3C"))
	SB.add_region(r, "Right Wing Shoulder", SB.ellipse(525, 185, 98, 42, -0.22), Color("#855A3C"))
	SB.add_region(r, "Eagle Torso", SB.ellipse(400, 225, 48, 62), Color("#63412B"))
	SB.add_region(r, "Eagle Head", SB.circle(400, 152, 34), Color("#FFFFFF"))
	SB.add_region(r, "Eagle Beak", PackedVector2Array([Vector2(388, 146), Vector2(400, 114), Vector2(412, 146)]), Color("#F5B82E"))
	SB.add_region(r, "Eagle Chest Crest", SB.diamond(400, 218, 24, 30), Color("#946847"))


# LV 40: Four Seasons Ridge (46 parts)
static func _lv40_four_seasons_ridge(r: Array) -> void:
	# 4 Vertical Seasonal Sky Panels (Spring, Summer, Autumn, Winter)
	var sky_cols := [Color("#C2EBFF"), Color("#78C6F2"), Color("#F5BA84"), Color("#3C568A")]
	var names := ["Spring", "Summer", "Autumn", "Winter"]
	for i in range(4):
		SB.add_region(r, "%s Sky" % names[i], SB.rect(float(i) * 200.0, 0, 200, 600), sky_cols[i])
	# 4 Seasonal Celestial Bodies (4 -> 8)
	SB.add_region(r, "Spring Cloud", SB.cloud(100, 88, 0.72, 0.56), Color("#FFFFFF"))
	SB.add_region(r, "Summer Sun", SB.circle(300, 85, 42), Color("#FFE04D"))
	SB.add_region(r, "Autumn Sun", SB.circle(500, 95, 42), Color("#F28E3B"))
	SB.add_region(r, "Winter Moon", SB.crescent(700, 88, 38), Color("#FFF3B8"))
	# 4 Continuous Mountain Peaks + 4 Caps across the 4 seasons (8 -> 16)
	var mt_cols := [Color("#7DA88C"), Color("#568C7D"), Color("#9C6B63"), Color("#587096")]
	var cap_cols := [Color("#B8DCB8"), Color("#8AC2A8"), Color("#D99B72"), Color("#F5FAFF")]
	for i in range(4):
		var x0 := float(i) * 200.0
		SB.add_region(r, "%s Peak" % names[i], SB.mountain(x0 - 20, x0 + 220, x0 + 100, 165 + (i % 2) * 24, 415), mt_cols[i])
		SB.add_region(r, "%s Peak Cap" % names[i], SB.mountain_snowcap(x0 - 20, x0 + 220, x0 + 100, 165 + (i % 2) * 24, 415, 0.36), cap_cols[i])
	# 4 Mid Hills + 4 Foreground Meadows (8 -> 24)
	var mid_cols := [Color("#8ED477"), Color("#52A854"), Color("#D98E3E"), Color("#BBD8EC")]
	var fg_cols := [Color("#6CBF5E"), Color("#3E8F49"), Color("#BA6334"), Color("#EDF6FC")]
	for i in range(4):
		var x0 := float(i) * 200.0
		SB.add_region(r, "%s Hillside" % names[i], SB.rect(x0, 385, 200, 110), mid_cols[i])
		SB.add_region(r, "%s Meadow" % names[i], SB.rect(x0, 490, 200, 115), fg_cols[i])
	# 4 Seasonal Hero Trees (trunk + 2 canopy layers each = 12 parts -> 36)
	var t_cols := [
		[Color("#F7A8C2"), Color("#FFD1E0")], # Cherry Blossom Spring
		[Color("#3A8C47"), Color("#5BB55A")], # Lush Oak Summer
		[Color("#D95634"), Color("#F2A83B")], # Fiery Maple Autumn
		[Color("#2D6352"), Color("#F2F9FF")], # Frosted Pine Winter
	]
	for i in range(4):
		var tx := 100.0 + float(i) * 200.0
		SB.add_region(r, "%s Trunk" % names[i], SB.trunk(tx, 520, 390, 30, 20), Color("#6E462C"))
		if i < 3:
			SB.add_region(r, "%s Canopy Outer" % names[i], SB.canopy(tx, 355, 76, 62, 7, 0.13), t_cols[i][0])
			SB.add_region(r, "%s Canopy Inner" % names[i], SB.canopy(tx, 345, 44, 36, 6, 0.12), t_cols[i][1])
		else:
			SB.add_region(r, "Winter Pine Base", SB.pine_tier(tx, 330, 125, 115), t_cols[i][0])
			SB.add_region(r, "Winter Pine Snow", SB.pine_tier(tx, 270, 92, 85), t_cols[i][1])
	# 10 Seasonal Foreground Details (2-3 per panel -> total 46!)
	SB.add_region(r, "Spring Tulip 1", SB.tulip_cup(55, 545, 36, 40), Color("#F26B8A"))
	SB.add_region(r, "Spring Tulip 2", SB.tulip_cup(148, 550, 36, 40), Color("#FFD24C"))
	SB.add_region(r, "Summer Pond", SB.ellipse(300, 552, 68, 28), Color("#54AEE0"))
	SB.add_region(r, "Summer Daisy", SB.circle(235, 535, 18), Color("#FFF6E5"))
	SB.add_region(r, "Summer Lily", SB.circle(365, 535, 18), Color("#FFCB47"))
	SB.add_region(r, "Autumn Leaf 1", SB.maple_leaf(455, 545, 0.34, -0.3), Color("#E87432"))
	SB.add_region(r, "Autumn Leaf 2", SB.maple_leaf(545, 550, 0.34, 0.3), Color("#C93C38"))
	SB.add_region(r, "Snowflake 1", SB.star(645, 185, 20, 9, 6), Color("#FFFFFF"))
	SB.add_region(r, "Snowflake 2", SB.star(755, 225, 18, 8, 6), Color("#E3F3FC"))
	SB.add_region(r, "Winter Snowman", SB.circle(700, 550, 26), Color("#FFFFFF"))
