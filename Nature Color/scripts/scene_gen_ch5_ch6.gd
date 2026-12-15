class_name SceneGenCh5Ch6
extends RefCounted

const SB := preload("res://scripts/shape_builder.gd")


static func build(level_id: int) -> Array:
	var r: Array = []
	match level_id:
		41: _lv41_monarch_mosaic(r)
		42: _lv42_hibiscus_hummer(r)
		43: _lv43_tree_of_life(r)
		44: _lv44_garden_peacock(r)
		45: _lv45_autumn_fox(r)
		46: _lv46_sea_turtle_reef(r)
		47: _lv47_dragonfly_marsh(r)
		48: _lv48_wildflower_bouquet(r)
		49: _lv49_blossom_songbirds(r)
		50: _lv50_terrarium_dome(r)
		51: _lv51_sun_moon_wheel(r)
		52: _lv52_rainforest_canopy(r)
		53: _lv53_northern_lights(r)
		54: _lv54_oasis_starlight(r)
		55: _lv55_zen_blossom_garden(r)
		56: _lv56_reef_sanctuary(r)
		57: _lv57_alpine_viaduct(r)
		58: _lv58_ancient_treehouse(r)
		59: _lv59_botanical_mandala(r)
		60: _lv60_earths_symphony(r)
	return r


# ===================== CHAPTER 5: BOTANICAL & WILDLIFE (41-50) =====================

# LV 41: Monarch Mosaic (47 parts)
static func _lv41_monarch_mosaic(r: Array) -> void:
	# Radiant 8-sector botanical stained-glass background (8)
	for i in range(8):
		var a0 := TAU * float(i) / 8.0
		var a1 := TAU * float(i + 1) / 8.0
		var col := Color("#CBEBFA") if i % 2 == 0 else Color("#E4F5DE")
		SB.add_region(r, "Garden Ray %d" % (i + 1), SB.ring_wedge(400, 300, 0, 540, a0, a1, 8), col)
	# 4 Corner Blossoms (each: 2 petals + center = 3 -> 12 parts -> 20)
	var corners := [Vector2(85, 85), Vector2(715, 85), Vector2(85, 515), Vector2(715, 515)]
	for i in range(4):
		var c: Vector2 = corners[i]
		SB.add_region(r, "Corner Leaf %dA" % (i + 1), SB.petal(c.x, c.y, 76, 38, (Vector2(400, 300) - c).angle() - 0.55), Color("#58A85C"))
		SB.add_region(r, "Corner Leaf %dB" % (i + 1), SB.petal(c.x, c.y, 76, 38, (Vector2(400, 300) - c).angle() + 0.55), Color("#45914E"))
		SB.add_region(r, "Corner Bloom %d" % (i + 1), SB.circle(c.x, c.y, 26), Color("#F288A4") if i % 2 == 0 else Color("#FFD44D"))
	# Monarch Butterfly (4 outer wing frames + 16 stained-glass wing cells + 4 edge spots + thorax/head/abdomen = 27 parts -> total 47!)
	SB.add_region(r, "Upper Wing Left", SB.butterfly_wing(400, 295, 290, 225, -1.0, true), Color("#2C292A"))
	SB.add_region(r, "Upper Wing Right", SB.butterfly_wing(400, 295, 290, 225, 1.0, true), Color("#2C292A"))
	SB.add_region(r, "Lower Wing Left", SB.butterfly_wing(400, 305, 235, 215, -1.0, false), Color("#2C292A"))
	SB.add_region(r, "Lower Wing Right", SB.butterfly_wing(400, 305, 235, 215, 1.0, false), Color("#2C292A"))
	# Upper wing amber cells (5 per side = 10)
	for side in [-1.0, 1.0]:
		var sname := "L" if side < 0.0 else "R"
		SB.add_region(r, "Upper Cell %s1" % sname, SB.petal(400 + side * 24, 285, 165, 52, -0.82 if side > 0 else -PI + 0.82), Color("#F2842D"))
		SB.add_region(r, "Upper Cell %s2" % sname, SB.petal(400 + side * 24, 292, 185, 52, -0.46 if side > 0 else -PI + 0.46), Color("#F7A336"))
		SB.add_region(r, "Upper Cell %s3" % sname, SB.petal(400 + side * 24, 300, 175, 48, -0.10 if side > 0 else -PI + 0.10), Color("#E86A28"))
		SB.add_region(r, "Upper Cell %s4" % sname, SB.ellipse(400 + side * 210, 175, 42, 26, -0.4 * side), Color("#FFCB47"))
		SB.add_region(r, "Upper Cell %s5" % sname, SB.ellipse(400 + side * 238, 240, 34, 22, -0.1 * side), Color("#F59A36"))
	# Lower wing amber cells (3 per side = 6) + wing border dots (2 per side = 4)
	for side in [-1.0, 1.0]:
		var sname := "L" if side < 0.0 else "R"
		SB.add_region(r, "Lower Cell %s1" % sname, SB.petal(400 + side * 20, 325, 145, 48, 0.34 if side > 0 else PI - 0.34), Color("#F28E30"))
		SB.add_region(r, "Lower Cell %s2" % sname, SB.petal(400 + side * 16, 330, 145, 48, 0.78 if side > 0 else PI - 0.78), Color("#F7AD3C"))
		SB.add_region(r, "Lower Cell %s3" % sname, SB.petal(400 + side * 12, 332, 130, 44, 1.22 if side > 0 else PI - 1.22), Color("#E66F29"))
		SB.add_region(r, "Wing Dot %s1" % sname, SB.circle(400 + side * 255, 195, 14), Color("#FFF8EB"))
		SB.add_region(r, "Wing Dot %s2" % sname, SB.circle(400 + side * 162, 435, 14), Color("#FFF8EB"))
	# Butterfly body (3 parts)
	SB.add_region(r, "Monarch Head", SB.circle(400, 215, 22), Color("#332D2E"))
	SB.add_region(r, "Monarch Thorax", SB.ellipse(400, 275, 24, 44), Color("#40383A"))
	SB.add_region(r, "Monarch Abdomen", SB.ellipse(400, 375, 18, 66), Color("#332D2E"))


# LV 42: Hibiscus & Hummer (48 parts)
static func _lv42_hibiscus_hummer(r: Array) -> void:
	SB.add_region(r, "Garden Backdrop", SB.rect(0, 0, 800, 600), Color("#DDF2E5"))
	SB.add_region(r, "Sunlit Halo", SB.circle(345, 300, 240), Color("#F7F5DA"))
	# 10 Tropical Leaves framing edges (10 -> 12)
	var lpos := [
		[Vector2(45, 180), Vector2(175, 95)], [Vector2(30, 350), Vector2(155, 285)],
		[Vector2(55, 535), Vector2(185, 460)], [Vector2(215, 575), Vector2(290, 465)],
		[Vector2(485, 575), Vector2(440, 465)], [Vector2(695, 545), Vector2(580, 460)],
		[Vector2(765, 395), Vector2(645, 345)], [Vector2(755, 190), Vector2(620, 155)],
		[Vector2(640, 55), Vector2(545, 130)], [Vector2(260, 45), Vector2(315, 135)],
	]
	for i in range(10):
		SB.add_region(r, "Tropical Leaf %d" % (i + 1), SB.leaf(lpos[i][0], lpos[i][1], 56), Color("#3E8F4E") if i % 2 == 0 else Color("#56AB5B"))
	# Giant Hibiscus Flower on left (5 outer petals + 5 inner throat petals + 5 pollen tips + center + stem = 17 parts -> 29)
	SB.add_region(r, "Hibiscus Stem", SB.curved_stalk(Vector2(175, 585), Vector2(265, 365), -18, 22, 16), Color("#387D42"))
	for i in range(5):
		var ang := -PI * 0.5 + TAU * float(i) / 5.0
		SB.add_region(r, "Hibiscus Petal %d" % (i + 1), SB.petal(270, 320, 175, 118, ang), Color("#EE5D78") if i % 2 == 0 else Color("#F57A92"))
		SB.add_region(r, "Petal Throat %d" % (i + 1), SB.petal(270, 320, 92, 46, ang), Color("#C93656"))
	SB.add_region(r, "Hibiscus Center", SB.circle(270, 320, 32), Color("#9E2442"))
	for i in range(5):
		var px := 310.0 + float(i) * 18.0
		var py := 315.0 + sin(float(i) * 1.4) * 14.0
		SB.add_region(r, "Pollen Tip %d" % (i + 1), SB.circle(px, py, 12), Color("#FFD84D"))
	# Jewel Hummingbird hovering right (14 faceted parts -> 43)
	SB.add_region(r, "Hummer Beak", PackedVector2Array([Vector2(475, 250), Vector2(375, 298), Vector2(480, 266)]), Color("#3B3F45"))
	# 4 Back Wing Feathers + 4 Front Wing Feathers
	for i in range(4):
		var ang := -1.85 + float(i) * 0.22
		SB.add_region(r, "Back Wing %d" % (i + 1), SB.petal(565, 270, 155 - float(i) * 14, 34, ang), Color("#2E8F85") if i % 2 == 0 else Color("#46B3A2"))
	for i in range(4):
		var ang := -0.95 + float(i) * 0.20
		SB.add_region(r, "Front Wing %d" % (i + 1), SB.petal(580, 285, 165 - float(i) * 14, 34, ang), Color("#38A378") if i % 2 == 0 else Color("#5BC28E"))
	SB.add_region(r, "Hummer Tail 1", SB.petal(610, 365, 95, 30, 0.78), Color("#2B6A8C"))
	SB.add_region(r, "Hummer Tail 2", SB.petal(615, 375, 88, 28, 1.05), Color("#3F86A8"))
	SB.add_region(r, "Hummer Body", SB.ellipse(560, 320, 56, 36, -0.55), Color("#46B36E"))
	SB.add_region(r, "Hummer Throat", SB.ellipse(515, 290, 28, 22, -0.4), Color("#E84A6F"))
	SB.add_region(r, "Hummer Head", SB.circle(505, 255, 30), Color("#349663"))
	# 5 Nectar Sparkles & Buds (total 48!)
	var sp := [Vector2(385, 210), Vector2(435, 175), Vector2(395, 395), Vector2(465, 430), Vector2(675, 285)]
	for i in range(5):
		SB.add_region(r, "Nectar Dewdrop %d" % (i + 1), SB.diamond(sp[i].x, sp[i].y, 16, 22), Color("#FFE278") if i % 2 == 0 else Color("#9EE4F5"))


# LV 43: Tree of Life (49 parts)
static func _lv43_tree_of_life(r: Array) -> void:
	# Circular stained-glass frame with 12 radiating sky wedges (12)
	for i in range(12):
		var a0 := TAU * float(i) / 12.0
		var a1 := TAU * float(i + 1) / 12.0
		var col := Color("#FFE596") if i % 2 == 0 else Color("#AEE0FA")
		if i >= 1 and i <= 5:
			col = Color("#9FD48E") if i % 2 == 0 else Color("#C9B28B")
		SB.add_region(r, "Sky Ray %d" % (i + 1), SB.ring_wedge(400, 300, 0, 540, a0, a1, 6), col)
	# Earth Mound + 6 Swirling Root Bands (7 -> 19)
	SB.add_region(r, "Earth Mound", SB.hill(495, 425, 400, -10, 810, 410), Color("#6E4E34"))
	var roots := [
		[Vector2(380, 445), Vector2(145, 555), -32.0],
		[Vector2(388, 455), Vector2(245, 575), -20.0],
		[Vector2(395, 460), Vector2(345, 585), -10.0],
		[Vector2(405, 460), Vector2(455, 585), 10.0],
		[Vector2(412, 455), Vector2(555, 575), 20.0],
		[Vector2(420, 445), Vector2(655, 555), 32.0],
	]
	for i in range(6):
		SB.add_region(r, "Ancient Root %d" % (i + 1), SB.curved_stalk(roots[i][0], roots[i][1], roots[i][2], 24, 14), Color("#8E5E3C") if i % 2 == 0 else Color("#7A4E31"))
	# 5 Braided Trunk Panels & Branches (5 -> 24)
	SB.add_region(r, "Trunk Left Braid", SB.curved_stalk(Vector2(372, 455), Vector2(376, 265), -14, 34, 24), Color("#7D5032"))
	SB.add_region(r, "Trunk Right Braid", SB.curved_stalk(Vector2(428, 455), Vector2(424, 265), 14, 34, 24), Color("#6B4229"))
	SB.add_region(r, "Trunk Core", SB.trunk(400, 455, 255, 36, 28), Color("#946340"))
	SB.add_region(r, "Bough Left", SB.curved_stalk(Vector2(382, 295), Vector2(215, 210), -18, 26, 16), Color("#7D5032"))
	SB.add_region(r, "Bough Right", SB.curved_stalk(Vector2(418, 295), Vector2(585, 210), 18, 26, 16), Color("#7D5032"))
	# 16 Leaf Canopy Medallions arranged in a lush mandala crown -> 40
	var crown_cols := [Color("#469E52"), Color("#6BC45E"), Color("#9AD96A"), Color("#347F45")]
	for i in range(10):
		var ang := PI + 0.10 + float(i) * ((PI - 0.20) / 9.0)
		var lx := 400.0 + cos(ang) * 215.0
		var ly := 285.0 + sin(ang) * 185.0
		SB.add_region(r, "Outer Crown Leaf %d" % (i + 1), SB.circle(lx, ly, 46), crown_cols[i % 4])
	for i in range(6):
		var ang := PI + 0.30 + float(i) * ((PI - 0.60) / 5.0)
		var lx := 400.0 + cos(ang) * 125.0
		var ly := 275.0 + sin(ang) * 112.0
		SB.add_region(r, "Inner Crown Leaf %d" % (i + 1), SB.circle(lx, ly, 42), crown_cols[(i + 1) % 4])
	# 9 Golden Fruits & Blossoms nestled in canopy (total 49!)
	var fruits := [
		Vector2(210, 215), Vector2(285, 145), Vector2(400, 105), Vector2(515, 145), Vector2(590, 215),
		Vector2(305, 235), Vector2(400, 195), Vector2(495, 235), Vector2(400, 275),
	]
	for i in range(9):
		SB.add_region(r, "Canopy Fruit %d" % (i + 1), SB.circle(fruits[i].x, fruits[i].y, 20), Color("#F5B83B") if i % 2 == 0 else Color("#F2798F"))


# LV 44: Garden Peacock (50 parts)
static func _lv44_garden_peacock(r: Array) -> void:
	SB.add_region(r, "Garden Sky", SB.rect(0, 0, 800, 600), Color("#D2ECFA"))
	SB.add_region(r, "Garden Arch Frame", SB.arch_dome(400, 565, 660, 535), Color("#F6EEDD"))
	SB.add_region(r, "Garden Lawn", SB.rect(0, 485, 800, 120), Color("#63AA5B"))
	# 11 Fanning Tail Plumes (each: feather blade + outer eye + inner jewel = 3 -> 33 parts -> 36!)
	for i in range(11):
		var ang := PI + 0.22 + float(i) * ((PI - 0.44) / 10.0)
		var len_p := 268.0 if (i % 2 == 0) else 225.0
		var col_f := Color("#328C6E") if i % 2 == 0 else Color("#46A87E")
		SB.add_region(r, "Plume %d" % (i + 1), SB.petal(400, 420, len_p, 56, ang), col_f)
		var ex := 400.0 + cos(ang) * (len_p - 44.0)
		var ey := 420.0 + sin(ang) * (len_p - 44.0)
		SB.add_region(r, "Plume Eye %d" % (i + 1), SB.circle(ex, ey, 22), Color("#F2C44B"))
		SB.add_region(r, "Plume Jewel %d" % (i + 1), SB.circle(ex, ey, 12), Color("#25569C"))
	# Peacock Body, Wings, Neck, Head, Crest & Beak (8 parts -> 44)
	SB.add_region(r, "Peacock Body", SB.ellipse(400, 425, 68, 86), Color("#1E598C"))
	SB.add_region(r, "Left Wing", SB.ellipse(342, 430, 34, 62, 0.25), Color("#2D7BA6"))
	SB.add_region(r, "Right Wing", SB.ellipse(458, 430, 34, 62, -0.25), Color("#2D7BA6"))
	SB.add_region(r, "Peacock Chest", SB.ellipse(400, 435, 38, 56), Color("#2AA198"))
	SB.add_region(r, "Peacock Neck", SB.trunk(400, 375, 275, 34, 24), Color("#1C6BA0"))
	SB.add_region(r, "Peacock Head", SB.circle(400, 265, 28), Color("#185485"))
	SB.add_region(r, "Peacock Beak", PackedVector2Array([Vector2(422, 260), Vector2(455, 270), Vector2(422, 278)]), Color("#F2B83B"))
	SB.add_region(r, "Peacock Crown", SB.star(400, 224, 22, 10, 5), Color("#4EC4B0"))
	# 6 Garden Border Blossoms along lawn (total 50!)
	var gfl := [Vector2(85, 535), Vector2(185, 545), Vector2(285, 550), Vector2(515, 550), Vector2(615, 545), Vector2(715, 535)]
	for i in range(6):
		SB.add_region(r, "Garden Rose %d" % (i + 1), SB.circle(gfl[i].x, gfl[i].y, 26), Color("#F27A94") if i % 2 == 0 else Color("#FFD454"))


# LV 45: Autumn Fox (51 parts)
static func _lv45_autumn_fox(r: Array) -> void:
	# 8 Faceted Woodland Mosaic Backdrop Panels (8)
	for i in range(8):
		var x0 := float(i % 4) * 200.0
		var y0 := 0.0 if i < 4 else 300.0
		var col := Color("#D8E8CF") if (i + int(i / 4)) % 2 == 0 else Color("#EEDFB8")
		SB.add_region(r, "Woodland Tile %d" % (i + 1), SB.rect(x0, y0, 200, 300), col)
	# Mossy Clearing Pillow (1 -> 9)
	SB.add_region(r, "Fern Clearing", SB.ellipse(400, 345, 275, 195), Color("#6BA85C"))
	# 12 Lush Fern Fronds radiating around the sleeping fox (12 -> 21)
	for i in range(12):
		var ang := TAU * float(i) / 12.0
		var fx := 400.0 + cos(ang) * 205.0
		var fy := 330.0 + sin(ang) * 145.0
		SB.add_region(r, "Fern Frond %d" % (i + 1), SB.petal(fx, fy, 118, 42, ang), Color("#3C8749") if i % 2 == 0 else Color("#529E56"))
	# 12 Autumn Berries & Fallen Leaves (12 -> 33)
	for i in range(8):
		var ang := TAU * float(i) / 8.0 + 0.25
		SB.add_region(r, "Woodland Berry %d" % (i + 1), SB.circle(400 + cos(ang) * 295, 315 + sin(ang) * 215, 18), Color("#D6483E") if i % 2 == 0 else Color("#E89E38"))
	var mpos := [Vector2(105, 105), Vector2(695, 105), Vector2(105, 505), Vector2(695, 505)]
	for i in range(4):
		SB.add_region(r, "Corner Maple %d" % (i + 1), SB.maple_leaf(mpos[i].x, mpos[i].y, 0.56, float(i) * 0.6), Color("#D96236"))
	# Curled Red Fox with Faceted Fur Planes (18 parts -> total 51!)
	SB.add_region(r, "Fox Back Fur", SB.ellipse(415, 335, 155, 108), Color("#DF6A2E"))
	SB.add_region(r, "Fox Shoulder Facet", SB.ellipse(355, 300, 82, 58, -0.3), Color("#EC8238"))
	SB.add_region(r, "Fox Hip Facet", SB.ellipse(485, 315, 76, 54, 0.3), Color("#CC5827"))
	SB.add_region(r, "Fox Bushy Tail", SB.ellipse(465, 405, 118, 52, -0.18), Color("#DF6A2E"))
	SB.add_region(r, "Tail Mid Band", SB.ellipse(405, 425, 58, 42, -0.1), Color("#EC843A"))
	SB.add_region(r, "Tail White Tip", SB.petal(385, 428, 92, 56, PI - 0.15), Color("#FAF6EE"))
	SB.add_region(r, "Fox Paw 1", SB.ellipse(320, 415, 30, 18), Color("#3D322E"))
	SB.add_region(r, "Fox Paw 2", SB.ellipse(385, 445, 28, 16), Color("#3D322E"))
	# Detailed Geometric Fox Head (10 parts)
	SB.add_region(r, "Left Ear Outer", PackedVector2Array([Vector2(275, 260), Vector2(240, 165), Vector2(325, 220)]), Color("#C95426"))
	SB.add_region(r, "Right Ear Outer", PackedVector2Array([Vector2(385, 220), Vector2(435, 165), Vector2(425, 265)]), Color("#C95426"))
	SB.add_region(r, "Left Ear Inner", PackedVector2Array([Vector2(280, 248), Vector2(258, 192), Vector2(312, 224)]), Color("#F7E6D0"))
	SB.add_region(r, "Right Ear Inner", PackedVector2Array([Vector2(392, 224), Vector2(422, 192), Vector2(414, 250)]), Color("#F7E6D0"))
	SB.add_region(r, "Fox Crown", SB.ellipse(348, 270, 74, 58), Color("#E87430"))
	SB.add_region(r, "Fox Cheek Left", SB.ellipse(295, 312, 46, 32, 0.3), Color("#FAF5EB"))
	SB.add_region(r, "Fox Cheek Right", SB.ellipse(395, 312, 46, 32, -0.3), Color("#FAF5EB"))
	SB.add_region(r, "Fox Snout Bridge", SB.trapezoid(346, 285, 352, 34, 24), Color("#F0863B"))
	SB.add_region(r, "Fox Nose", SB.diamond(346, 355, 20, 16), Color("#2E2726"))
	SB.add_region(r, "Fox Forehead Crest", SB.diamond(348, 252, 22, 26), Color("#F5A24C"))


# LV 46: Sea Turtle Reef (52 parts)
static func _lv46_sea_turtle_reef(r: Array) -> void:
	# Shimmering 6-band Ocean Backdrop (6)
	var oc := [Color("#1B5A85"), Color("#26709E"), Color("#3589B5"), Color("#4BA1C9"), Color("#3484AD"), Color("#22648C")]
	for i in range(6):
		SB.add_region(r, "Ocean Swell %d" % (i + 1), SB.wave_band(float(i) * 102.0 - 5.0, float(i + 1) * 102.0 + 6.0, 14, 2.0, float(i) * 0.6, 14, 2.0, float(i) * 0.6 + 0.6), oc[i])
	# 10 Floating Bubbles & Reef Starfish/Corals around edges (10 -> 16)
	var bpos := [Vector2(95, 95), Vector2(155, 160), Vector2(695, 95), Vector2(645, 165), Vector2(115, 505), Vector2(685, 505)]
	for i in range(6):
		SB.add_region(r, "Sea Bubble %d" % (i + 1), SB.circle(bpos[i].x, bpos[i].y, 20 + (i % 2) * 8), Color("#B8EFFC"))
	SB.add_region(r, "Coral Corner NW", SB.canopy(75, 295, 56, 48, 7, 0.16), Color("#F0746B"))
	SB.add_region(r, "Coral Corner SE", SB.canopy(725, 305, 56, 48, 7, 0.16), Color("#E89254"))
	SB.add_region(r, "Reef Star 1", SB.star(215, 535, 26, 11, 5), Color("#F5B841"))
	SB.add_region(r, "Reef Star 2", SB.star(595, 535, 26, 11, 5), Color("#EE6E7C"))
	# Grand Sea Turtle Mosaic (Head + 4 Flippers + 8 Flipper Scales + Shell Rim + 22 Hexagonal/Radial Scutes = 36 parts -> total 52!)
	# 4 Flippers + 2 mosaic scales on each flipper = 12 parts -> 28
	SB.add_region(r, "Front Flipper L", SB.petal(345, 255, 215, 76, -2.55), Color("#3FA37A"))
	SB.add_region(r, "Front Flipper R", SB.petal(455, 255, 215, 76, -0.59), Color("#3FA37A"))
	SB.add_region(r, "Back Flipper L", SB.petal(355, 425, 138, 56, 2.25), Color("#338A68"))
	SB.add_region(r, "Back Flipper R", SB.petal(445, 425, 138, 56, 0.89), Color("#338A68"))
	var fscales := [
		[Vector2(245, 200), 22.0], [Vector2(185, 165), 18.0],
		[Vector2(555, 200), 22.0], [Vector2(615, 165), 18.0],
		[Vector2(305, 485), 18.0], [Vector2(275, 518), 14.0],
		[Vector2(495, 485), 18.0], [Vector2(525, 518), 14.0],
	]
	for i in range(8):
		SB.add_region(r, "Flipper Scale %d" % (i + 1), SB.circle(fscales[i][0].x, fscales[i][0].y, fscales[i][1]), Color("#6FD19E") if i % 2 == 0 else Color("#2C785B"))
	# Head + Neck + Head Crest (3 -> 31)
	SB.add_region(r, "Turtle Neck", SB.trunk(400, 215, 145, 52, 46), Color("#46AD82"))
	SB.add_region(r, "Turtle Head", SB.ellipse(400, 120, 44, 52), Color("#58BD8E"))
	SB.add_region(r, "Head Pattern", SB.diamond(400, 118, 22, 28), Color("#2C785B"))
	# Shell Rim + 12 Outer Marginal Scutes + 8 Mid Scutes + 3 Center Spine Scutes -> let's count: 1+12+5+3 = 21 parts -> 31 + 21 = 52!!
	SB.add_region(r, "Shell Carapace Base", SB.ellipse(400, 330, 146, 166), Color("#26634D"))
	for i in range(12):
		var a0 := TAU * float(i) / 12.0
		var a1 := TAU * float(i + 1) / 12.0
		var mid_a := (a0 + a1) * 0.5
		var sx := 400.0 + cos(mid_a) * 116.0
		var sy := 330.0 + sin(mid_a) * 134.0
		SB.add_region(r, "Shell Rim Scute %d" % (i + 1), SB.regular_poly(sx, sy, 26, 6, mid_a), Color("#5BC28E") if i % 2 == 0 else Color("#3E9C74"))
	# 5 Inner Lateral Scutes + 3 Spine Hexagons = 8
	var lat := [Vector2(335, 275), Vector2(465, 275), Vector2(330, 355), Vector2(470, 355), Vector2(400, 425)]
	for i in range(5):
		SB.add_region(r, "Lateral Scute %d" % (i + 1), SB.regular_poly(lat[i].x, lat[i].y, 34, 6), Color("#7DD9A4") if i % 2 == 0 else Color("#4BB386"))
	var spn := [Vector2(400, 250), Vector2(400, 315), Vector2(400, 378)]
	for i in range(3):
		SB.add_region(r, "Spine Scute %d" % (i + 1), SB.regular_poly(spn[i].x, spn[i].y, 32, 6), Color("#F2C94C") if i == 1 else Color("#9EE09E"))


# LV 47: Dragonfly Marsh (53 parts)
static func _lv47_dragonfly_marsh(r: Array) -> void:
	# 4 Sunset Marsh Sky Bands + Marsh Water (5)
	SB.add_region(r, "Marsh Sky Top", SB.rect(0, 0, 800, 125), Color("#697BB8"))
	SB.add_region(r, "Marsh Sky Mid", SB.rect(0, 120, 800, 125), Color("#D4889E"))
	SB.add_region(r, "Marsh Sky Glow", SB.rect(0, 240, 800, 125), Color("#FAD08C"))
	SB.add_region(r, "Marsh Sun", SB.circle(400, 295, 72), Color("#FFF2A6"))
	SB.add_region(r, "Marsh Pond", SB.rect(0, 360, 800, 245), Color("#387A9E"))
	# 6 Marsh Reeds & Cattails (3 left, 3 right = 12 parts -> 17)
	var reeds := [65.0, 130.0, 195.0, 605.0, 670.0, 735.0]
	for i in range(6):
		var rx: float = reeds[i]
		var top_y := 185.0 + float(i % 3) * 42.0
		SB.add_region(r, "Reed Stalk %d" % (i + 1), SB.trunk(rx, 585, top_y, 16, 12), Color("#3E854B"))
		SB.add_region(r, "Cattail Head %d" % (i + 1), SB.rounded_rect(rx - 14, top_y - 36, 28, 72, 12), Color("#7D4E31"))
	# 4 Water Lily Pads & 2 Marsh Blossoms (6 parts -> 23)
	SB.add_region(r, "Marsh Pad 1", SB.lily_pad(245, 510, 78, 46, 0.4), Color("#469952"))
	SB.add_region(r, "Marsh Pad 2", SB.lily_pad(555, 510, 78, 46, 2.7), Color("#3A8748"))
	SB.add_region(r, "Marsh Pad 3", SB.lily_pad(395, 545, 86, 44, -1.5), Color("#56AB5B"))
	SB.add_region(r, "Marsh Ripple", SB.ellipse(400, 445, 195, 32), Color("#63B4D4"))
	SB.add_region(r, "Water Blossom 1", SB.circle(245, 500, 24), Color("#F79CB8"))
	SB.add_region(r, "Water Blossom 2", SB.circle(555, 500, 24), Color("#FFE066"))
	# Giant Stained-Glass Dragonfly (4 wings x 5 stained-glass cells each = 24 parts + 6 body segments = 30 -> total 53!)
	# 4 Wing frames
	SB.add_region(r, "Upper Wing L", SB.petal(385, 240, 270, 78, -2.85), Color("#9CE4F5"))
	SB.add_region(r, "Upper Wing R", SB.petal(415, 240, 270, 78, -0.29), Color("#9CE4F5"))
	SB.add_region(r, "Lower Wing L", SB.petal(385, 265, 240, 74, 2.82), Color("#B8F0E8"))
	SB.add_region(r, "Lower Wing R", SB.petal(415, 265, 240, 74, 0.32), Color("#B8F0E8"))
	# 5 Iridescent cells inside each of the 4 wings = 20 parts!
	var wcols := [Color("#63C9E3"), Color("#7EE0C8"), Color("#A6A3EB"), Color("#F2A8D0"), Color("#FFE596")]
	for i in range(5):
		var d := 55.0 + float(i) * 42.0
		var cr := 22.0 - float(i) * 1.6
		SB.add_region(r, "UL Wing Cell %d" % (i + 1), SB.circle(385 + cos(-2.85) * d, 240 + sin(-2.85) * d, cr), wcols[i])
		SB.add_region(r, "UR Wing Cell %d" % (i + 1), SB.circle(415 + cos(-0.29) * d, 240 + sin(-0.29) * d, cr), wcols[i])
		var dl := 50.0 + float(i) * 37.0
		SB.add_region(r, "LL Wing Cell %d" % (i + 1), SB.circle(385 + cos(2.82) * dl, 265 + sin(2.82) * dl, cr - 1.0), wcols[(i + 2) % 5])
		SB.add_region(r, "LR Wing Cell %d" % (i + 1), SB.circle(415 + cos(0.32) * dl, 265 + sin(0.32) * dl, cr - 1.0), wcols[(i + 2) % 5])
	# Dragonfly head + thorax + 4 segmented abdomen pieces (6 parts)
	SB.add_region(r, "Dragonfly Head", SB.circle(400, 178, 26), Color("#26758C"))
	SB.add_region(r, "Dragonfly Thorax", SB.ellipse(400, 245, 28, 44), Color("#2E8F9E"))
	for i in range(4):
		var ay := 315.0 + float(i) * 44.0
		SB.add_region(r, "Abdomen Seg %d" % (i + 1), SB.ellipse(400, ay, 18 - float(i) * 2.0, 22), Color("#3FA8B5") if i % 2 == 0 else Color("#28788C"))


# LV 48: Wildflower Bouquet (54 parts)
static func _lv48_wildflower_bouquet(r: Array) -> void:
	SB.add_region(r, "Botanical Wall", SB.rect(0, 0, 800, 465), Color("#F6EFE2"))
	SB.add_region(r, "Studio Table", SB.rect(0, 460, 800, 145), Color("#DFC5A0"))
	SB.add_region(r, "Wall Arch Accent", SB.arch_dome(400, 465, 580, 430), Color("#E3EFE4"))
	# 10 Eucalyptus / Fern Foliage Leaves fanning out (10 -> 13)
	for i in range(10):
		var ang := PI + 0.15 + float(i) * ((PI - 0.30) / 9.0)
		var l_len := 245.0 if i % 2 == 0 else 210.0
		SB.add_region(r, "Foliage Leaf %d" % (i + 1), SB.petal(400, 355, l_len, 46, ang), Color("#469457") if i % 2 == 0 else Color("#66B06E"))
	# 3 Hero Roses/Daisies (center + 6 petals each = 21 parts -> 34)
	var blooms := [
		[400.0, 200.0, 86.0, Color("#EE637C"), Color("#FFD84F")],
		[265.0, 255.0, 74.0, Color("#F5A636"), Color("#FFF3A6")],
		[535.0, 255.0, 74.0, Color("#A374C9"), Color("#FFE596")],
	]
	for b in range(3):
		var bx: float = blooms[b][0]
		var by: float = blooms[b][1]
		var bl: float = blooms[b][2]
		for p in range(6):
			var ang := TAU * float(p) / 6.0
			SB.add_region(r, "Bloom %d Petal %d" % [b + 1, p + 1], SB.petal(bx, by, bl, bl * 0.56, ang), blooms[b][3])
		SB.add_region(r, "Bloom %d Heart" % (b + 1), SB.circle(bx, by, bl * 0.34), blooms[b][4])
	# 10 Lavender & Wildflower Buds tucked between blooms -> 44
	var buds := [
		Vector2(335, 155), Vector2(465, 155), Vector2(215, 185), Vector2(585, 185),
		Vector2(330, 305), Vector2(470, 305), Vector2(185, 295), Vector2(615, 295),
		Vector2(400, 295), Vector2(400, 105),
	]
	for i in range(10):
		SB.add_region(r, "Wildflower Bud %d" % (i + 1), SB.circle(buds[i].x, buds[i].y, 20), Color("#F288A4") if i % 3 == 0 else (Color("#FFE05A") if i % 3 == 1 else Color("#9482D6")))
	# Ceramic Vase with Decorative Bands & Ribbon Bow (10 parts -> total 54!)
	SB.add_region(r, "Vase Neck", SB.trapezoid(400, 345, 405, 128, 102), Color("#589CC2"))
	SB.add_region(r, "Vase Body", SB.ellipse(400, 475, 118, 92), Color("#4687B0"))
	SB.add_region(r, "Vase Stripe Top", SB.rect(315, 430, 170, 24), Color("#FAF5EC"))
	SB.add_region(r, "Vase Stripe Mid", SB.rect(295, 468, 210, 26), Color("#F5C24C"))
	SB.add_region(r, "Vase Stripe Bot", SB.rect(318, 508, 164, 24), Color("#FAF5EC"))
	SB.add_region(r, "Ribbon Bow Left", SB.petal(390, 385, 76, 42, PI - 0.2), Color("#E35A6B"))
	SB.add_region(r, "Ribbon Bow Right", SB.petal(410, 385, 76, 42, 0.2), Color("#E35A6B"))
	SB.add_region(r, "Ribbon Knot", SB.circle(400, 385, 20), Color("#C94254"))
	SB.add_region(r, "Table Blossom L", SB.circle(185, 535, 24), Color("#F58CA8"))
	SB.add_region(r, "Table Blossom R", SB.circle(615, 535, 24), Color("#FFD454"))


# LV 49: Blossom Songbirds (55 parts)
static func _lv49_blossom_songbirds(r: Array) -> void:
	SB.add_region(r, "Spring Sky Top", SB.rect(0, 0, 800, 240), Color("#A8DCF8"))
	SB.add_region(r, "Spring Sky Low", SB.rect(0, 235, 800, 370), Color("#DCF2FC"))
	SB.add_region(r, "Spring Sun", SB.circle(400, 125, 62), Color("#FFE985"))
	SB.add_region(r, "Soft Cloud L", SB.cloud(145, 95, 0.9, 0.7), Color("#FFFFFF"))
	SB.add_region(r, "Soft Cloud R", SB.cloud(655, 95, 0.9, 0.7), Color("#FFFFFF"))
	# Sweeping Cherry Blossom Bough (3 branch segments -> 8)
	SB.add_region(r, "Main Cherry Branch", SB.curved_stalk(Vector2(-10, 445), Vector2(810, 355), -32, 38, 22), Color("#6E4730"))
	SB.add_region(r, "Upper Twig Left", SB.curved_stalk(Vector2(175, 405), Vector2(85, 195), -20, 20, 12), Color("#7D5238"))
	SB.add_region(r, "Upper Twig Right", SB.curved_stalk(Vector2(625, 375), Vector2(725, 185), 20, 20, 12), Color("#7D5238"))
	# 6 Cherry Leaves -> 14
	var cleaf := [
		[Vector2(130, 330), Vector2(55, 290)], [Vector2(155, 425), Vector2(215, 495)],
		[Vector2(400, 395), Vector2(455, 475)], [Vector2(665, 315), Vector2(745, 275)],
		[Vector2(635, 385), Vector2(585, 465)], [Vector2(305, 415), Vector2(265, 495)],
	]
	for i in range(6):
		SB.add_region(r, "Cherry Leaf %d" % (i + 1), SB.leaf(cleaf[i][0], cleaf[i][1], 44), Color("#58A65C") if i % 2 == 0 else Color("#72BD6E"))
	# 5 Cherry Blossoms (each: 4 petals + center = 5 parts -> 25 parts -> 39)
	var bpos := [Vector2(105, 205), Vector2(185, 485), Vector2(405, 495), Vector2(615, 485), Vector2(705, 205)]
	for b in range(5):
		for p in range(4):
			var ang := float(p) * PI * 0.5 + 0.4
			SB.add_region(r, "Blossom %d Petal %d" % [b + 1, p + 1], SB.petal(bpos[b].x, bpos[b].y, 56, 36, ang), Color("#FFB7CE") if p % 2 == 0 else Color("#FFD6E4"))
		SB.add_region(r, "Blossom %d Heart" % (b + 1), SB.circle(bpos[b].x, bpos[b].y, 16), Color("#FFD84F"))
	# Two Perched Songbirds facing each other (8 parts each = 16 -> total 55!)
	var birds := [
		[285.0, 335.0, 1.0, Color("#4A95D1"), Color("#E8744A"), Color("#2E6BA8")], # Bluebird
		[515.0, 325.0, -1.0, Color("#E3524F"), Color("#F5C45E"), Color("#B83A3A")], # Cardinal/Robin
	]
	for k in range(2):
		var bx: float = birds[k][0]
		var by: float = birds[k][1]
		var d: float = birds[k][2]
		var bname := "Bluebird" if k == 0 else "Songbird"
		SB.add_region(r, "%s Tail" % bname, SB.petal(bx - 52 * d, by + 22, 92, 34, (2.55 if d > 0 else 0.59)), birds[k][5])
		SB.add_region(r, "%s Body" % bname, SB.ellipse(bx, by, 68, 48, -0.18 * d), birds[k][3])
		SB.add_region(r, "%s Breast" % bname, SB.ellipse(bx + 26 * d, by + 12, 42, 34), birds[k][4])
		SB.add_region(r, "%s Wing Upper" % bname, SB.ellipse(bx - 14 * d, by - 4, 48, 24, 0.25 * d), birds[k][5])
		SB.add_region(r, "%s Wing Accent" % bname, SB.ellipse(bx - 16 * d, by + 12, 36, 16, 0.25 * d), Color("#EBF5FC"))
		SB.add_region(r, "%s Head" % bname, SB.circle(bx + 46 * d, by - 42, 34), birds[k][3])
		SB.add_region(r, "%s Cheek" % bname, SB.circle(bx + 48 * d, by - 36, 16), Color("#FAF6EE"))
		SB.add_region(r, "%s Beak" % bname, PackedVector2Array([Vector2(bx + 74 * d, by - 48), Vector2(bx + 106 * d, by - 38), Vector2(bx + 74 * d, by - 28)]), Color("#F2B83B"))


# LV 50: Terrarium Dome (56 parts)
static func _lv50_terrarium_dome(r: Array) -> void:
	SB.add_region(r, "Botanical Room Wall", SB.rect(0, 0, 800, 485), Color("#EFE6D5"))
	SB.add_region(r, "Oak Shelf", SB.rect(0, 480, 800, 125), Color("#B8895C"))
	# Brass Terrarium Pedestal & Ring (3 -> 5)
	SB.add_region(r, "Brass Base", SB.trapezoid(400, 495, 555, 425, 475), Color("#C99A44"))
	SB.add_region(r, "Brass Rim", SB.rect(185, 478, 430, 22), Color("#E3B85A"))
	SB.add_region(r, "Dome Finial", SB.circle(400, 42, 22), Color("#D6A74A"))
	# Faceted Glass Dome Backdrop (5 vertical glass panes -> 10)
	SB.add_region(r, "Glass Dome Base", SB.arch_dome(400, 480, 420, 428), Color("#DDF3FA"))
	for i in range(4):
		var gx := 228.0 + float(i) * 92.0
		SB.add_region(r, "Glass Pane %d" % (i + 1), SB.trapezoid(gx + 34, 108 + absf(float(i) - 1.5) * 24, 345, 58, 76), Color("#EFFAFF") if i % 2 == 0 else Color("#CBEBF5"))
	# 3 Layered Soil & Pebble Strata inside base (3 -> 13)
	SB.add_region(r, "Dark Loam Layer", SB.rect(194, 365, 412, 42), Color("#5E3E29"))
	SB.add_region(r, "Sandstone Layer", SB.rect(194, 405, 412, 36), Color("#C99C6B"))
	SB.add_region(r, "Drainage Layer", SB.rect(194, 439, 412, 42), Color("#7E8C94"))
	# 6 Drainage Pebbles (6 -> 19)
	for i in range(6):
		SB.add_region(r, "Terrarium Pebble %d" % (i + 1), SB.rock(228 + float(i) * 68, 460, 26, 15, float(i + 1)), Color("#A5B3BA") if i % 2 == 0 else Color("#5C6B73"))
	# Lush Interior Miniature Plants!
	# Center Rosette Succulent (8 outer + 6 inner + heart = 15 parts -> 34)
	for i in range(8):
		var ang := TAU * float(i) / 8.0
		SB.add_region(r, "Succulent Outer %d" % (i + 1), SB.petal(400, 315, 86, 40, ang), Color("#4FA87D") if i % 2 == 0 else Color("#6AC292"))
	for i in range(6):
		var ang := TAU * float(i) / 6.0 + 0.3
		SB.add_region(r, "Succulent Inner %d" % (i + 1), SB.petal(400, 315, 54, 28, ang), Color("#8AD9A8"))
	SB.add_region(r, "Succulent Core", SB.circle(400, 315, 18), Color("#F2889B"))
	# Left Mini Cactus + Flower (4 parts -> 38)
	SB.add_region(r, "Cactus Trunk", SB.rounded_rect(252, 235, 46, 138, 20), Color("#469952"))
	SB.add_region(r, "Cactus Arm L", SB.curved_stalk(Vector2(256, 305), Vector2(218, 255), -14, 20, 16), Color("#56AD5E"))
	SB.add_region(r, "Cactus Arm R", SB.curved_stalk(Vector2(294, 290), Vector2(326, 245), 14, 20, 16), Color("#388547"))
	SB.add_region(r, "Cactus Blossom", SB.circle(275, 224, 18), Color("#F56E84"))
	# Right Mini Fern & Crystal Mushrooms (10 parts -> 48)
	for i in range(4):
		var ang := -2.3 + float(i) * 0.48
		SB.add_region(r, "Mini Fern %d" % (i + 1), SB.petal(525, 365, 125, 34, ang), Color("#3A8C4B") if i % 2 == 0 else Color("#58B05E"))
	SB.add_region(r, "Mini Shroom Stalk 1", SB.trunk(485, 372, 325, 18, 14), Color("#F5EBD6"))
	SB.add_region(r, "Mini Shroom Cap 1", SB.mushroom_cap(485, 328, 34, 28), Color("#DF5448"))
	SB.add_region(r, "Mini Shroom Stalk 2", SB.trunk(555, 372, 336, 16, 12), Color("#F5EBD6"))
	SB.add_region(r, "Mini Shroom Cap 2", SB.mushroom_cap(555, 338, 28, 24), Color("#E69A3C"))
	SB.add_region(r, "Moss Mound L", SB.hill(380, 345, 255, 194, 345, 65, 382), Color("#6CC25E"))
	SB.add_region(r, "Moss Mound R", SB.hill(380, 345, 545, 455, 606, 65, 382), Color("#6CC25E"))
	# 8 Shelf & Hanging Botanical Accents outside dome (total 56!)
	SB.add_region(r, "Hanging Leaf L1", SB.leaf(Vector2(35, 65), Vector2(125, 135), 42), Color("#4A9654"))
	SB.add_region(r, "Hanging Leaf L2", SB.leaf(Vector2(25, 175), Vector2(115, 240), 42), Color("#62B066"))
	SB.add_region(r, "Hanging Leaf R1", SB.leaf(Vector2(765, 65), Vector2(675, 135), 42), Color("#4A9654"))
	SB.add_region(r, "Hanging Leaf R2", SB.leaf(Vector2(775, 175), Vector2(685, 240), 42), Color("#62B066"))
	SB.add_region(r, "Shelf Pot L", SB.trapezoid(95, 445, 515, 64, 48), Color("#C96846"))
	SB.add_region(r, "Shelf Plant L", SB.grass_tuft(95, 448, 66, 68), Color("#469952"))
	SB.add_region(r, "Shelf Pot R", SB.trapezoid(705, 445, 515, 64, 48), Color("#C96846"))
	SB.add_region(r, "Shelf Plant R", SB.grass_tuft(705, 448, 66, 68), Color("#469952"))


# ===================== CHAPTER 6: GRAND VISTAS & MANDALAS (51-60) =====================

# LV 51: Sun & Moon Wheel (57 parts)
static func _lv51_sun_moon_wheel(r: Array) -> void:
	# Split Day (Left) & Night (Right) sky panels (4)
	SB.add_region(r, "Day Sky Top", SB.rect(0, 0, 400, 310), Color("#7FC5F0"))
	SB.add_region(r, "Night Sky Top", SB.rect(400, 0, 400, 310), Color("#1E2E5C"))
	SB.add_region(r, "Day Horizon", SB.rect(0, 305, 400, 125), Color("#FCE2A6"))
	SB.add_region(r, "Night Horizon", SB.rect(400, 305, 400, 125), Color("#364A82"))
	# 16 Radiating Celestial Wheel Wedges (8 Sunbeams left + 8 Starry Night rays right -> 20)
	for i in range(8):
		var a0 := PI * 0.5 + float(i) * (PI / 8.0)
		var a1 := a0 + (PI / 8.0)
		SB.add_region(r, "Sun Ray %d" % (i + 1), SB.ring_wedge(400, 265, 92, 235, a0, a1, 5), Color("#FFD84F") if i % 2 == 0 else Color("#F59A3D"))
	for i in range(8):
		var a0 := -PI * 0.5 + float(i) * (PI / 8.0)
		var a1 := a0 + (PI / 8.0)
		SB.add_region(r, "Moon Ray %d" % (i + 1), SB.ring_wedge(400, 265, 92, 235, a0, a1, 5), Color("#4A5D9E") if i % 2 == 0 else Color("#6C7BC2"))
	# Split Central Sun & Moon Medallion (4 -> 24)
	SB.add_region(r, "Sun Half Outer", SB.ring_wedge(400, 265, 0, 96, PI * 0.5, PI * 1.5, 16), Color("#FFCB3C"))
	SB.add_region(r, "Moon Half Outer", SB.ring_wedge(400, 265, 0, 96, -PI * 0.5, PI * 0.5, 16), Color("#FFF3BA"))
	SB.add_region(r, "Sun Core", SB.ring_wedge(400, 265, 0, 56, PI * 0.5, PI * 1.5, 14), Color("#FFF29C"))
	SB.add_region(r, "Moon Crater", SB.circle(445, 255, 22), Color("#E3D496"))
	# 4 Day Clouds & 6 Night Stars (10 -> 34)
	SB.add_region(r, "Day Cloud 1", SB.cloud(105, 88, 0.78, 0.62), Color("#FFFFFF"))
	SB.add_region(r, "Day Cloud 2", SB.cloud(245, 145, 0.62, 0.5), Color("#FFF9EB"))
	SB.add_region(r, "Day Cloud 3", SB.cloud(95, 255, 0.72, 0.55), Color("#FFFFFF"))
	SB.add_region(r, "Day Cloud 4", SB.cloud(135, 345, 0.65, 0.5), Color("#FFEBC2"))
	var nst := [Vector2(685, 78), Vector2(565, 95), Vector2(735, 165), Vector2(675, 245), Vector2(745, 325), Vector2(585, 355)]
	for i in range(6):
		SB.add_region(r, "Night Star %d" % (i + 1), SB.star(nst[i].x, nst[i].y, 20, 9, 5), Color("#FFF3A6"))
	# 6 Mountains across horizon + 6 Caps (12 -> 46)
	for i in range(6):
		var mx := 65.0 + float(i) * 134.0
		var mcol := Color("#5A9963") if i < 3 else Color("#364D78")
		var ccol := Color("#EBF5E8") if i < 3 else Color("#C8DCF0")
		SB.add_region(r, "Horizon Peak %d" % (i + 1), SB.mountain(mx - 85, mx + 85, mx, 355 + (i % 2) * 28, 480), mcol)
		SB.add_region(r, "Horizon Cap %d" % (i + 1), SB.mountain_snowcap(mx - 85, mx + 85, mx, 355 + (i % 2) * 28, 480, 0.36), ccol)
	# 6 Ocean Wave Panels (3 Day left + 3 Night right) + 5 Floating Medallions (total 57!)
	for i in range(3):
		var yt := 470.0 + float(i) * 44.0
		SB.add_region(r, "Day Wave %d" % (i + 1), SB.wave_band(yt, yt + 48, 8, 2.0, float(i), 8, 2.0, float(i) + 0.5, -10, 405), Color("#4BA6D6") if i % 2 == 0 else Color("#78C7E8"))
		SB.add_region(r, "Night Wave %d" % (i + 1), SB.wave_band(yt, yt + 48, 8, 2.0, float(i), 8, 2.0, float(i) + 0.5, 395, 810), Color("#254A7C") if i % 2 == 0 else Color("#38659E"))
	for i in range(5):
		var ox := 115.0 + float(i) * 142.0
		SB.add_region(r, "Ocean Jewel %d" % (i + 1), SB.diamond(ox, 545, 28, 16), Color("#FFE285") if i < 2 else (Color("#FFFFFF") if i == 2 else Color("#9EE4F5")))


# LV 52: Rainforest Canopy (58 parts)
static func _lv52_rainforest_canopy(r: Array) -> void:
	SB.add_region(r, "Jungle Mist Sky", SB.rect(0, 0, 800, 320), Color("#B8E8D8"))
	SB.add_region(r, "Distant Waterfall", SB.trapezoid(400, 125, 425, 92, 136), Color("#7AD0E8"))
	SB.add_region(r, "Canopy Ridge L", SB.hill(385, 225, 165, -10, 440, 230), Color("#3A854E"))
	SB.add_region(r, "Canopy Ridge R", SB.hill(385, 225, 635, 360, 810, 230), Color("#2E7344"))
	SB.add_region(r, "Jungle River", SB.rect(0, 415, 800, 190), Color("#2C809E"))
	SB.add_region(r, "River Shimmer", SB.ellipse(400, 505, 225, 44), Color("#58B2CC"))
	# 12 Giant Tropical Leaves framing scene (12 -> 18)
	var jleaves := [
		[Vector2(20, 75), Vector2(185, 155)], [Vector2(15, 235), Vector2(185, 245)],
		[Vector2(20, 415), Vector2(195, 375)], [Vector2(45, 575), Vector2(215, 475)],
		[Vector2(780, 75), Vector2(615, 155)], [Vector2(785, 235), Vector2(615, 245)],
		[Vector2(780, 415), Vector2(605, 375)], [Vector2(755, 575), Vector2(585, 475)],
		[Vector2(235, 15), Vector2(285, 145)], [Vector2(565, 15), Vector2(515, 145)],
		[Vector2(305, 590), Vector2(335, 475)], [Vector2(495, 590), Vector2(465, 475)],
	]
	for i in range(12):
		SB.add_region(r, "Jungle Leaf %d" % (i + 1), SB.leaf(jleaves[i][0], jleaves[i][1], 64), Color("#2B7D48") if i % 2 == 0 else Color("#4AA85B"))
	# Perch Vine & 4 Hanging Orchids (each orchid: 4 petals + center = 5 -> 20 parts -> 39)
	SB.add_region(r, "Canopy Vine", SB.curved_stalk(Vector2(135, 355), Vector2(665, 355), 24, 28, 28), Color("#6E4A2E"))
	var orchids := [Vector2(155, 175), Vector2(645, 175), Vector2(165, 465), Vector2(635, 465)]
	for k in range(4):
		for p in range(4):
			var ang := float(p) * PI * 0.5 + 0.35
			SB.add_region(r, "Orchid %d Petal %d" % [k + 1, p + 1], SB.petal(orchids[k].x, orchids[k].y, 58, 34, ang), Color("#EB6E9E") if k % 2 == 0 else Color("#A674D6"))
		SB.add_region(r, "Orchid %d Heart" % (k + 1), SB.circle(orchids[k].x, orchids[k].y, 16), Color("#FFD84D"))
	# Hero Colorful Toucan perched center (11 parts -> 50)
	SB.add_region(r, "Toucan Tail", SB.trapezoid(325, 345, 455, 34, 52), Color("#262D36"))
	SB.add_region(r, "Toucan Body", SB.ellipse(365, 305, 62, 76, 0.2), Color("#2C343D"))
	SB.add_region(r, "Toucan Wing", SB.ellipse(342, 315, 38, 56, 0.25), Color("#3E4A56"))
	SB.add_region(r, "Toucan Breast", SB.ellipse(392, 285, 38, 52), Color("#FFE04D"))
	SB.add_region(r, "Toucan Collar", SB.ellipse(392, 326, 36, 16), Color("#E3523B"))
	SB.add_region(r, "Toucan Head", SB.circle(395, 222, 36), Color("#262D36"))
	SB.add_region(r, "Toucan Eye Ring", SB.circle(406, 218, 16), Color("#59C2E8"))
	# 4-color Segmented Toucan Beak!
	SB.add_region(r, "Beak Base", SB.rect(422, 200, 36, 46), Color("#58B85C"))
	SB.add_region(r, "Beak Mid", SB.rect(456, 202, 42, 42), Color("#FFD43B"))
	SB.add_region(r, "Beak Front", SB.trapezoid(516, 204, 244, 38, 28), Color("#F27A2E"))
	SB.add_region(r, "Beak Tip", PackedVector2Array([Vector2(534, 204), Vector2(566, 224), Vector2(534, 244)]), Color("#D63E38"))
	# 2 Blue Morpho Butterflies (4 wings each = 8 parts -> total 58!)
	var mpos := [Vector2(265, 115), Vector2(535, 115)]
	for k in range(2):
		var mx: float = mpos[k].x
		var my: float = mpos[k].y
		SB.add_region(r, "Morpho %d UL" % (k + 1), SB.butterfly_wing(mx, my, 52, 42, -1.0, true), Color("#38A3F2"))
		SB.add_region(r, "Morpho %d UR" % (k + 1), SB.butterfly_wing(mx, my, 52, 42, 1.0, true), Color("#38A3F2"))
		SB.add_region(r, "Morpho %d LL" % (k + 1), SB.butterfly_wing(mx, my, 44, 38, -1.0, false), Color("#5EC6FA"))
		SB.add_region(r, "Morpho %d LR" % (k + 1), SB.butterfly_wing(mx, my, 44, 38, 1.0, false), Color("#5EC6FA"))


# LV 53: Northern Lights (59 parts)
static func _lv53_northern_lights(r: Array) -> void:
	SB.add_region(r, "Polar Night Sky", SB.rect(0, 0, 800, 385), Color("#142042"))
	# 6 Sweeping Multi-Color Aurora Ribbons (6 -> 7)
	var acols := [Color("#3CE0A3"), Color("#54E8C4"), Color("#4BA6E8"), Color("#8C73E6"), Color("#C975D9"), Color("#6CE8B0")]
	for i in range(6):
		var yt := 22.0 + float(i) * 38.0
		SB.add_region(r, "Aurora Ribbon %d" % (i + 1), SB.wave_band(yt, yt + 42, 22, 1.5, float(i) * 0.45, 22, 1.5, float(i) * 0.45 + 0.35), acols[i])
	# 8 Crisp Polar Stars & Moon (9 -> 16)
	SB.add_region(r, "Polar Crescent", SB.crescent(115, 78, 36), Color("#FFF4BF"))
	var pstars := [Vector2(245, 48), Vector2(385, 38), Vector2(525, 52), Vector2(675, 48), Vector2(735, 118), Vector2(215, 145), Vector2(595, 140), Vector2(445, 128)]
	for i in range(8):
		SB.add_region(r, "Polar Star %d" % (i + 1), SB.star(pstars[i].x, pstars[i].y, 16, 7, 4), Color("#FFF6C4"))
	# 5 Snow-Capped Arctic Peaks + 5 Snowcaps + 5 Shadow Facets = 15 parts -> 31
	var pmts := [
		[-30.0, 240.0, 95.0, 195.0, 395.0],
		[115.0, 410.0, 260.0, 155.0, 395.0],
		[270.0, 565.0, 415.0, 145.0, 395.0],
		[435.0, 710.0, 575.0, 165.0, 395.0],
		[575.0, 840.0, 715.0, 190.0, 395.0],
	]
	for i in range(5):
		SB.add_region(r, "Arctic Peak %d" % (i + 1), SB.mountain(pmts[i][0], pmts[i][1], pmts[i][2], pmts[i][3], pmts[i][4]), Color("#334B75"))
		SB.add_region(r, "Peak Shadow %d" % (i + 1), PackedVector2Array([Vector2(pmts[i][2], pmts[i][3]), Vector2(pmts[i][1], pmts[i][4]), Vector2(pmts[i][2] + 18, pmts[i][4])]), Color("#233659"))
		SB.add_region(r, "Peak Snow %d" % (i + 1), SB.mountain_snowcap(pmts[i][0], pmts[i][1], pmts[i][2], pmts[i][3], pmts[i][4], 0.38), Color("#E3F6FA"))
	# Frozen River + 4 Aurora Ice Reflections + 2 Snowy Banks (7 parts -> 38)
	SB.add_region(r, "Left Tundra Bank", SB.hill(445, 375, 165, -10, 450, 240), Color("#C5E2F2"))
	SB.add_region(r, "Right Tundra Bank", SB.hill(445, 375, 635, 350, 810, 240), Color("#B4D6EB"))
	SB.add_region(r, "Frozen River", SB.winding_ribbon(400, 375, 58, 400, 605, 305, 48, 0.8), Color("#2B5C8A"))
	SB.add_region(r, "Ice Mirror 1", SB.ellipse(395, 425, 62, 14), Color("#5CE6B8"))
	SB.add_region(r, "Ice Mirror 2", SB.ellipse(425, 470, 78, 16), Color("#63C9E8"))
	SB.add_region(r, "Ice Mirror 3", SB.ellipse(380, 518, 86, 16), Color("#9882EB"))
	SB.add_region(r, "Ice Mirror 4", SB.ellipse(420, 565, 96, 16), Color("#5CE6B8"))
	# 10 Frosted Spruce Trees (each: pine + snow cap = 20 parts -> 58) + 1 Arctic Fox/Igloo? Let's add 1 Cozy Igloo = 59!!
	var spxs := [48.0, 108.0, 168.0, 228.0, 288.0, 512.0, 572.0, 632.0, 692.0, 752.0]
	for i in range(10):
		var ty := 365.0 + (i % 2) * 38.0
		SB.add_region(r, "Tundra Spruce %d" % (i + 1), SB.pine_tier(spxs[i], ty, 66, 118), Color("#1E4C46") if i % 2 == 0 else Color("#2B665A"))
		SB.add_region(r, "Spruce Frost %d" % (i + 1), SB.pine_tier(spxs[i], ty, 40, 46), Color("#EFFAFF"))
	SB.add_region(r, "Snow Igloo", SB.mushroom_cap(145, 555, 68, 52), Color("#FFFFFF"))


# LV 54: Oasis Starlight (60 parts)
static func _lv54_oasis_starlight(r: Array) -> void:
	SB.add_region(r, "Desert Night Top", SB.rect(0, 0, 800, 155), Color("#1A2652"))
	SB.add_region(r, "Desert Night Mid", SB.rect(0, 150, 800, 155), Color("#2D3F78"))
	SB.add_region(r, "Desert Dusk Glow", SB.rect(0, 300, 800, 125), Color("#5E5A94"))
	SB.add_region(r, "Oasis Moon", SB.crescent(400, 115, 56), Color("#FFF3B0"))
	# 10 Desert Stars (10 -> 14)
	var dst := [
		Vector2(85, 65), Vector2(185, 95), Vector2(285, 55), Vector2(515, 55), Vector2(615, 95),
		Vector2(715, 65), Vector2(135, 175), Vector2(275, 165), Vector2(525, 165), Vector2(665, 175),
	]
	for i in range(10):
		SB.add_region(r, "Desert Star %d" % (i + 1), SB.star(dst[i].x, dst[i].y, 16, 7, 5), Color("#FFE98A"))
	# 6 Sweeping Layered Sand Dunes (6 -> 20)
	SB.add_region(r, "Far Dune Left", SB.hill(385, 275, 165, -10, 540, 260), Color("#B8895E"))
	SB.add_region(r, "Far Dune Right", SB.hill(385, 280, 645, 260, 810, 260), Color("#A67750"))
	SB.add_region(r, "Mid Dune Left", SB.hill(445, 345, 260, -10, 620, 290), Color("#CFA06E"))
	SB.add_region(r, "Mid Dune Right", SB.hill(445, 355, 565, 180, 810, 290), Color("#BD8D5E"))
	SB.add_region(r, "Front Dune Left", SB.hill(545, 465, 145, -10, 440, 230), Color("#E3B882"))
	SB.add_region(r, "Front Dune Right", SB.hill(545, 465, 655, 360, 810, 230), Color("#D6A872"))
	# Moonlit Oasis Pool + 3 Ripples + 2 Reeds (6 -> 26)
	SB.add_region(r, "Oasis Pool", SB.ellipse(400, 505, 235, 78), Color("#2A77A3"))
	SB.add_region(r, "Oasis Shimmer 1", SB.ellipse(400, 485, 145, 24), Color("#4FA3CC"))
	SB.add_region(r, "Oasis Shimmer 2", SB.ellipse(400, 520, 105, 18), Color("#8CD8EB"))
	SB.add_region(r, "Moon Reflection", SB.ellipse(400, 500, 46, 12), Color("#FFF2A6"))
	SB.add_region(r, "Oasis Grass L", SB.grass_tuft(205, 495, 74, 68), Color("#469454"))
	SB.add_region(r, "Oasis Grass R", SB.grass_tuft(595, 495, 74, 68), Color("#469454"))
	# 4 Date Palms around oasis (each: trunk + 5 fronds = 6 parts -> 24 parts -> 50)
	var palms := [
		[Vector2(215, 465), Vector2(145, 255), -28.0],
		[Vector2(285, 445), Vector2(265, 230), -14.0],
		[Vector2(515, 445), Vector2(535, 230), 14.0],
		[Vector2(585, 465), Vector2(655, 255), 28.0],
	]
	for p in range(4):
		var p0: Vector2 = palms[p][0]
		var p1: Vector2 = palms[p][1]
		SB.add_region(r, "Palm %d Trunk" % (p + 1), SB.curved_stalk(p0, p1, palms[p][2], 24, 15), Color("#855838"))
		for f in range(5):
			var ang := -2.85 + float(f) * 0.72
			SB.add_region(r, "Palm %d Frond %d" % [p + 1, f + 1], SB.petal(p1.x, p1.y, 102, 28, ang), Color("#34824A") if f % 2 == 0 else Color("#4EA35C"))
	# 2 Desert Tents + 6 Oasis Lanterns & Blossoms (10 parts -> total 60!)
	SB.add_region(r, "West Tent Roof", PackedVector2Array([Vector2(35, 515), Vector2(105, 425), Vector2(175, 515)]), Color("#C94A48"))
	SB.add_region(r, "West Tent Door", PackedVector2Array([Vector2(85, 515), Vector2(105, 465), Vector2(125, 515)]), Color("#FFE285"))
	SB.add_region(r, "East Tent Roof", PackedVector2Array([Vector2(625, 515), Vector2(695, 425), Vector2(765, 515)]), Color("#8D5AB8"))
	SB.add_region(r, "East Tent Door", PackedVector2Array([Vector2(675, 515), Vector2(695, 465), Vector2(715, 515)]), Color("#FFE285"))
	var blooms := [Vector2(155, 555), Vector2(255, 565), Vector2(355, 570), Vector2(445, 570), Vector2(545, 565), Vector2(645, 555)]
	for i in range(6):
		SB.add_region(r, "Oasis Lantern %d" % (i + 1), SB.diamond(blooms[i].x, blooms[i].y, 18, 22), Color("#FFD84F") if i % 2 == 0 else Color("#F58CA4"))


# LV 55: Zen Blossom Garden (61 parts)
static func _lv55_zen_blossom_garden(r: Array) -> void:
	SB.add_region(r, "Dawn Sky Top", SB.rect(0, 0, 800, 175), Color("#F7C6C7"))
	SB.add_region(r, "Dawn Sky Horizon", SB.rect(0, 170, 800, 210), Color("#FDE7D4"))
	SB.add_region(r, "Rising Sun Disc", SB.circle(400, 155, 76), Color("#EB5D56"))
	SB.add_region(r, "Mount Fuji Base", SB.mountain(145, 655, 400, 130, 395), Color("#586C94"))
	SB.add_region(r, "Mount Fuji Snow", SB.mountain_snowcap(145, 655, 400, 130, 395, 0.34), Color("#FFFFFF"))
	SB.add_region(r, "Distant Mist", SB.wave_band(320, 380, 10, 2.0, 0.0, 8, 2.0, 0.8), Color("#F7EDE8"))
	# 3-Tier Pagoda on Right Hill (9 parts -> 15)
	SB.add_region(r, "Pagoda Hill", SB.hill(435, 345, 660, 445, 810, 195), Color("#5A995C"))
	for t in range(3):
		var ty := 295.0 - float(t) * 58.0
		var tw := 118.0 - float(t) * 20.0
		SB.add_region(r, "Pagoda Wall %d" % (t + 1), SB.rect(655 - tw * 0.38, ty, tw * 0.76, 42), Color("#FAF3E6"))
		SB.add_region(r, "Pagoda Roof %d" % (t + 1), SB.trapezoid(655, ty - 22, ty + 6, tw * 0.72, tw * 1.18), Color("#B83E3B"))
	SB.add_region(r, "Pagoda Spire", SB.trunk(655, 165, 112, 14, 6), Color("#E6B84C"))
	SB.add_region(r, "Garden Lawn L", SB.hill(445, 365, 165, -10, 455, 225), Color("#6BB063"))
	# Red Torii Gate on Left (6 parts -> 21)
	SB.add_region(r, "Torii Pillar L", SB.trunk(135, 425, 245, 22, 18), Color("#C93D38"))
	SB.add_region(r, "Torii Pillar R", SB.trunk(235, 425, 245, 22, 18), Color("#C93D38"))
	SB.add_region(r, "Torii Lower Beam", SB.rect(108, 275, 154, 18), Color("#D64840"))
	SB.add_region(r, "Torii Top Beam", SB.trapezoid(185, 232, 255, 196, 174), Color("#B8332E"))
	SB.add_region(r, "Torii Cap", SB.rect(84, 224, 202, 12), Color("#2E353D"))
	SB.add_region(r, "Torii Plaque", SB.rect(172, 254, 26, 24), Color("#F2C94C"))
	# Zen Pond + Arched Red Bridge + 3 Raked Sand Bands (8 parts -> 29)
	SB.add_region(r, "Zen Koi Pond", SB.rect(0, 415, 800, 115), Color("#4695BD"))
	SB.add_region(r, "Bridge Arch", SB.rainbow_arc(400, 515, 92, 128, PI * 1.12, PI * 1.88, 20), Color("#C9463E"))
	SB.add_region(r, "Bridge Rail", SB.rainbow_arc(400, 495, 124, 142, PI * 1.14, PI * 1.86, 20), Color("#E35F52"))
	SB.add_region(r, "Zen Sand 1", SB.wave_band(518, 550, 8, 4.0, 0.0, 8, 4.0, 0.5), Color("#F0E4CC"))
	SB.add_region(r, "Zen Sand 2", SB.wave_band(548, 578, 8, 4.0, 0.5, 8, 4.0, 1.0), Color("#E3D3B5"))
	SB.add_region(r, "Zen Sand 3", SB.wave_band(576, 605, 8, 4.0, 1.0, 4, 2.0, 0.0), Color("#F0E4CC"))
	SB.add_region(r, "Zen Stone L", SB.rock(185, 565, 42, 24, 1.5), Color("#7A868E"))
	SB.add_region(r, "Zen Stone R", SB.rock(615, 565, 42, 24, 2.5), Color("#7A868E"))
	# Weeping Cherry Blossom Boughs & 12 Sakura Blooms (2 branches + 12*2? Let's make 16 Sakura blossoms + 12 Pond ripples/stepping stones + 4 Lanterns = 32 -> total 61!)
	SB.add_region(r, "Sakura Bough L", SB.curved_stalk(Vector2(-10, 65), Vector2(285, 145), 18, 28, 14), Color("#633F2A"))
	SB.add_region(r, "Sakura Bough R", SB.curved_stalk(Vector2(810, 65), Vector2(535, 135), -18, 28, 14), Color("#633F2A"))
	var sk := [
		Vector2(65, 95), Vector2(135, 78), Vector2(195, 128), Vector2(265, 145), Vector2(105, 155),
		Vector2(735, 95), Vector2(665, 78), Vector2(605, 128), Vector2(535, 135), Vector2(695, 155),
		Vector2(315, 88), Vector2(485, 88),
	]
	for i in range(12):
		SB.add_region(r, "Sakura Cluster %d" % (i + 1), SB.circle(sk[i].x, sk[i].y, 28), Color("#FFB7CE") if i % 2 == 0 else Color("#FFD6E4"))
		SB.add_region(r, "Sakura Heart %d" % (i + 1), SB.circle(sk[i].x, sk[i].y, 11), Color("#FFE05A"))
	# 2 Stone Lanterns (base + cap each = 4) + 2 Koi Fish in Pond (2) = 6 -> 29 + 2 + 24 + 6 = 61!!
	SB.add_region(r, "Stone Lantern L Base", SB.rect(52, 435, 34, 52), Color("#98A4AB"))
	SB.add_region(r, "Stone Lantern L Roof", SB.trapezoid(69, 410, 438, 24, 56), Color("#7D8A91"))
	SB.add_region(r, "Stone Lantern R Base", SB.rect(714, 435, 34, 52), Color("#98A4AB"))
	SB.add_region(r, "Stone Lantern R Roof", SB.trapezoid(731, 410, 438, 24, 56), Color("#7D8A91"))
	SB.add_region(r, "Pond Koi 1", SB.fish_body(255, 475, 42, 16, 1.0), Color("#F27838"))
	SB.add_region(r, "Pond Koi 2", SB.fish_body(545, 475, 42, 16, -1.0), Color("#FAF5EC"))


# LV 56: Reef Sanctuary (62 parts)
static func _lv56_reef_sanctuary(r: Array) -> void:
	SB.add_region(r, "Deep Sanctuary Water", SB.rect(0, 0, 800, 600), Color("#1A4E7A"))
	# 6 Sunlit Ocean Vault Rays (6 -> 7)
	for i in range(6):
		var a0 := 0.25 + float(i) * 0.44
		SB.add_region(r, "Reef Sunbeam %d" % (i + 1), SB.sun_ray(400, -10, 35, 580, a0, 0.10, 0.14), Color("#2D79A6") if i % 2 == 0 else Color("#3D92BD"))
	# Seabed + Reef Arch Vault Left & Right (4 -> 11)
	SB.add_region(r, "Reef Arch Left", SB.hill(585, 295, 65, -10, 295, 155), Color("#466E85"))
	SB.add_region(r, "Reef Arch Right", SB.hill(585, 295, 735, 505, 810, 155), Color("#3D6278"))
	SB.add_region(r, "Sanctuary Sand", SB.hill(545, 485, 400, -10, 810, 420), Color("#E6CA96"))
	SB.add_region(r, "Sand Ripple", SB.ellipse(400, 560, 265, 32), Color("#D6B67E"))
	# Graceful Manta Ray gliding upper-center (9 faceted sections -> 20)
	SB.add_region(r, "Manta Tail", SB.curved_stalk(Vector2(400, 235), Vector2(400, 345), 14, 16, 6), Color("#2B486B"))
	SB.add_region(r, "Manta Wing L", PackedVector2Array([Vector2(400, 120), Vector2(185, 195), Vector2(285, 255), Vector2(400, 235)]), Color("#2D5682"))
	SB.add_region(r, "Manta Wing R", PackedVector2Array([Vector2(400, 120), Vector2(615, 195), Vector2(515, 255), Vector2(400, 235)]), Color("#2D5682"))
	SB.add_region(r, "Manta Patch L", SB.ellipse(315, 190, 52, 24, -0.35), Color("#73B8DE"))
	SB.add_region(r, "Manta Patch R", SB.ellipse(485, 190, 52, 24, 0.35), Color("#73B8DE"))
	SB.add_region(r, "Manta Core", SB.diamond(400, 185, 58, 66), Color("#467BA8"))
	SB.add_region(r, "Manta Stripe", SB.diamond(400, 185, 26, 40), Color("#B8E6F7"))
	SB.add_region(r, "Manta Fin L", SB.petal(372, 130, 52, 20, -2.05), Color("#25456B"))
	SB.add_region(r, "Manta Fin R", SB.petal(428, 130, 52, 20, -1.09), Color("#25456B"))
	# 12 Colorful Coral Colonies & Kelp across reef floor (12 -> 32)
	var corals := [
		[75.0, 495.0, Color("#EB6E88")], [155.0, 515.0, Color("#F2884B")], [245.0, 495.0, Color("#A674C9")],
		[335.0, 515.0, Color("#F2B844")], [465.0, 515.0, Color("#E86452")], [555.0, 495.0, Color("#56B8A6")],
		[645.0, 515.0, Color("#EB6E88")], [725.0, 495.0, Color("#F2944B")],
	]
	for i in range(8):
		SB.add_region(r, "Coral Colony %d" % (i + 1), SB.canopy(corals[i][0], corals[i][1], 48, 42, 7, 0.16), corals[i][2])
	var kxs := [48.0, 115.0, 685.0, 752.0]
	for i in range(4):
		SB.add_region(r, "Reef Kelp %d" % (i + 1), SB.curved_stalk(Vector2(kxs[i], 470), Vector2(kxs[i], 235 + (i % 2) * 45), 18, 22, 12), Color("#38965E") if i % 2 == 0 else Color("#52B372"))
	# 6 Schooling Clownfish & Tangs (each: tail + body + stripe = 3 -> 18 parts -> 50)
	var school := [
		[155.0, 295.0, 1.0, Color("#F57A36"), Color("#FFFFFF")],
		[245.0, 365.0, 1.0, Color("#FFD43B"), Color("#3878B8")],
		[345.0, 415.0, 1.0, Color("#F2685B"), Color("#FFF6E5")],
		[645.0, 295.0, -1.0, Color("#58C4D6"), Color("#FFE05A")],
		[555.0, 365.0, -1.0, Color("#F57A36"), Color("#FFFFFF")],
		[465.0, 415.0, -1.0, Color("#A67EE0"), Color("#FFE596")],
	]
	for i in range(6):
		var fx: float = school[i][0]
		var fy: float = school[i][1]
		var fd: float = school[i][2]
		SB.add_region(r, "Fish %d Tail" % (i + 1), SB.fish_tail(fx - 34 * fd, fy, 28, 34, fd), school[i][4])
		SB.add_region(r, "Fish %d Body" % (i + 1), SB.fish_body(fx, fy, 42, 24, fd), school[i][3])
		SB.add_region(r, "Fish %d Band" % (i + 1), SB.rect(fx - 8, fy - 20, 16, 40), school[i][4])
	# 12 Rising Bubbles, Pearls & Giant Clam (total 62!)
	SB.add_region(r, "Giant Clam Base", SB.mushroom_cap(400, 560, 56, 36), Color("#D688A4"))
	SB.add_region(r, "Sanctuary Pearl", SB.circle(400, 548, 16), Color("#FFFDF7"))
	var sbub := [
		Vector2(95, 115), Vector2(175, 85), Vector2(275, 95), Vector2(525, 95), Vector2(625, 85),
		Vector2(705, 115), Vector2(135, 195), Vector2(665, 195), Vector2(315, 295), Vector2(485, 295),
	]
	for i in range(10):
		SB.add_region(r, "Reef Bubble %d" % (i + 1), SB.circle(sbub[i].x, sbub[i].y, 16 + (i % 2) * 5), Color("#B8EFFC"))


# LV 57: Alpine Viaduct (63 parts)
static func _lv57_alpine_viaduct(r: Array) -> void:
	SB.add_region(r, "Gorge Sky Top", SB.rect(0, 0, 800, 155), Color("#7DBCE8"))
	SB.add_region(r, "Gorge Sky Low", SB.rect(0, 150, 800, 185), Color("#C6E8FA"))
	SB.add_region(r, "Alpine Sun", SB.circle(125, 88, 44), Color("#FFE266"))
	# 4 Grand Snow Peaks + 4 Snowcaps (8 -> 11)
	var vmt := [
		[-30.0, 295.0, 125.0, 115.0, 365.0],
		[155.0, 505.0, 330.0, 85.0, 365.0],
		[355.0, 685.0, 520.0, 95.0, 365.0],
		[540.0, 840.0, 695.0, 125.0, 365.0],
	]
	for i in range(4):
		SB.add_region(r, "Gorge Peak %d" % (i + 1), SB.mountain(vmt[i][0], vmt[i][1], vmt[i][2], vmt[i][3], vmt[i][4]), Color("#6A84A3") if i % 2 == 0 else Color("#587191"))
		SB.add_region(r, "Gorge Snow %d" % (i + 1), SB.mountain_snowcap(vmt[i][0], vmt[i][1], vmt[i][2], vmt[i][3], vmt[i][4], 0.36), Color("#FFFFFF"))
	# Steep Gorge Slopes + Gorge Rapids (4 -> 15)
	SB.add_region(r, "Gorge Slope L", SB.hill(565, 295, 55, -10, 420, 225), Color("#468C52"))
	SB.add_region(r, "Gorge Slope R", SB.hill(565, 295, 745, 380, 810, 225), Color("#3A7D48"))
	SB.add_region(r, "Gorge River", SB.winding_ribbon(400, 365, 75, 400, 605, 315, 32, 0.7), Color("#469ED1"))
	SB.add_region(r, "River Rapid", SB.ellipse(400, 525, 115, 24), Color("#B8EBF7"))
	# Iconic 5-Arch Stone Railway Viaduct (5 piers + 5 arch spandrels + viaduct deck = 11 parts -> 26)
	for i in range(5):
		var px := 120.0 + float(i) * 140.0
		SB.add_region(r, "Viaduct Pier %d" % (i + 1), SB.trapezoid(px, 345, 515, 42, 58), Color("#B8B2A6") if i % 2 == 0 else Color("#A59F94"))
	for i in range(5):
		var ax := 50.0 + float(i) * 140.0
		SB.add_region(r, "Viaduct Arch %d" % (i + 1), SB.rainbow_arc(ax + 70, 395, 38, 62, PI, TAU, 14), Color("#CFC9BC"))
	SB.add_region(r, "Viaduct Deck", SB.rect(0, 322, 800, 28), Color("#948F84"))
	# Vintage Alpine Steam Train crossing the viaduct! (Locomotive + 3 Carriages + 6 Windows + 5 Steam Puffs = 15 parts -> 41)
	SB.add_region(r, "Locomotive Boiler", SB.rounded_rect(515, 275, 92, 46, 10), Color("#2E3B46"))
	SB.add_region(r, "Locomotive Cab", SB.rect(470, 258, 52, 64), Color("#C9443A"))
	SB.add_region(r, "Locomotive Stack", SB.trapezoid(585, 240, 278, 22, 16), Color("#3E4A56"))
	SB.add_region(r, "Carriage 1", SB.rect(352, 266, 108, 56), Color("#D65442"))
	SB.add_region(r, "Carriage 2", SB.rect(232, 266, 108, 56), Color("#D65442"))
	SB.add_region(r, "Carriage 3", SB.rect(112, 266, 108, 56), Color("#D65442"))
	var wins := [130.0, 182.0, 250.0, 302.0, 370.0, 422.0]
	for i in range(6):
		SB.add_region(r, "Train Window %d" % (i + 1), SB.rect(wins[i], 280, 34, 24), Color("#FFE994"))
	var puffs := [[575.0, 218.0, 20.0], [538.0, 195.0, 26.0], [492.0, 176.0, 30.0], [435.0, 162.0, 34.0], [372.0, 152.0, 32.0]]
	for i in range(5):
		SB.add_region(r, "Steam Puff %d" % (i + 1), SB.circle(puffs[i][0], puffs[i][1], puffs[i][2]), Color("#FFFFFF") if i % 2 == 0 else Color("#EBF3F7"))
	# 12 Gorge Pines + 10 Foreground Rocks & Rapids (22 parts -> total 63!)
	var gpx := [42.0, 96.0, 152.0, 208.0, 262.0, 315.0, 485.0, 538.0, 592.0, 648.0, 704.0, 758.0]
	for i in range(12):
		var ty := 415.0 + (i % 3) * 28.0
		SB.add_region(r, "Gorge Pine %d" % (i + 1), SB.pine_tier(gpx[i], ty, 58, 92), Color("#215438") if i % 2 == 0 else Color("#327348"))
	var grk := [Vector2(75, 565), Vector2(185, 575), Vector2(295, 565), Vector2(505, 565), Vector2(615, 575), Vector2(725, 565)]
	for i in range(6):
		SB.add_region(r, "Gorge Boulder %d" % (i + 1), SB.rock(grk[i].x, grk[i].y, 38, 22, float(i + 1)), Color("#7A868E") if i % 2 == 0 else Color("#627078"))
	SB.add_region(r, "River Foam L", SB.ellipse(355, 465, 42, 12), Color("#E3F7FC"))
	SB.add_region(r, "River Foam R", SB.ellipse(445, 570, 46, 12), Color("#E3F7FC"))


# LV 58: Ancient Treehouse (64 parts)
static func _lv58_ancient_treehouse(r: Array) -> void:
	SB.add_region(r, "Enchanted Sky", SB.rect(0, 0, 800, 385), Color("#9AD6F5"))
	SB.add_region(r, "Sun Halo", SB.circle(675, 105, 54), Color("#FFE266"))
	SB.add_region(r, "Cloud L", SB.cloud(145, 85, 0.85, 0.65), Color("#FFFFFF"))
	SB.add_region(r, "Far Forest Hill", SB.hill(455, 365, 220, -10, 810, 390), Color("#6CB463"))
	SB.add_region(r, "Glade Meadow", SB.hill(535, 465, 520, -10, 810, 420), Color("#4E9952"))
	# 12 Lush Giant Oak Canopy Clusters across top (12 -> 17)
	var cpos := [
		Vector2(85, 165), Vector2(185, 115), Vector2(295, 88), Vector2(405, 78),
		Vector2(515, 92), Vector2(615, 125), Vector2(715, 175),
		Vector2(155, 215), Vector2(275, 185), Vector2(405, 165), Vector2(535, 185), Vector2(645, 220),
	]
	for i in range(12):
		SB.add_region(r, "Oak Canopy %d" % (i + 1), SB.canopy(cpos[i].x, cpos[i].y, 82, 62, 7, 0.12), Color("#388A4B") if i % 3 == 0 else (Color("#4EA658") if i % 3 == 1 else Color("#6BC263")))
	# Ancient Oak Trunk, 4 Bark Panels, 4 Roots, 2 Boughs (11 parts -> 28)
	SB.add_region(r, "Oak Main Trunk", SB.trunk(395, 525, 225, 175, 132), Color("#7D5032"))
	SB.add_region(r, "Bark Panel 1", SB.rect(342, 345, 36, 135), Color("#694127"))
	SB.add_region(r, "Bark Panel 2", SB.rect(418, 355, 36, 125), Color("#8E5D3B"))
	SB.add_region(r, "Trunk Hollow Door", SB.arch_dome(395, 515, 56, 78), Color("#F7D47A"))
	SB.add_region(r, "Trunk Round Window", SB.circle(395, 398, 20), Color("#FFE68A"))
	SB.add_region(r, "Oak Root 1", SB.curved_stalk(Vector2(325, 505), Vector2(185, 575), -20, 34, 18), Color("#7D5032"))
	SB.add_region(r, "Oak Root 2", SB.curved_stalk(Vector2(355, 515), Vector2(275, 585), -12, 28, 16), Color("#6B4229"))
	SB.add_region(r, "Oak Root 3", SB.curved_stalk(Vector2(435, 515), Vector2(515, 585), 12, 28, 16), Color("#6B4229"))
	SB.add_region(r, "Oak Root 4", SB.curved_stalk(Vector2(465, 505), Vector2(615, 575), 20, 34, 18), Color("#7D5032"))
	SB.add_region(r, "Tree Bough L", SB.curved_stalk(Vector2(335, 295), Vector2(135, 275), 16, 36, 22), Color("#6E462C"))
	SB.add_region(r, "Tree Bough R", SB.curved_stalk(Vector2(455, 295), Vector2(665, 275), -16, 36, 22), Color("#6E462C"))
	# Main Cozy Treehouse + Side Lookout Pod (14 parts -> 42)
	SB.add_region(r, "Treehouse Deck", SB.rect(280, 290, 230, 22), Color("#94633E"))
	SB.add_region(r, "Treehouse Wall", SB.rect(305, 205, 180, 88), Color("#D69E63"))
	SB.add_region(r, "Treehouse Roof", SB.trapezoid(395, 145, 208, 145, 225), Color("#C9523B"))
	SB.add_region(r, "Treehouse Chimney", SB.rect(445, 128, 22, 36), Color("#855240"))
	SB.add_region(r, "Treehouse Window L", SB.circle(345, 245, 20), Color("#FFE47A"))
	SB.add_region(r, "Treehouse Window R", SB.circle(445, 245, 20), Color("#FFE47A"))
	SB.add_region(r, "Treehouse Door", SB.arch_dome(395, 293, 36, 52), Color("#6E452B"))
	# Side Pod on Right Bough
	SB.add_region(r, "Lookout Deck", SB.rect(555, 285, 118, 18), Color("#94633E"))
	SB.add_region(r, "Lookout Wall", SB.rect(570, 222, 88, 66), Color("#E3B278"))
	SB.add_region(r, "Lookout Roof", SB.mushroom_cap(614, 226, 62, 48), Color("#4685B8"))
	SB.add_region(r, "Lookout Window", SB.circle(614, 252, 18), Color("#FFE47A"))
	# Rope Bridge planks (3)
	SB.add_region(r, "Rope Bridge L", SB.rect(495, 295, 20, 18), Color("#B88552"))
	SB.add_region(r, "Rope Bridge C", SB.rect(518, 299, 20, 18), Color("#C99660"))
	SB.add_region(r, "Rope Bridge R", SB.rect(541, 295, 20, 18), Color("#B88552"))
	# Rope Ladder (6 rungs) + 6 Hanging Lanterns + 6 Meadow Mushrooms & Flowers + 4 Hanging Vines (22 parts -> total 64!)
	for i in range(6):
		SB.add_region(r, "Ladder Rung %d" % (i + 1), SB.rect(248, 315 + float(i) * 32, 44, 14), Color("#C9965E"))
	var lants := [Vector2(135, 315), Vector2(195, 325), Vector2(315, 335), Vector2(475, 335), Vector2(585, 325), Vector2(655, 315)]
	for i in range(6):
		SB.add_region(r, "Glow Lantern %d" % (i + 1), SB.diamond(lants[i].x, lants[i].y, 16, 22), Color("#FFE266") if i % 2 == 0 else Color("#F59A42"))
	var fls := [Vector2(75, 535), Vector2(145, 555), Vector2(235, 530), Vector2(565, 530), Vector2(655, 555), Vector2(725, 535)]
	for i in range(6):
		SB.add_region(r, "Glade Shroom %d" % (i + 1), SB.mushroom_cap(fls[i].x, fls[i].y, 26, 22), Color("#E35248") if i % 2 == 0 else Color("#F2A83B"))
	var vins := [Vector2(75, 255), Vector2(115, 235), Vector2(695, 245), Vector2(745, 265)]
	for i in range(4):
		SB.add_region(r, "Hanging Vine %d" % (i + 1), SB.petal(vins[i].x, vins[i].y, 92, 26, PI * 0.5), Color("#56AB5B"))


# LV 59: Botanical Mandala (65 parts)
static func _lv59_botanical_mandala(r: Array) -> void:
	# 4 Corner botanical backdrop quadrants (4)
	SB.add_region(r, "Corner Frame NW", SB.rect(0, 0, 400, 300), Color("#E3EFE4"))
	SB.add_region(r, "Corner Frame NE", SB.rect(400, 0, 400, 300), Color("#F6EBD8"))
	SB.add_region(r, "Corner Frame SW", SB.rect(0, 300, 400, 300), Color("#F6EBD8"))
	SB.add_region(r, "Corner Frame SE", SB.rect(400, 300, 400, 300), Color("#E3EFE4"))
	# Outer Ring: 12 Stained-Glass Botanical Wedges (12 -> 16)
	for i in range(12):
		var a0 := TAU * float(i) / 12.0
		var a1 := TAU * float(i + 1) / 12.0
		SB.add_region(r, "Outer Ring %d" % (i + 1), SB.ring_wedge(400, 300, 225, 286, a0, a1, 5), Color("#3E8F6E") if i % 2 == 0 else Color("#58B38A"))
	# 12 Large Floral Petals (12 -> 28)
	for i in range(12):
		var ang := TAU * float(i) / 12.0
		SB.add_region(r, "Outer Petal %d" % (i + 1), SB.petal(400, 300, 238, 66, ang), Color("#EE6A7C") if i % 2 == 0 else Color("#F59B62"))
	# 12 Mid Botanical Leaves between petals (12 -> 40)
	for i in range(12):
		var ang := TAU * float(i) / 12.0 + PI / 12.0
		SB.add_region(r, "Mid Leaf %d" % (i + 1), SB.petal(400, 300, 185, 54, ang), Color("#4DA85B") if i % 2 == 0 else Color("#7DC96E"))
	# 12 Inner Sun Petals (12 -> 52)
	for i in range(12):
		var ang := TAU * float(i) / 12.0
		SB.add_region(r, "Inner Petal %d" % (i + 1), SB.petal(400, 300, 132, 42, ang), Color("#FFD44D") if i % 2 == 0 else Color("#FFE88A"))
	# 8 Inner Jewel Dots + 1 Radiant Center (9 -> 61)
	for i in range(8):
		var ang := TAU * float(i) / 8.0
		SB.add_region(r, "Mandala Jewel %d" % (i + 1), SB.circle(400 + cos(ang) * 74, 300 + sin(ang) * 74, 18), Color("#59B3D6") if i % 2 == 0 else Color("#9E77C9"))
	SB.add_region(r, "Mandala Heart", SB.circle(400, 300, 44), Color("#E85D4A"))
	# 4 Corner Botanical Medallions (total 65!)
	var cm := [Vector2(78, 78), Vector2(722, 78), Vector2(78, 522), Vector2(722, 522)]
	for i in range(4):
		SB.add_region(r, "Corner Rosette %d" % (i + 1), SB.star(cm[i].x, cm[i].y, 52, 26, 6), Color("#E8A444") if i % 2 == 0 else Color("#589CC2"))


# LV 60: Earth's Symphony — Grand Finale (68 parts!)
static func _lv60_earths_symphony(r: Array) -> void:
	# 10 Stained-Glass Celestial Sky Rays uniting starry twilight & golden sun! (10)
	for i in range(10):
		var a0 := PI + float(i) * (PI / 10.0)
		var a1 := a0 + (PI / 10.0)
		var col := Color("#354C8A") if i < 2 or i > 7 else (Color("#F7B872") if i % 2 == 0 else Color("#FFE394"))
		SB.add_region(r, "Symphony Ray %d" % (i + 1), SB.ring_wedge(400, 405, 20, 660, a0, a1, 6), col)
	SB.add_region(r, "Grand Sun", SB.circle(400, 108, 52), Color("#FFF3A6"))
	# 4 Cosmos Stars + 2 High Clouds (6 -> 17)
	SB.add_region(r, "Twilight Star 1", SB.star(85, 65, 20, 9, 5), Color("#FFF4B8"))
	SB.add_region(r, "Twilight Star 2", SB.star(165, 115, 16, 7, 5), Color("#FFF4B8"))
	SB.add_region(r, "Twilight Star 3", SB.star(715, 65, 20, 9, 5), Color("#FFF4B8"))
	SB.add_region(r, "Twilight Star 4", SB.star(635, 115, 16, 7, 5), Color("#FFF4B8"))
	SB.add_region(r, "Grand Cloud L", SB.cloud(265, 85, 0.8, 0.62), Color("#FFFFFF"))
	SB.add_region(r, "Grand Cloud R", SB.cloud(535, 85, 0.8, 0.62), Color("#FFFFFF"))
	# 5 Majestic Peaks + 5 Snowcaps (10 -> 27)
	var emts := [
		[-50.0, 255.0, 105.0, 175.0, 460.0, Color("#5A739C")],
		[115.0, 395.0, 250.0, 135.0, 460.0, Color("#4D658C")],
		[265.0, 535.0, 400.0, 155.0, 460.0, Color("#637DA6")],
		[405.0, 685.0, 550.0, 135.0, 460.0, Color("#4D658C")],
		[545.0, 850.0, 695.0, 175.0, 460.0, Color("#5A739C")],
	]
	for i in range(5):
		SB.add_region(r, "Grand Peak %d" % (i + 1), SB.mountain(emts[i][0], emts[i][1], emts[i][2], emts[i][3], emts[i][4]), emts[i][5])
		SB.add_region(r, "Grand Snow %d" % (i + 1), SB.mountain_snowcap(emts[i][0], emts[i][1], emts[i][2], emts[i][3], emts[i][4], 0.36), Color("#FAFDFE"))
	# Central Waterfall + 2 Terraced Foothills + Ocean Bay (6 -> 33)
	SB.add_region(r, "Foothill West", SB.hill(445, 345, 165, -10, 440, 240), Color("#4E9A54"))
	SB.add_region(r, "Foothill East", SB.hill(445, 345, 635, 360, 810, 240), Color("#428A4C"))
	SB.add_region(r, "Mountain Cascade", SB.trapezoid(400, 315, 455, 52, 86), Color("#8CE0F5"))
	SB.add_region(r, "Ocean Bay Top", SB.wave_band(440, 520, 9, 3.0, 0.0, 10, 3.0, 1.0), Color("#3685B8"))
	SB.add_region(r, "Ocean Bay Front", SB.wave_band(515, 605, 10, 3.0, 1.0, 5, 2.0, 0.0), Color("#256496"))
	SB.add_region(r, "Cascade Foam", SB.ellipse(400, 455, 76, 22), Color("#EFFAFF"))
	# 10 Redwood & Alpine Pines (5 west + 5 east -> 43)
	var rpx := [42.0, 102.0, 162.0, 222.0, 282.0, 518.0, 578.0, 638.0, 698.0, 758.0]
	for i in range(10):
		var ty := 335.0 + (i % 2) * 32.0
		SB.add_region(r, "Redwood Pine %d" % (i + 1), SB.pine_tier(rpx[i], ty, 64, 108), Color("#235C3B") if i % 2 == 0 else Color("#327849"))
	# 2 Foreground Wildflower Meadows (Left & Right) + Sailboat + Jumping Whale Tail (6 -> 49)
	SB.add_region(r, "West Meadow Shore", SB.hill(585, 485, 115, -10, 325, 165), Color("#6BB85C"))
	SB.add_region(r, "East Meadow Shore", SB.hill(585, 485, 685, 475, 810, 165), Color("#5CA854"))
	SB.add_region(r, "Voyager Hull", SB.boat_hull(345, 535, 92, 24), Color("#C94E3E"))
	SB.add_region(r, "Voyager Sail", SB.sail(345, 468, 522, 385, 10), Color("#FFFFFF"))
	SB.add_region(r, "Whale Fluke L", SB.petal(465, 545, 58, 28, -2.25), Color("#3D6E96"))
	SB.add_region(r, "Whale Fluke R", SB.petal(465, 545, 58, 28, -0.89), Color("#3D6E96"))
	# 12 Wildflowers & Autumn Leaves + 7 Stained-Glass Sun-Rainbow Jewels along bottom/sky (19 -> total 68!)
	var wfl := [
		Vector2(48, 545), Vector2(108, 530), Vector2(168, 550), Vector2(228, 538), Vector2(278, 565),
		Vector2(522, 565), Vector2(572, 538), Vector2(632, 550), Vector2(692, 530), Vector2(752, 545),
	]
	var fcols := [Color("#F26B8A"), Color("#FFD44D"), Color("#A67EE0"), Color("#F5943D"), Color("#FF9EB5")]
	for i in range(10):
		SB.add_region(r, "Meadow Bloom %d" % (i + 1), SB.circle(wfl[i].x, wfl[i].y, 20), fcols[i % 5])
	# 2 Flying Birds + 7 Radiant Rainbow Arc Gems across the upper vault!
	SB.add_region(r, "Sky Bird L", SB.petal(335, 175, 48, 16, -0.25), Color("#3D4A56"))
	SB.add_region(r, "Sky Bird R", SB.petal(465, 175, 48, 16, 0.25), Color("#3D4A56"))
	var rcols := [Color("#F0655B"), Color("#F59A42"), Color("#FFE05A"), Color("#6BC46A"), Color("#56B3E3"), Color("#7B8CE0"), Color("#B87EE0")]
	for i in range(7):
		var a0 := PI + 0.35 + float(i) * ((PI - 0.70) / 7.0)
		var a1 := a0 + ((PI - 0.70) / 7.0)
		SB.add_region(r, "Rainbow Prism %d" % (i + 1), SB.ring_wedge(400, 290, 218, 248, a0, a1, 5), rcols[i])
