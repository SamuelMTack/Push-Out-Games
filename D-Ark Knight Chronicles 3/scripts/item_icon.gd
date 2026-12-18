class_name ItemIcon
extends Control
## Crisp 4K procedural vector item icon renderer for Vault, Armory, Recipes, Chests & Market.

var item_id: String = ""
var icon_size: float = 34.0


func _ready() -> void:
	custom_minimum_size = Vector2(icon_size, icon_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_item_id: String, p_size: float = 34.0) -> void:
	item_id = p_item_id
	icon_size = p_size
	custom_minimum_size = Vector2(p_size, p_size)
	queue_redraw()


func _draw() -> void:
	var s: float = minf(size.x, size.y)
	if s <= 4.0:
		return
	var item: Dictionary = GameData.get_item(item_id)
	var col: Color = item.get("color", UiTheme.ACCENT_GOLD)
	var cat: String = String(item.get("cat", "resource"))
	var slot: String = String(item.get("slot", ""))

	# Framed obsidian tile background
	draw_rect(Rect2(1.0, 1.0, s - 2.0, s - 2.0), Color(0.08, 0.07, 0.13, 0.95), true)
	draw_rect(Rect2(1.0, 1.0, s - 2.0, s - 2.0), col.darkened(0.35), false, 1.5)
	var c := Vector2(s * 0.5, s * 0.5)
	var r: float = s * 0.34

	if cat == "chest":
		# Ornate Treasure Chest
		draw_rect(Rect2(c.x - r, c.y - r * 0.65, r * 2.0, r * 1.4), col.darkened(0.28), true)
		draw_rect(Rect2(c.x - r, c.y - r * 0.65, r * 2.0, r * 0.55), col, true)
		draw_rect(Rect2(c.x - r, c.y - r * 0.65, r * 2.0, r * 1.4), UiTheme.ACCENT_GOLD, false, 1.6)
		draw_rect(Rect2(c.x - r * 0.22, c.y - r * 0.22, r * 0.44, r * 0.52), UiTheme.ACCENT_GOLD, true)
		return

	if cat == "potion":
		# Glowing Tonic Flask
		draw_circle(c + Vector2(0, r * 0.22), r * 0.72, col.darkened(0.2))
		draw_circle(c + Vector2(0, r * 0.25), r * 0.54, col)
		draw_rect(Rect2(c.x - r * 0.22, c.y - r * 0.92, r * 0.44, r * 0.62), Color("#DCE8F5"), true)
		draw_rect(Rect2(c.x - r * 0.32, c.y - r * 0.98, r * 0.64, r * 0.20), Color("#B8894B"), true)
		draw_circle(c + Vector2(-r * 0.2, r * 0.08), r * 0.16, Color(1, 1, 1, 0.65))
		return

	if cat == "food":
		# Warm Cooked Ration Platter
		draw_circle(c + Vector2(0, r * 0.12), r * 0.82, Color("#4A3B32"))
		draw_circle(c + Vector2(0, r * 0.08), r * 0.64, col)
		draw_circle(c + Vector2(-r * 0.2, -r * 0.05), r * 0.22, col.lightened(0.28))
		draw_line(c + Vector2(-r * 0.3, -r * 0.7), c + Vector2(-r * 0.2, -r * 0.95), Color(1, 1, 1, 0.55), 1.4, true)
		draw_line(c + Vector2(r * 0.2, -r * 0.68), c + Vector2(r * 0.3, -r * 0.92), Color(1, 1, 1, 0.55), 1.4, true)
		return

	if cat == "equipment":
		match slot:
			"blade":
				draw_line(c + Vector2(-r * 0.78, r * 0.78), c + Vector2(r * 0.82, -r * 0.82), col, 4.2, true)
				draw_line(c + Vector2(-r * 0.78, r * 0.78), c + Vector2(r * 0.82, -r * 0.82), Color(1, 1, 1, 0.5), 1.4, true)
				draw_line(c + Vector2(-r * 0.65, r * 0.15), c + Vector2(-r * 0.15, r * 0.65), UiTheme.ACCENT_GOLD, 3.0, true)
			"bastion":
				var sh := PackedVector2Array([
					c + Vector2(-r * 0.75, -r * 0.78),
					c + Vector2(r * 0.75, -r * 0.78),
					c + Vector2(r * 0.68, r * 0.22),
					c + Vector2(0.0, r * 0.92),
					c + Vector2(-r * 0.68, r * 0.22),
				])
				draw_colored_polygon(sh, col)
				draw_polyline(sh, UiTheme.ACCENT_GOLD, 1.6, true)
			"helm":
				draw_circle(c + Vector2(0, -r * 0.12), r * 0.75, col)
				draw_rect(Rect2(c.x - r * 0.72, c.y - r * 0.12, r * 1.44, r * 0.85), col, true)
				draw_rect(Rect2(c.x - r * 0.50, c.y - r * 0.10, r * 1.0, r * 0.24), Color("#0C1018"), true)
				draw_circle(c + Vector2(-r * 0.20, r * 0.02), r * 0.12, UiTheme.ACCENT_CYAN)
				draw_circle(c + Vector2(r * 0.20, r * 0.02), r * 0.12, UiTheme.ACCENT_CYAN)
			"cuirass":
				var arm := PackedVector2Array([
					c + Vector2(-r * 0.85, -r * 0.68),
					c + Vector2(r * 0.85, -r * 0.68),
					c + Vector2(r * 0.62, r * 0.82),
					c + Vector2(-r * 0.62, r * 0.82),
				])
				draw_colored_polygon(arm, col)
				draw_line(c + Vector2(0, -r * 0.65), c + Vector2(0, r * 0.80), col.darkened(0.35), 2.0, true)
			"signet":
				draw_arc(c + Vector2(0, r * 0.12), r * 0.62, 0.0, TAU, 24, UiTheme.ACCENT_GOLD, 3.0, true)
				draw_circle(c + Vector2(0, -r * 0.48), r * 0.34, col)
			"medallion":
				draw_arc(c + Vector2(0, -r * 0.35), r * 0.52, PI * 0.15, PI * 0.85, 16, UiTheme.ACCENT_GOLD, 1.8, true)
				var gem := PackedVector2Array([c + Vector2(0, -r * 0.22), c + Vector2(r * 0.55, r * 0.32), c + Vector2(0, r * 0.88), c + Vector2(-r * 0.55, r * 0.32)])
				draw_colored_polygon(gem, col)
				draw_polyline(gem, Color.WHITE, 1.4, true)
			"glyph":
				# Glowing [D] Keycap Glyph!
				draw_rect(Rect2(c.x - r * 0.82, c.y - r * 0.82, r * 1.64, r * 1.64), col.darkened(0.55), true)
				draw_rect(Rect2(c.x - r * 0.82, c.y - r * 0.82, r * 1.64, r * 1.64), col, false, 2.0)
				var f: Font = ThemeDB.fallback_font
				var fs: int = maxi(12, int(s * 0.46))
				var tsz: Vector2 = f.get_string_size("D", HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
				draw_string(f, Vector2(c.x - tsz.x * 0.5, c.y + tsz.y * 0.26), "D", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lightened(0.2))
			_:
				draw_circle(c, r * 0.72, col)
		return

	# Materials & Spoils
	if item_id.ends_with("_timber"):
		draw_rect(Rect2(c.x - r * 0.85, c.y - r * 0.38, r * 1.7, r * 0.76), col, true)
		draw_circle(c + Vector2(r * 0.72, 0), r * 0.38, col.lightened(0.22))
	elif item_id.ends_with("_ingot"):
		var bar := PackedVector2Array([
			c + Vector2(-r * 0.88, r * 0.45),
			c + Vector2(-r * 0.55, -r * 0.45),
			c + Vector2(r * 0.55, -r * 0.45),
			c + Vector2(r * 0.88, r * 0.45),
		])
		draw_colored_polygon(bar, col)
		draw_line(c + Vector2(-r * 0.45, -r * 0.25), c + Vector2(r * 0.45, -r * 0.25), Color(1, 1, 1, 0.55), 2.0, true)
	elif item_id.ends_with("_crystal") or item_id.ends_with("_shard"):
		var cr := PackedVector2Array([c + Vector2(0, -r * 0.88), c + Vector2(r * 0.65, 0), c + Vector2(0, r * 0.88), c + Vector2(-r * 0.65, 0)])
		draw_colored_polygon(cr, col)
		draw_polyline(cr, Color(1, 1, 1, 0.7), 1.4, true)
	elif item_id.begins_with("raw_"):
		draw_circle(c + Vector2(-r * 0.1, 0), r * 0.58, col)
		var tail := PackedVector2Array([c + Vector2(r * 0.35, 0), c + Vector2(r * 0.88, -r * 0.48), c + Vector2(r * 0.88, r * 0.48)])
		draw_colored_polygon(tail, col.darkened(0.15))
		draw_circle(c + Vector2(-r * 0.36, -r * 0.12), r * 0.14, Color("#10141C"))
	else:
		# Ore chunk / essence orb
		var rock := PackedVector2Array([c + Vector2(-r * 0.8, r * 0.4), c + Vector2(-r * 0.5, -r * 0.65), c + Vector2(r * 0.45, -r * 0.72), c + Vector2(r * 0.82, r * 0.25), c + Vector2(0, r * 0.78)])
		draw_colored_polygon(rock, Color("#3A354A"))
		draw_circle(c + Vector2(-r * 0.15, -r * 0.10), r * 0.34, col)
		draw_circle(c + Vector2(r * 0.28, r * 0.18), r * 0.24, col.lightened(0.2))
