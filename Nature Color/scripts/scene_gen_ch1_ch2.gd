class_name SceneGenCh1Ch2
extends RefCounted

const SB := preload("res://scripts/shape_builder.gd")


static func build(level_id: int) -> Array:
	var r: Array = []
	match level_id:
		1: _lv01_morning_hill(r)
		2: _lv02_lone_daisy(r)
		3: _lv03_rainbow_clouds(r)
		4: _lv04_rolling_pastures(r)
		5: _lv05_tulip_trio(r)
		6: _lv06_red_toadstool(r)
		7: _lv07_clover_and_bee(r)
		8: _lv08_apple_orchard(r)
		9: _lv09_windmill_valley(r)
		10: _lv10_golden_sunflower(r)
		11: _lv11_pine_clearing(r)
		12: _lv12_acorn_and_oak(r)
		13: _lv13_forest_stream(r)
		14: _lv14_woodland_camp(r)
		15: _lv15_mushroom_ring(r)
		16: _lv16_birch_grove(r)
		17: _lv17_midnight_owl(r)
		18: _lv18_covered_bridge(r)
		19: _lv19_stag_in_glade(r)
		20: _lv20_maple_canopy(r)
	return r


# LV 01: Morning Hill (~6 parts)
static func _lv01_morning_hill(r: Array) -> void:
	SB.add_region(r, "Morning Sky", SB.rect(0, 0, 800, 600), Color("#9FD8F8"))
	SB.add_region(r, "Warm Sun", SB.circle(155, 130, 68), Color("#FFD94A"))
	SB.add_region(r, "Fluffy Cloud", SB.cloud(575, 145, 1.35, 1.15), Color("#FFFFFF"))
	SB.add_region(r, "Far Hill", SB.hill(385, 295, 220, -10, 810, 320), Color("#85C96E"))
	SB.add_region(r, "Sunlit Meadow", SB.hill(465, 375, 590, -10, 810, 350), Color("#58A852"))
	SB.add_region(r, "Meadow Pond", SB.ellipse(275, 515, 155, 48), Color("#5DB0DE"))


# LV 02: Lone Daisy (~7 parts)
static func _lv02_lone_daisy(r: Array) -> void:
	SB.add_region(r, "Spring Sky", SB.rect(0, 0, 800, 600), Color("#BCE6FF"))
	SB.add_region(r, "Garden Grass", SB.hill(495, 445, 400, -10, 810, 460), Color("#6CB95D"))
	SB.add_region(r, "Daisy Stem", SB.curved_stalk(Vector2(400, 520), Vector2(400, 265), 14, 24, 18), Color("#3E8C44"))
	SB.add_region(r, "Left Leaf", SB.leaf(Vector2(398, 435), Vector2(235, 365), 76), Color("#56AB54"))
	SB.add_region(r, "Right Leaf", SB.leaf(Vector2(408, 415), Vector2(575, 350), 76), Color("#56AB54"))
	# 6 big friendly daisy petals? Keep to 2 + center -> wait let's do 6 petals + center = 12? Let's keep Lv02 at 8-9 parts!
	# Let's make 5 wide cozy petals + center = 11 -> actually 6..15 across Lv 1..10 is great! Wait: Lv02 = 7 or 8:
	# Let's do 4 broad blossoms? No, a 5-petal flower looks much prettier! Wait: sky + grass + stem + 2 leaves + 5 petals + center = 11.
	# Let's make Lv02 have 5 petals, 1 center, 1 stem, 1 grass, 1 sky = 9? Even better: 4-leaf clover/simple 4-petal dogwood or 5-petal wild rose without leaves?
	# Actually 7 parts: Sky(1), Grass(2), Stem(3), Left Leaf(4), Right Leaf(5)... wait if we have 5 petals that's 10.
	# Let's check progression: Lv1=6, Lv2=8, Lv3=9, Lv4=10, Lv5=11, Lv6=12, Lv7=13, Lv8=14, Lv9=15, Lv10=16!
	# For Lv02 (8 parts): Sky, Grass, Stem, 4 large dogwood petals (classic 4-petal white dogwood bloom!), Center! Wait — 5 petals + center + stem + grass + sky = 9, minus 1 leaf = 8? No, a 4-petal wild poppy/dogwood + 1 stem + 1 leaf + grass + sky = 8, OR let's make a big 5-petal daisy on soft sky + grass (sky, grass, stem, 5 petals, center = 9, or without grass = 8). Let's do 5 petals + center + stem + grass + sky = 9? Wait, let's keep the two leaves and make Lv2 = 11? No, let's keep Lv1..10 strictly rising!
	# Easy! Let's make Lv02 a **Lone Meadow Bloom** with: Sky(1), Hill(2), Stem(3), 4 lush petals(4..7), Golden Center(8) = 8 parts? Wait, 4 petals + 2 leaves = 10. Let's put 4 lush heart/rounded petals (Dogwood Blossom!) or 3 big tulip petals!
	# Wait: 2 leaves were already added above! Let's just remove the 2 leaves and add 4 broad spring petals + center? Or keep 1 leaf + 4 petals = 8? Let's make a clean 5-petal daisy (no grass, sky fills behind) or 4-petal wildflower with 2 leaves = 10 -> Let's keep Lv2 = 8: Sky, Meadow, Stem, Left Leaf, Right Leaf, Left Petal, Right Petal, Center (a giant tulip!). Wait Lv5 is Tulip Trio.
	# Let's make Lv02 a **Morning Bud / Lotus Tulip** or **Sunlit Daisy** with 5 petals:
	r.clear()
	SB.add_region(r, "Spring Sky", SB.rect(0, 0, 800, 600), Color("#BCE6FF"))
	SB.add_region(r, "Meadow Ground", SB.hill(500, 455, 400, -10, 810, 480), Color("#6CB95D"))
	SB.add_region(r, "Flower Stem", SB.curved_stalk(Vector2(400, 520), Vector2(400, 260), 12, 24, 18), Color("#3E8C44"))
	for i in range(4):
		var ang := -PI * 0.5 + float(i) * (TAU / 4.0) + PI * 0.25
		SB.add_region(r, "Petal %d" % (i + 1), SB.petal(400, 240, 148, 118, ang), Color("#FFF8F0"))
	SB.add_region(r, "Golden Center", SB.circle(400, 240, 52), Color("#FFD23F"))


# LV 03: Rainbow Clouds (9 parts)
static func _lv03_rainbow_clouds(r: Array) -> void:
	SB.add_region(r, "After-Rain Sky", SB.rect(0, 0, 800, 600), Color("#B4E2FA"))
	SB.add_region(r, "Peeking Sun", SB.circle(670, 115, 62), Color("#FFE055"))
	SB.add_region(r, "Red Arc", SB.rainbow_arc(400, 485, 295, 345), Color("#F0655B"))
	SB.add_region(r, "Amber Arc", SB.rainbow_arc(400, 485, 245, 295), Color("#F7B14A"))
	SB.add_region(r, "Green Arc", SB.rainbow_arc(400, 485, 195, 245), Color("#6CC66A"))
	SB.add_region(r, "Blue Arc", SB.rainbow_arc(400, 485, 145, 195), Color("#59A5E3"))
	SB.add_region(r, "Spring Meadow", SB.hill(505, 445, 400, -10, 810, 460), Color("#69B95C"))
	SB.add_region(r, "Left Cloud", SB.cloud(145, 445, 1.45, 1.2), Color("#FFFFFF"))
	SB.add_region(r, "Right Cloud", SB.cloud(655, 445, 1.45, 1.2), Color("#FFFFFF"))


# LV 04: Rolling Pastures (10 parts)
static func _lv04_rolling_pastures(r: Array) -> void:
	SB.add_region(r, "Daylight Sky", SB.rect(0, 0, 800, 600), Color("#A6DCFA"))
	SB.add_region(r, "Midday Sun", SB.circle(135, 115, 56), Color("#FFD94E"))
	SB.add_region(r, "High Cloud", SB.cloud(485, 115, 1.25, 0.95), Color("#FFFFFF"))
	SB.add_region(r, "Distant Hill", SB.hill(325, 245, 260, -10, 810, 300), Color("#9AD47A"))
	SB.add_region(r, "Mid Pasture", SB.hill(390, 300, 610, -10, 810, 330), Color("#6FB85C"))
	SB.add_region(r, "Front Field", SB.hill(465, 395, 250, -10, 810, 380), Color("#4E9A47"))
	SB.add_region(r, "Country Path", SB.winding_ribbon(460, 365, 26, 365, 605, 130, 65, 0.8), Color("#E3C593"))
	SB.add_region(r, "Oak Trunk", SB.trunk(635, 480, 345, 36, 24), Color("#7D5236"))
	SB.add_region(r, "Oak Canopy", SB.canopy(635, 295, 96, 80, 7, 0.14), Color("#3D8442"))
	SB.add_region(r, "Meadow Rock", SB.rock(145, 520, 56, 34, 2.0), Color("#9AA7AE"))


# LV 05: Tulip Trio (11 parts)
static func _lv05_tulip_trio(r: Array) -> void:
	SB.add_region(r, "Clear Sky", SB.rect(0, 0, 800, 600), Color("#BBE6FF"))
	SB.add_region(r, "Warm Sun", SB.circle(680, 105, 56), Color("#FFE05D"))
	SB.add_region(r, "Garden Hill", SB.hill(480, 425, 400, -10, 810, 440), Color("#7AC766"))
	var xs := [210.0, 400.0, 590.0]
	var ys := [275.0, 225.0, 285.0]
	var cols := [Color("#F26B7A"), Color("#FFD147"), Color("#E67A44")]
	for i in range(3):
		SB.add_region(r, "Stem %d" % (i + 1), SB.curved_stalk(Vector2(xs[i], 515), Vector2(xs[i], ys[i] + 35), 10.0 * (i - 1), 18, 14), Color("#3C8D45"))
		SB.add_region(r, "Leaf %d" % (i + 1), SB.leaf(Vector2(xs[i], 465), Vector2(xs[i] + (78.0 if i != 2 else -78.0), 365), 46), Color("#53A852"))
	for i in range(3):
		SB.add_region(r, "Tulip %d" % (i + 1), SB.tulip_cup(xs[i], ys[i], 108, 118), cols[i])
	# Add soft background cloud for 11 -> wait count: sky(1)+sun(1)+hill(1)+3 stems+3 leaves+3 tulips = 12! Let's drop sun so it's 11!
	r.remove_at(1)


# LV 06: Red Toadstool (12 parts)
static func _lv06_red_toadstool(r: Array) -> void:
	SB.add_region(r, "Glade Sky", SB.rect(0, 0, 800, 600), Color("#CAE8D8"))
	SB.add_region(r, "Distant Bush", SB.hill(385, 315, 200, -10, 810, 320), Color("#7EB876"))
	SB.add_region(r, "Mossy Mound", SB.hill(480, 425, 410, -10, 810, 390), Color("#589E55"))
	SB.add_region(r, "Mushroom Stalk", SB.trapezoid(400, 290, 485, 92, 128), Color("#F6EAD4"))
	SB.add_region(r, "Mushroom Cap", SB.mushroom_cap(400, 305, 205, 165), Color("#DF4940"))
	SB.add_region(r, "Cap Spot 1", SB.circle(315, 225, 28), Color("#FFFDF7"))
	SB.add_region(r, "Cap Spot 2", SB.circle(415, 190, 32), Color("#FFFDF7"))
	SB.add_region(r, "Cap Spot 3", SB.circle(505, 240, 26), Color("#FFFDF7"))
	SB.add_region(r, "Cap Spot 4", SB.circle(395, 265, 22), Color("#FFFDF7"))
	SB.add_region(r, "Left Fern", SB.leaf(Vector2(210, 495), Vector2(110, 355), 62), Color("#3E8547"))
	SB.add_region(r, "Right Fern", SB.leaf(Vector2(595, 495), Vector2(695, 360), 62), Color("#3E8547"))
	SB.add_region(r, "Moss Stone", SB.rock(620, 520, 64, 38, 3.1), Color("#8D9B9F"))


# LV 07: Clover & Bee (13 parts)
static func _lv07_clover_and_bee(r: Array) -> void:
	SB.add_region(r, "Summer Sky", SB.rect(0, 0, 800, 600), Color("#C5EBFF"))
	SB.add_region(r, "Sun", SB.circle(125, 110, 52), Color("#FFE055"))
	SB.add_region(r, "Meadow Floor", SB.hill(500, 445, 400, -10, 810, 450), Color("#79C465"))
	SB.add_region(r, "Clover Stem", SB.curved_stalk(Vector2(290, 540), Vector2(290, 330), -18, 22, 16), Color("#347C3E"))
	# 4-leaf lucky clover!
	var clover_angles := [-PI * 0.78, -PI * 0.22, PI * 0.22, PI * 0.78]
	for i in range(4):
		SB.add_region(r, "Clover Leaf %d" % (i + 1), SB.petal(290, 325, 128, 102, clover_angles[i]), Color("#4DA851"))
	# Friendly bumblebee
	SB.add_region(r, "Back Wing", SB.ellipse(535, 185, 34, 54, -0.35), Color("#E8F7FF"))
	SB.add_region(r, "Front Wing", SB.ellipse(575, 190, 34, 54, 0.32), Color("#FFFFFF"))
	SB.add_region(r, "Bee Body", SB.ellipse(550, 265, 86, 56), Color("#FFD23F"))
	SB.add_region(r, "Bee Stripe 1", SB.rect(510, 214, 24, 102), Color("#332E2B"))
	SB.add_region(r, "Bee Stripe 2", SB.rect(558, 214, 24, 102), Color("#332E2B"))


# LV 08: Apple Orchard (14 parts)
static func _lv08_apple_orchard(r: Array) -> void:
	SB.add_region(r, "Crisp Sky", SB.rect(0, 0, 800, 600), Color("#AEE0FC"))
	SB.add_region(r, "Orchard Cloud", SB.cloud(175, 115, 1.15, 0.95), Color("#FFFFFF"))
	SB.add_region(r, "Sun", SB.circle(675, 105, 52), Color("#FFD94E"))
	SB.add_region(r, "Back Slope", SB.hill(385, 320, 180, -10, 810, 330), Color("#85C86A"))
	SB.add_region(r, "Orchard Hill", SB.hill(465, 395, 520, -10, 810, 380), Color("#58A651"))
	SB.add_region(r, "Apple Trunk", SB.trunk(400, 495, 295, 62, 40), Color("#7D4E32"))
	SB.add_region(r, "Outer Canopy", SB.canopy(400, 225, 185, 138, 9, 0.12), Color("#3F8F47"))
	var apples := [Vector2(300, 195), Vector2(390, 150), Vector2(495, 195), Vector2(345, 275), Vector2(465, 275)]
	for i in range(apples.size()):
		SB.add_region(r, "Red Apple %d" % (i + 1), SB.circle(apples[i].x, apples[i].y, 26), Color("#E34742"))
	SB.add_region(r, "Harvest Basket", SB.trapezoid(595, 455, 535, 118, 86), Color("#C48A4D"))
	SB.add_region(r, "Basket Apple", SB.circle(595, 448, 24), Color("#E34742"))


# LV 09: Windmill Valley (15 parts)
static func _lv09_windmill_valley(r: Array) -> void:
	SB.add_region(r, "Breezy Sky", SB.rect(0, 0, 800, 600), Color("#9FD7F7"))
	SB.add_region(r, "Morning Sun", SB.circle(130, 115, 52), Color("#FFE05A"))
	SB.add_region(r, "Drifting Cloud", SB.cloud(625, 115, 1.15, 0.9), Color("#FFFFFF"))
	SB.add_region(r, "Far Valley", SB.hill(365, 285, 200, -10, 810, 310), Color("#90CE75"))
	SB.add_region(r, "Windmill Hill", SB.hill(455, 355, 460, -10, 810, 340), Color("#5BAA53"))
	SB.add_region(r, "Meadow Path", SB.winding_ribbon(440, 455, 44, 245, 605, 120, 45, 0.6), Color("#E3C28E"))
	SB.add_region(r, "Windmill Tower", SB.trapezoid(440, 235, 465, 86, 134), Color("#F4E7D3"))
	SB.add_region(r, "Windmill Dome", SB.mushroom_cap(440, 242, 54, 48), Color("#C95A3E"))
	SB.add_region(r, "Timber Door", SB.arch_dome(440, 465, 44, 62), Color("#7D4D31"))
	SB.add_region(r, "Upper Window", SB.circle(440, 325, 18), Color("#7EC4EB"))
	# 4 Windmill sails + hub = 5 parts (total 15!)
	for i in range(4):
		var ang := PI * 0.25 + float(i) * (PI * 0.5)
		SB.add_region(r, "Sail %d" % (i + 1), SB.sun_ray(440, 248, 22, 165, ang, 0.28, 0.14), Color("#E5B567"))
	SB.add_region(r, "Sail Hub", SB.circle(440, 248, 20), Color("#63402A"))


# LV 10: Golden Sunflower (16 parts)
static func _lv10_golden_sunflower(r: Array) -> void:
	SB.add_region(r, "Summer Sky", SB.rect(0, 0, 800, 600), Color("#A6DCF9"))
	SB.add_region(r, "Hillside", SB.hill(490, 435, 400, -10, 810, 460), Color("#6BB95A"))
	SB.add_region(r, "Stalk", SB.curved_stalk(Vector2(400, 560), Vector2(400, 285), 14, 28, 22), Color("#3D8B43"))
	SB.add_region(r, "Left Leaf", SB.leaf(Vector2(394, 455), Vector2(220, 385), 78), Color("#54A952"))
	SB.add_region(r, "Right Leaf", SB.leaf(Vector2(408, 435), Vector2(580, 370), 78), Color("#54A952"))
	# 10 radiant sunflower petals + center = 11 -> total 16!
	for i in range(10):
		var ang := -PI * 0.5 + TAU * float(i) / 10.0
		var col := Color("#FFD43B") if (i % 2 == 0) else Color("#F7B32B")
		SB.add_region(r, "Sunflower Petal %d" % (i + 1), SB.petal(400, 245, 175, 64, ang), col)
	SB.add_region(r, "Seed Center", SB.circle(400, 245, 72), Color("#6B4226"))


# ===================== CHAPTER 2: WHISPERING WOODS (11-20) =====================

# LV 11: Pine Clearing (17 parts)
static func _lv11_pine_clearing(r: Array) -> void:
	SB.add_region(r, "Crisp Sky", SB.rect(0, 0, 800, 600), Color("#B4E0FA"))
	SB.add_region(r, "High Sun", SB.circle(650, 100, 48), Color("#FFE05D"))
	SB.add_region(r, "Cloud", SB.cloud(245, 110, 1.15, 0.9), Color("#FFFFFF"))
	SB.add_region(r, "Distant Ridge", SB.hill(345, 245, 420, -10, 810, 360), Color("#7FA982"))
	SB.add_region(r, "Clearing Slope", SB.hill(445, 375, 220, -10, 810, 380), Color("#63A45A"))
	SB.add_region(r, "Forest Trail", SB.winding_ribbon(410, 385, 32, 435, 605, 130, 50, 0.7), Color("#D8B888"))
	# 3 tiered evergreens (each: trunk + 2 tiers = 3 parts -> 9 parts) + 2 boulders = 17 parts!
	var pines := [
		[170.0, 455.0, 1.05, Color("#2E7342")],
		[570.0, 435.0, 0.92, Color("#256039")],
		[690.0, 490.0, 1.10, Color("#347E48")],
	]
	for i in range(pines.size()):
		var px: float = pines[i][0]
		var py: float = pines[i][1]
		var sc: float = pines[i][2]
		var pc: Color = pines[i][3]
		SB.add_region(r, "Pine Trunk %d" % (i + 1), SB.trunk(px, py + 24 * sc, py - 45 * sc, 28 * sc, 20 * sc), Color("#6B452C"))
		SB.add_region(r, "Pine Base %d" % (i + 1), SB.pine_tier(px, py - 140 * sc, 155 * sc, 112 * sc), pc)
		SB.add_region(r, "Pine Crown %d" % (i + 1), SB.pine_tier(px, py - 220 * sc, 115 * sc, 100 * sc), pc.lightened(0.12))
	SB.add_region(r, "Trail Rock 1", SB.rock(280, 520, 48, 30, 1.3), Color("#92A0A5"))
	SB.add_region(r, "Trail Rock 2", SB.rock(555, 535, 42, 26, 2.7), Color("#7B8A90"))


# LV 12: Acorn & Oak (18 parts)
static func _lv12_acorn_and_oak(r: Array) -> void:
	SB.add_region(r, "Warm Backdrop", SB.rect(0, 0, 800, 600), Color("#F6E7C8"))
	SB.add_region(r, "Soft Sun Halo", SB.circle(400, 300, 245), Color("#FBF2DC"))
	SB.add_region(r, "Oak Branch", SB.curved_stalk(Vector2(50, 170), Vector2(755, 195), -26, 36, 24), Color("#734A2E"))
	# 3 large oak leaves
	SB.add_region(r, "Left Oak Leaf", SB.oak_leaf(235, 195, 225, 118, 2.25), Color("#D87E36"))
	SB.add_region(r, "Center Oak Leaf", SB.oak_leaf(455, 185, 220, 116, 0.72), Color("#C95534"))
	SB.add_region(r, "Right Oak Leaf", SB.oak_leaf(565, 205, 195, 102, 1.48), Color("#E6A93B"))
	# Giant hero acorn hanging from center-left
	SB.add_region(r, "Acorn Stem", SB.trunk(390, 260, 180, 16, 14), Color("#633E26"))
	SB.add_region(r, "Acorn Nut", SB.ellipse(390, 385, 84, 105), Color("#B87942"))
	SB.add_region(r, "Acorn Tip", SB.diamond(390, 492, 18, 22), Color("#7D4E2B"))
	SB.add_region(r, "Acorn Cap", SB.mushroom_cap(390, 315, 102, 74), Color("#7A4E31"))
	# 4 woven cap diamonds on the acorn cap
	for i in range(4):
		var dx := 330.0 + float(i) * 40.0
		SB.add_region(r, "Cap Scale %d" % (i + 1), SB.diamond(dx, 285, 17, 17), Color("#986744"))
	# 4 autumn sparkles / berries
	var spots := [Vector2(130, 465), Vector2(215, 515), Vector2(615, 485), Vector2(690, 415)]
	for i in range(spots.size()):
		SB.add_region(r, "Autumn Berry %d" % (i + 1), SB.circle(spots[i].x, spots[i].y, 24), Color("#C7473B") if i % 2 == 0 else Color("#E8A438"))


# LV 13: Forest Stream (19 parts)
static func _lv13_forest_stream(r: Array) -> void:
	SB.add_region(r, "Woodland Sky", SB.rect(0, 0, 800, 600), Color("#B7E3FA"))
	SB.add_region(r, "Morning Mist", SB.wave_band(215, 310, 14, 1.5, 0.2, 10, 1.5, 1.1), Color("#E3F4FC"))
	SB.add_region(r, "Left Bank", SB.hill(360, 290, 140, -10, 460, 240), Color("#64AA5B"))
	SB.add_region(r, "Right Bank", SB.hill(360, 295, 660, 340, 810, 240), Color("#549A51"))
	SB.add_region(r, "Forest Creek", SB.winding_ribbon(400, 295, 48, 410, 605, 290, 58, 0.85), Color("#53A6D6"))
	# 2 Pines left, 2 Pines right (trunk + 1 canopy each = 8 parts)
	var tree_pos := [
		[110.0, 390.0, 1.0, Color("#2E7342")],
		[245.0, 355.0, 0.82, Color("#3B844B")],
		[575.0, 355.0, 0.82, Color("#3B844B")],
		[695.0, 395.0, 1.02, Color("#26633B")],
	]
	for i in range(tree_pos.size()):
		var tx: float = tree_pos[i][0]
		var ty: float = tree_pos[i][1]
		var sc: float = tree_pos[i][2]
		SB.add_region(r, "Pine Trunk %d" % (i + 1), SB.trunk(tx, ty + 18 * sc, ty - 45 * sc, 24 * sc, 18 * sc), Color("#6D472E"))
		SB.add_region(r, "Pine Tree %d" % (i + 1), SB.pine_tier(tx, ty - 195 * sc, 130 * sc, 165 * sc), tree_pos[i][3])
	# 4 Stepping stones across the creek
	var stones := [Vector2(375, 425), Vector2(445, 465), Vector2(360, 515), Vector2(465, 555)]
	for i in range(stones.size()):
		SB.add_region(r, "Stepping Stone %d" % (i + 1), SB.rock(stones[i].x, stones[i].y, 38, 22, float(i + 1)), Color("#A5B1B6"))
	# 2 Reeds/grass tufts
	SB.add_region(r, "Left Reeds", SB.grass_tuft(145, 520, 88, 95), Color("#408846"))
	SB.add_region(r, "Right Reeds", SB.grass_tuft(660, 525, 88, 95), Color("#408846"))


# LV 14: Woodland Camp (20 parts)
static func _lv14_woodland_camp(r: Array) -> void:
	SB.add_region(r, "Twilight Sky", SB.rect(0, 0, 800, 600), Color("#253966"))
	SB.add_region(r, "Crescent Moon", SB.crescent(665, 110, 48), Color("#FFE985"))
	for i in range(3):
		var sp: Vector2 = [Vector2(150, 95), Vector2(345, 78), Vector2(510, 125)][i]
		SB.add_region(r, "Evening Star %d" % (i + 1), SB.star(sp.x, sp.y, 20, 9, 5), Color("#FFF3A8"))
	SB.add_region(r, "Distant Pines Ridge", SB.hill(385, 315, 400, -10, 810, 390), Color("#2C5642"))
	SB.add_region(r, "Campsite Meadow", SB.hill(475, 415, 380, -10, 810, 420), Color("#3B7349"))
	# 2 pines framing left & right (4 parts)
	SB.add_region(r, "Left Pine Base", SB.pine_tier(115, 295, 145, 130), Color("#1E4C35"))
	SB.add_region(r, "Left Pine Top", SB.pine_tier(115, 205, 105, 105), Color("#296344"))
	SB.add_region(r, "Right Pine Base", SB.pine_tier(690, 300, 145, 130), Color("#1E4C35"))
	SB.add_region(r, "Right Pine Top", SB.pine_tier(690, 210, 105, 105), Color("#296344"))
	# Cozy A-frame Tent (4 parts)
	SB.add_region(r, "Tent Side Panel", PackedVector2Array([Vector2(305, 310), Vector2(455, 325), Vector2(495, 475), Vector2(365, 475)]), Color("#D96B43"))
	SB.add_region(r, "Tent Front Panel", PackedVector2Array([Vector2(305, 310), Vector2(385, 475), Vector2(215, 475)]), Color("#E8924C"))
	SB.add_region(r, "Tent Doorway", PackedVector2Array([Vector2(305, 365), Vector2(342, 475), Vector2(268, 475)]), Color("#F7D47A"))
	SB.add_region(r, "Tent Pennant", PackedVector2Array([Vector2(305, 270), Vector2(355, 286), Vector2(305, 304)]), Color("#F5C84C"))
	# Campfire (5 parts: 2 logs + outer flame + inner flame + fire ring stone)
	SB.add_region(r, "Firewood Left", SB.rounded_rect(510, 470, 96, 22, 8), Color("#6E442A"))
	SB.add_region(r, "Firewood Right", SB.rounded_rect(540, 488, 96, 22, 8), Color("#593520"))
	SB.add_region(r, "Campfire Outer Flame", SB.petal(575, 480, 105, 76, -PI * 0.5), Color("#F06C2E"))
	SB.add_region(r, "Campfire Core", SB.petal(575, 480, 62, 42, -PI * 0.5), Color("#FFE159"))
	SB.add_region(r, "Camp Boulder", SB.rock(225, 535, 54, 30, 4.0), Color("#7A868E"))


# LV 15: Mushroom Ring (21 parts)
static func _lv15_mushroom_ring(r: Array) -> void:
	SB.add_region(r, "Forest Backdrop", SB.rect(0, 0, 800, 600), Color("#CFE8D5"))
	SB.add_region(r, "Shaded Grove", SB.hill(355, 290, 620, -10, 810, 360), Color("#8EC289"))
	SB.add_region(r, "Mossy Floor", SB.hill(455, 405, 390, -10, 810, 430), Color("#5DA35B"))
	# 3 Mushrooms: Left (stalk, cap, 2 spots), Center Hero (stalk, gills, cap, 3 spots), Right (stalk, cap, 2 spots) = 14 parts!
	# Left Mushroom
	SB.add_region(r, "Left Stalk", SB.trapezoid(195, 380, 495, 48, 66), Color("#F5E8D0"))
	SB.add_region(r, "Left Cap", SB.mushroom_cap(195, 390, 96, 78), Color("#E38C3B"))
	SB.add_region(r, "Left Spot 1", SB.circle(160, 350, 16), Color("#FFF7E4"))
	SB.add_region(r, "Left Spot 2", SB.circle(230, 355, 16), Color("#FFF7E4"))
	# Center Hero Mushroom
	SB.add_region(r, "Center Stalk", SB.trapezoid(400, 295, 485, 78, 106), Color("#F7EDD9"))
	SB.add_region(r, "Center Gills", SB.ellipse(400, 308, 126, 26), Color("#E3CAA4"))
	SB.add_region(r, "Center Cap", SB.mushroom_cap(400, 305, 152, 124), Color("#D84A42"))
	SB.add_region(r, "Center Spot 1", SB.circle(330, 240, 22), Color("#FFFFFF"))
	SB.add_region(r, "Center Spot 2", SB.circle(408, 212, 24), Color("#FFFFFF"))
	SB.add_region(r, "Center Spot 3", SB.circle(475, 252, 20), Color("#FFFFFF"))
	# Right Mushroom
	SB.add_region(r, "Right Stalk", SB.trapezoid(605, 365, 495, 52, 72), Color("#F5E8D0"))
	SB.add_region(r, "Right Cap", SB.mushroom_cap(605, 378, 102, 82), Color("#9B6AB8"))
	SB.add_region(r, "Right Spot 1", SB.circle(572, 336, 17), Color("#F5EBFF"))
	SB.add_region(r, "Right Spot 2", SB.circle(642, 342, 16), Color("#F5EBFF"))
	# 4 Glow fireflies + ferns
	SB.add_region(r, "Left Fern", SB.leaf(Vector2(105, 515), Vector2(45, 375), 54), Color("#3B8145"))
	SB.add_region(r, "Right Fern", SB.leaf(Vector2(705, 515), Vector2(760, 385), 54), Color("#3B8145"))
	SB.add_region(r, "Firefly 1", SB.circle(285, 155, 18), Color("#FFF18A"))
	SB.add_region(r, "Firefly 2", SB.circle(550, 145, 18), Color("#FFF18A"))


# LV 16: Birch Grove (22 parts)
static func _lv16_birch_grove(r: Array) -> void:
	SB.add_region(r, "Autumn Sky", SB.rect(0, 0, 800, 600), Color("#C6E4FA"))
	SB.add_region(r, "Distant Golden Ridge", SB.hill(360, 280, 410, -10, 810, 380), Color("#E8B954"))
	SB.add_region(r, "Grove Floor", SB.hill(455, 395, 350, -10, 810, 430), Color("#7CB358"))
	SB.add_region(r, "Leaf Path", SB.winding_ribbon(425, 405, 34, 380, 605, 150, 55, 0.7), Color("#D89F59"))
	# 4 golden canopy clouds behind trunks
	var can_pos := [[145.0, 150.0, Color("#F2C14E")], [335.0, 125.0, Color("#E89B3C")], [545.0, 135.0, Color("#F2C14E")], [695.0, 160.0, Color("#D97A36")]]
	for i in range(4):
		SB.add_region(r, "Birch Foliage %d" % (i + 1), SB.canopy(can_pos[i][0], can_pos[i][1], 115, 86, 7, 0.12), can_pos[i][2])
	# 4 white birch trunks + 2 bark markings each = 12 parts
	var trunks := [130.0, 315.0, 535.0, 675.0]
	for i in range(4):
		var tx: float = trunks[i]
		SB.add_region(r, "Birch Trunk %d" % (i + 1), SB.trunk(tx, 520, 165, 44, 34), Color("#F6F5F0"))
		SB.add_region(r, "Bark Mark %dA" % (i + 1), SB.rounded_rect(tx - 16, 285 + (i % 2) * 28, 22, 14, 5), Color("#4A4F52"))
		SB.add_region(r, "Bark Mark %dB" % (i + 1), SB.rounded_rect(tx - 4, 395 - (i % 2) * 22, 22, 14, 5), Color("#4A4F52"))
	# 2 Fallen leaves in foreground
	SB.add_region(r, "Fallen Leaf 1", SB.leaf(Vector2(215, 540), Vector2(285, 505), 34), Color("#E68E35"))
	SB.add_region(r, "Fallen Leaf 2", SB.leaf(Vector2(560, 540), Vector2(630, 510), 34), Color("#D45B3B"))


# LV 17: Midnight Owl (23 parts)
static func _lv17_midnight_owl(r: Array) -> void:
	SB.add_region(r, "Midnight Sky", SB.rect(0, 0, 800, 600), Color("#1E3159"))
	SB.add_region(r, "Full Moon", SB.circle(165, 145, 82), Color("#FFF2B2"))
	for i in range(3):
		var sp: Vector2 = [Vector2(540, 85), Vector2(675, 130), Vector2(360, 75)][i]
		SB.add_region(r, "Night Star %d" % (i + 1), SB.star(sp.x, sp.y, 20, 9, 5), Color("#FFE88A"))
	# Oak branch + 4 leaves (5 parts)
	SB.add_region(r, "Perch Branch", SB.curved_stalk(Vector2(-10, 475), Vector2(810, 445), -18, 44, 30), Color("#6E462C"))
	SB.add_region(r, "Branch Leaf 1", SB.leaf(Vector2(140, 468), Vector2(75, 385), 48), Color("#3C7E48"))
	SB.add_region(r, "Branch Leaf 2", SB.leaf(Vector2(220, 465), Vector2(180, 545), 46), Color("#4E9454"))
	SB.add_region(r, "Branch Leaf 3", SB.leaf(Vector2(615, 452), Vector2(685, 375), 48), Color("#3C7E48"))
	SB.add_region(r, "Branch Leaf 4", SB.leaf(Vector2(665, 452), Vector2(735, 525), 46), Color("#4E9454"))
	# Detailed Stylized Owl (13 parts)
	SB.add_region(r, "Owl Tail", SB.trapezoid(400, 445, 545, 76, 108), Color("#7D583E"))
	SB.add_region(r, "Left Ear Tuft", PackedVector2Array([Vector2(315, 225), Vector2(290, 145), Vector2(365, 195)]), Color("#8A5F42"))
	SB.add_region(r, "Right Ear Tuft", PackedVector2Array([Vector2(485, 225), Vector2(510, 145), Vector2(435, 195)]), Color("#8A5F42"))
	SB.add_region(r, "Owl Body", SB.ellipse(400, 335, 118, 142), Color("#9E714F"))
	SB.add_region(r, "Left Wing", SB.ellipse(295, 355, 44, 98, 0.16), Color("#7B5439"))
	SB.add_region(r, "Right Wing", SB.ellipse(505, 355, 44, 98, -0.16), Color("#7B5439"))
	SB.add_region(r, "Owl Belly", SB.ellipse(400, 378, 76, 82), Color("#EEDDC2"))
	SB.add_region(r, "Left Facial Disc", SB.circle(355, 250, 44), Color("#E3CFAF"))
	SB.add_region(r, "Right Facial Disc", SB.circle(445, 250, 44), Color("#E3CFAF"))
	SB.add_region(r, "Left Eye", SB.circle(355, 250, 22), Color("#FFCB3C"))
	SB.add_region(r, "Right Eye", SB.circle(445, 250, 22), Color("#FFCB3C"))
	SB.add_region(r, "Owl Beak", SB.diamond(400, 278, 18, 24), Color("#E6922E"))
	SB.add_region(r, "Belly Feather", SB.diamond(400, 375, 28, 22), Color("#C29A70"))


# LV 18: Covered Bridge (24 parts)
static func _lv18_covered_bridge(r: Array) -> void:
	SB.add_region(r, "Autumn Sky", SB.rect(0, 0, 800, 600), Color("#B3DDF8"))
	SB.add_region(r, "Sun", SB.circle(675, 95, 46), Color("#FFE05A"))
	SB.add_region(r, "Far Mountain L", SB.mountain(-40, 420, 180, 155, 390), Color("#7A98B0"))
	SB.add_region(r, "Far Mountain R", SB.mountain(360, 840, 610, 170, 390), Color("#6A87A0"))
	SB.add_region(r, "Left Autumn Canopy", SB.canopy(120, 265, 115, 88, 7, 0.12), Color("#D8633A"))
	SB.add_region(r, "Right Autumn Canopy", SB.canopy(685, 260, 115, 88, 7, 0.12), Color("#E59B3A"))
	SB.add_region(r, "Left Riverbank", SB.hill(415, 355, 115, -10, 400, 220), Color("#6AA857"))
	SB.add_region(r, "Right Riverbank", SB.hill(415, 355, 685, 400, 810, 220), Color("#5E9A4E"))
	SB.add_region(r, "Creek Water", SB.winding_ribbon(400, 355, 130, 400, 605, 390, 25, 0.6), Color("#4E9ED1"))
	# 3 Water ripples
	SB.add_region(r, "Water Ripple 1", SB.ellipse(365, 485, 48, 12), Color("#AEE0FA"))
	SB.add_region(r, "Water Ripple 2", SB.ellipse(455, 525, 56, 13), Color("#AEE0FA"))
	SB.add_region(r, "Water Ripple 3", SB.ellipse(375, 565, 44, 12), Color("#AEE0FA"))
	# Stone abutments
	SB.add_region(r, "Left Stone Pier", SB.trapezoid(225, 380, 465, 76, 98), Color("#909BA1"))
	SB.add_region(r, "Right Stone Pier", SB.trapezoid(575, 380, 465, 76, 98), Color("#909BA1"))
	# Covered bridge timber structure
	SB.add_region(r, "Bridge Deck", SB.rect(175, 370, 450, 24), Color("#7D5236"))
	SB.add_region(r, "Bridge Side Wall", SB.rect(200, 265, 400, 108), Color("#B84738"))
	SB.add_region(r, "Bridge Roof", SB.trapezoid(400, 200, 270, 365, 440), Color("#565E66"))
	SB.add_region(r, "Bridge Portal", SB.arch_dome(245, 372, 62, 82), Color("#3D2B24"))
	# 4 Bridge windows
	for i in range(4):
		SB.add_region(r, "Bridge Window %d" % (i + 1), SB.rect(315 + float(i) * 68, 295, 42, 42), Color("#F6DF9C"))
	# 2 Foreground boulders
	SB.add_region(r, "Bank Rock 1", SB.rock(115, 525, 58, 34, 1.5), Color("#8B989E"))
	SB.add_region(r, "Bank Rock 2", SB.rock(690, 530, 58, 34, 2.5), Color("#8B989E"))


# LV 19: Stag in the Glade (25 parts)
static func _lv19_stag_in_glade(r: Array) -> void:
	SB.add_region(r, "Dawn Upper Sky", SB.rect(0, 0, 800, 220), Color("#F7C299"))
	SB.add_region(r, "Dawn Lower Sky", SB.rect(0, 210, 800, 390), Color("#FCE3B8"))
	SB.add_region(r, "Rising Sun", SB.circle(400, 265, 86), Color("#FFF094"))
	SB.add_region(r, "Mist Band 1", SB.wave_band(265, 330, 12, 1.5, 0.2, 10, 1.5, 1.0), Color("#E3EFE7"))
	SB.add_region(r, "Far Pine Line", SB.hill(380, 315, 180, -10, 810, 350), Color("#658C75"))
	SB.add_region(r, "Glade Meadow", SB.hill(465, 405, 580, -10, 810, 410), Color("#5B9858"))
	# Framing pines (4 parts)
	SB.add_region(r, "Left Pine 1", SB.pine_tier(95, 175, 130, 180), Color("#2C5E42"))
	SB.add_region(r, "Left Pine 2", SB.pine_tier(185, 235, 105, 145), Color("#3B7351"))
	SB.add_region(r, "Right Pine 1", SB.pine_tier(705, 175, 130, 180), Color("#2C5E42"))
	SB.add_region(r, "Right Pine 2", SB.pine_tier(615, 235, 105, 145), Color("#3B7351"))
	# Stylized Stag (11 parts)
	SB.add_region(r, "Back Leg L", SB.trunk(342, 505, 405, 18, 22), Color("#85573A"))
	SB.add_region(r, "Back Leg R", SB.trunk(375, 512, 410, 18, 22), Color("#9C6947"))
	SB.add_region(r, "Front Leg L", SB.trunk(448, 512, 405, 18, 22), Color("#85573A"))
	SB.add_region(r, "Front Leg R", SB.trunk(475, 505, 405, 18, 22), Color("#9C6947"))
	SB.add_region(r, "Stag Body", SB.ellipse(405, 392, 86, 44), Color("#B37A50"))
	SB.add_region(r, "Stag Tail", SB.petal(322, 378, 42, 24, -2.55), Color("#F4E8D6"))
	SB.add_region(r, "Stag Neck", SB.trunk(472, 395, 295, 46, 32, 16), Color("#A56E47"))
	SB.add_region(r, "Stag Chest", SB.ellipse(458, 388, 34, 32), Color("#E3CFAF"))
	SB.add_region(r, "Stag Head", SB.ellipse(505, 286, 36, 24, 0.15), Color("#B37A50"))
	SB.add_region(r, "Left Antler", SB.curved_stalk(Vector2(486, 268), Vector2(448, 172), -24, 14, 9), Color("#DFC9A4"))
	SB.add_region(r, "Right Antler", SB.curved_stalk(Vector2(506, 268), Vector2(548, 172), 24, 14, 9), Color("#DFC9A4"))
	# 4 Meadow wildflowers
	var fl := [Vector2(170, 520), Vector2(250, 540), Vector2(595, 535), Vector2(675, 515)]
	for i in range(4):
		SB.add_region(r, "Glade Blossom %d" % (i + 1), SB.circle(fl[i].x, fl[i].y, 20), Color("#FFD24C") if i % 2 == 0 else Color("#F2889B"))


# LV 20: Maple Canopy (26 parts)
static func _lv20_maple_canopy(r: Array) -> void:
	SB.add_region(r, "Golden Sky", SB.rect(0, 0, 800, 600), Color("#A8D8F8"))
	# 4 Radiant sunbeams from top-center
	for i in range(4):
		var ang := 0.55 + float(i) * 0.68
		SB.add_region(r, "Sunbeam %d" % (i + 1), SB.sun_ray(400, 70, 55, 520, ang, 0.14, 0.12), Color("#FCEBA6"))
	SB.add_region(r, "Canopy Sun", SB.circle(400, 70, 54), Color("#FFE05A"))
	SB.add_region(r, "Autumn Hill L", SB.hill(455, 385, 190, -10, 810, 320), Color("#D69244"))
	SB.add_region(r, "Autumn Hill R", SB.hill(495, 425, 620, -10, 810, 340), Color("#BD7438"))
	SB.add_region(r, "Winding Brook", SB.winding_ribbon(400, 420, 38, 400, 605, 165, 42, 0.7), Color("#58A7D8"))
	# 2 Framing maple branches
	SB.add_region(r, "Left Maple Branch", SB.curved_stalk(Vector2(-10, 120), Vector2(285, 255), -20, 30, 14), Color("#6C442B"))
	SB.add_region(r, "Right Maple Branch", SB.curved_stalk(Vector2(810, 120), Vector2(515, 255), 20, 30, 14), Color("#6C442B"))
	# 9 crisp Maple Leaves across the canopy & drifting down
	var leaves := [
		[115.0, 165.0, 0.92, -0.35, Color("#D6453A")],
		[245.0, 235.0, 0.85, 0.25, Color("#E87B32")],
		[170.0, 330.0, 0.78, -0.20, Color("#F0B43A")],
		[685.0, 165.0, 0.92, 0.35, Color("#D6453A")],
		[555.0, 235.0, 0.85, -0.25, Color("#E87B32")],
		[630.0, 330.0, 0.78, 0.20, Color("#F0B43A")],
		[395.0, 255.0, 0.86, 0.12, Color("#C93C38")],
		[285.0, 445.0, 0.65, -0.55, Color("#E68A35")],
		[525.0, 455.0, 0.65, 0.45, Color("#D9533B")],
	]
	for i in range(leaves.size()):
		SB.add_region(r, "Maple Leaf %d" % (i + 1), SB.maple_leaf(leaves[i][0], leaves[i][1], leaves[i][2], leaves[i][3]), leaves[i][4])
	# 6 Foreground acorns & stepping pebbles
	var pebbles := [Vector2(125, 535), Vector2(210, 550), Vector2(360, 540), Vector2(455, 520), Vector2(595, 545), Vector2(685, 530)]
	for i in range(pebbles.size()):
		SB.add_region(r, "Autumn Pebble %d" % (i + 1), SB.rock(pebbles[i].x, pebbles[i].y, 32, 20, float(i + 2)), Color("#9BA5AA") if i % 2 == 0 else Color("#8C5E3C"))
