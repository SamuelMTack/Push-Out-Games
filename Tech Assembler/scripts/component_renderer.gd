class_name ComponentRenderer
extends RefCounted


static func draw_rounded_box(
	canvas: CanvasItem,
	rect: Rect2,
	fill: Color,
	border: Color = Color.TRANSPARENT,
	radius: float = 10.0,
	border_w: float = 2.0
) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	if border.a > 0.01 and border_w > 0.0:
		sb.border_color = border
		sb.set_border_width_all(int(ceilf(border_w)))
	var r := int(clampf(radius, 0.0, minf(rect.size.x, rect.size.y) * 0.48))
	sb.set_corner_radius_all(r)
	canvas.draw_style_box(sb, rect)


static func draw_chassis(canvas: CanvasItem, device: Dictionary, origin: Vector2, time_s: float, powered: bool = false) -> void:
	var sz: Vector2 = device["chassis_size"]
	var rect := Rect2(origin, sz)
	var style: String = str(device["chassis_style"])
	var shell: Color = device["shell_color"]
	var trim: Color = device["trim_color"]
	var accent: Color = device["accent_color"]

	# Drop shadow onto ESD workbench mat
	draw_rounded_box(canvas, Rect2(origin + Vector2(8, 12), sz), Color(0.0, 0.0, 0.0, 0.42), Color.TRANSPARENT, 22.0, 0.0)

	match style:
		"brick_phone":
			# Stub antenna top right
			draw_rounded_box(canvas, Rect2(origin + Vector2(sz.x - 56, -24), Vector2(22, 34)), shell.darkened(0.22), trim.darkened(0.35), 8.0, 2.0)
			# Outer curved shell
			draw_rounded_box(canvas, rect, shell, trim, 34.0, 4.0)
			# Inner faceplate inset
			draw_rounded_box(canvas, rect.grow(-14.0), shell.darkened(0.28), Color(0.10, 0.14, 0.20, 0.8), 24.0, 2.0)
			# Side grip ridges
			for i in range(4):
				var ry := origin.y + 165.0 + float(i) * 18.0
				canvas.draw_line(Vector2(origin.x + 3, ry), Vector2(origin.x + 10, ry), trim * Color(1, 1, 1, 0.4), 2.5)
				canvas.draw_line(Vector2(origin.x + sz.x - 10, ry), Vector2(origin.x + sz.x - 3, ry), trim * Color(1, 1, 1, 0.4), 2.5)

		"gameboy":
			# Classic DMG shell with grooves
			draw_rounded_box(canvas, rect, shell, shell.darkened(0.30), 22.0, 4.0)
			# Top horizontal moldings
			canvas.draw_line(origin + Vector2(8, 34), origin + Vector2(sz.x - 8, 34), shell.darkened(0.26), 2.5)
			canvas.draw_line(origin + Vector2(46, 4), origin + Vector2(46, 34), shell.darkened(0.26), 2.5)
			canvas.draw_line(origin + Vector2(sz.x - 46, 4), origin + Vector2(sz.x - 46, 34), shell.darkened(0.26), 2.5)
			# Inner chassis cavity
			draw_rounded_box(canvas, Rect2(origin + Vector2(18, 42), sz - Vector2(36, 58)), shell.darkened(0.18), trim, 14.0, 2.0)
			# Battery LED on left bezel
			var led_col := Color(1.0, 0.22, 0.20, 1.0) if powered else Color(0.32, 0.10, 0.10, 1.0)
			canvas.draw_circle(origin + Vector2(30, 128), 5.0, led_col)
			if powered:
				canvas.draw_circle(origin + Vector2(30, 128), 10.0, Color(1.0, 0.25, 0.20, 0.25 + 0.12 * sin(time_s * 6.0)))

		"flip_phone":
			# Upper clamshell lid
			var top_rect := Rect2(origin, Vector2(sz.x, 224))
			var bot_rect := Rect2(origin + Vector2(0, 260), Vector2(sz.x, sz.y - 260))
			draw_rounded_box(canvas, top_rect, shell, trim, 24.0, 3.0)
			draw_rounded_box(canvas, bot_rect, shell, trim, 24.0, 3.0)
			# Inner recessed cavities
			draw_rounded_box(canvas, top_rect.grow(-14.0), shell.darkened(0.32), Color(0.12, 0.14, 0.18, 0.8), 16.0, 2.0)
			draw_rounded_box(canvas, bot_rect.grow(-14.0), shell.darkened(0.32), Color(0.12, 0.14, 0.18, 0.8), 16.0, 2.0)
			# Metallic barrel hinge knuckles
			var hinge_rect := Rect2(origin + Vector2(14, 220), Vector2(sz.x - 28, 44))
			draw_rounded_box(canvas, hinge_rect, Color(0.45, 0.48, 0.55, 1.0), trim, 10.0, 2.0)
			draw_rounded_box(canvas, Rect2(origin + Vector2(78, 218), Vector2(sz.x - 156, 48)), Color(0.18, 0.20, 0.24, 1.0), Color(0.55, 0.60, 0.68, 0.6), 6.0, 1.5)

		"smartphone":
			# Titanium side buttons
			draw_rounded_box(canvas, Rect2(origin + Vector2(-5, 105), Vector2(6, 36)), trim, Color.TRANSPARENT, 3.0, 0.0)
			draw_rounded_box(canvas, Rect2(origin + Vector2(-5, 152), Vector2(6, 36)), trim, Color.TRANSPARENT, 3.0, 0.0)
			draw_rounded_box(canvas, Rect2(origin + Vector2(sz.x - 1, 128), Vector2(6, 52)), trim, Color.TRANSPARENT, 3.0, 0.0)
			# Outer titanium frame
			draw_rounded_box(canvas, rect, shell, trim, 34.0, 4.0)
			# Machined interior bay frame
			draw_rounded_box(canvas, rect.grow(-12.0), Color(0.06, 0.075, 0.10, 1.0), Color(0.28, 0.34, 0.42, 0.65), 24.0, 1.5)

		"pocket_sp":
			# Ergonomic wide cobalt shell
			draw_rounded_box(canvas, rect, shell, trim, 28.0, 4.0)
			draw_rounded_box(canvas, rect.grow(-12.0), shell.darkened(0.32), Color(0.25, 0.38, 0.68, 0.7), 18.0, 2.0)
			# Power LED top-right
			var sp_led := Color(0.24, 1.0, 0.56, 1.0) if powered else Color(0.14, 0.28, 0.20, 1.0)
			canvas.draw_circle(origin + Vector2(sz.x - 24, 30), 4.5, sp_led)

		"laptop":
			# Brushed aluminum unibody deck
			draw_rounded_box(canvas, rect, shell, shell.lightened(0.22), 18.0, 3.0)
			# Rear hinge exhaust vents
			for v_i in range(14):
				var vx := origin.x + 68.0 + float(v_i) * 29.0
				canvas.draw_rect(Rect2(Vector2(vx, origin.y + 4), Vector2(18, 6)), Color(0.12, 0.14, 0.18, 0.9), true)
			# Machined dark anodized interior tray
			draw_rounded_box(canvas, rect.grow(-14.0), Color(0.12, 0.14, 0.18, 1.0), Color(0.35, 0.40, 0.46, 0.7), 10.0, 2.0)
			# Subtle corner rubber foot / screw standoffs
			for corner in [Vector2(18, 18), Vector2(sz.x - 18, 18), Vector2(18, sz.y - 18), Vector2(sz.x - 18, sz.y - 18)]:
				canvas.draw_circle(origin + corner, 5.0, Color(0.74, 0.78, 0.84, 0.7))
				canvas.draw_circle(origin + corner, 2.2, Color(0.16, 0.18, 0.22, 1.0))
		_:
			draw_rounded_box(canvas, rect, shell, trim, 18.0, 3.0)

	# Subtle powered outer aura
	if powered:
		var pulse := 0.22 + 0.10 * sin(time_s * 4.5)
		draw_rounded_box(canvas, rect.grow(4.0), Color.TRANSPARENT, accent * Color(1, 1, 1, pulse), 26.0, 3.0)


static func draw_bay(
	canvas: CanvasItem,
	font: Font,
	comp: Dictionary,
	chassis_origin: Vector2,
	can_place: bool,
	is_highlighted: bool,
	xray_mode: bool,
	show_orient_jig: bool,
	time_s: float
) -> void:
	var r: Rect2 = comp["rect"]
	var world_r := Rect2(chassis_origin + r.position, r.size)
	var layer: int = int(comp.get("layer", 0))

	var bg := Color(0.05, 0.08, 0.11, 0.76) if can_place else Color(0.04, 0.05, 0.07, 0.48)
	var border := Color(0.24, 0.56, 0.62, 0.55) if can_place else Color(0.35, 0.24, 0.24, 0.32)
	var bw := 1.5

	if is_highlighted:
		var pulse := 0.75 + 0.25 * sin(time_s * 7.5)
		bg = Color(0.12, 0.34, 0.36, 0.52)
		border = Color(0.25, 0.96, 0.82, pulse)
		bw = 2.5
	elif xray_mode and can_place:
		border = Color(0.32, 0.85, 0.96, 0.75)

	draw_rounded_box(canvas, world_r, bg, border, 7.0, bw)

	# Gold standoff screw holes in corners
	var inset := 7.0
	for c_pt in [
		world_r.position + Vector2(inset, inset),
		world_r.position + Vector2(world_r.size.x - inset, inset),
		world_r.position + Vector2(inset, world_r.size.y - inset),
		world_r.position + Vector2(world_r.size.x - inset, world_r.size.y - inset),
	]:
		canvas.draw_circle(c_pt, 2.8, Color(0.75, 0.62, 0.28, 0.65 if can_place else 0.25))
		canvas.draw_circle(c_pt, 1.3, Color(0.04, 0.06, 0.08, 0.95))

	# Orientation key notch on TOP edge of bay (matches gold connector tab on 0-deg component!)
	var notch_w := clampf(world_r.size.x * 0.28, 16.0, 44.0)
	var notch_rect := Rect2(
		Vector2(world_r.position.x + (world_r.size.x - notch_w) * 0.5, world_r.position.y + 1.0),
		Vector2(notch_w, 5.0)
	)
	canvas.draw_rect(notch_rect, Color(0.88, 0.72, 0.28, 0.80 if can_place else 0.28), true)

	# Orientation Jig upgrade arrow
	if show_orient_jig and is_highlighted:
		var cx := world_r.position.x + world_r.size.x * 0.5
		var cy := world_r.position.y + 18.0
		var tri := PackedVector2Array([Vector2(cx, cy - 8), Vector2(cx - 7, cy + 4), Vector2(cx + 7, cy + 4)])
		canvas.draw_colored_polygon(tri, Color(0.28, 0.96, 0.82, 0.95))

	# Bay label (always subtle on X-Ray or Highlight, or lock hint if waiting on dependency)
	if xray_mode or is_highlighted:
		var label_txt: String = str(comp["name"])
		if not can_place:
			label_txt = "LOCKED (L%d)" % layer
		var fsize := 11 if world_r.size.x >= 95.0 else 9
		var col := Color(0.72, 0.96, 0.96, 0.92) if can_place else Color(0.92, 0.48, 0.42, 0.82)
		canvas.draw_string(
			font,
			Vector2(world_r.position.x + 6.0, world_r.position.y + world_r.size.y * 0.5 + 4.0),
			label_txt,
			HORIZONTAL_ALIGNMENT_CENTER,
			world_r.size.x - 12.0,
			fsize,
			col
		)
	elif not can_place and layer > 0:
		canvas.draw_string(
			font,
			Vector2(world_r.position.x + 4.0, world_r.position.y + world_r.size.y * 0.5 + 4.0),
			"L%d" % layer,
			HORIZONTAL_ALIGNMENT_CENTER,
			world_r.size.x - 8.0,
			10,
			Color(0.56, 0.44, 0.44, 0.45)
		)


static func draw_component(
	canvas: CanvasItem,
	font: Font,
	comp: Dictionary,
	center: Vector2,
	size: Vector2,
	rot_deg: float,
	needs_repair: bool,
	is_repaired: bool,
	time_s: float,
	fan_spin: float = 0.0,
	installed: bool = false
) -> void:
	canvas.draw_set_transform(center, deg_to_rad(rot_deg), Vector2.ONE)
	var half := size * 0.5
	var r := Rect2(-half, size)
	var ptype: String = str(comp.get("part_type", "pcb"))

	# Subtle lift shadow when not yet installed
	if not installed:
		draw_rounded_box(canvas, Rect2(r.position + Vector2(4, 6), r.size), Color(0.0, 0.0, 0.0, 0.36), Color.TRANSPARENT, 7.0, 0.0)

	match ptype:
		"pcb", "laptop_mobo", "usb_board", "reg_board", "trackpad_board":
			var tint: Color = comp.get("pcb_tint", Color(0.09, 0.36, 0.22, 1.0))
			if ptype == "laptop_mobo":
				tint = Color(0.07, 0.24, 0.30, 1.0)
			elif ptype == "usb_board":
				tint = Color(0.13, 0.15, 0.20, 1.0)
			elif ptype == "reg_board":
				tint = Color(0.25, 0.14, 0.40, 1.0)
			elif ptype == "trackpad_board":
				tint = Color(0.09, 0.30, 0.22, 1.0)

			draw_rounded_box(canvas, r, tint, tint.lightened(0.28), 6.0, 2.0)
			# Decorative copper trace lines
			var trace_col := Color(0.26, 0.78, 0.48, 0.42) if not needs_repair else Color(0.85, 0.42, 0.22, 0.36)
			for i in range(4):
				var y_off := -half.y + 18.0 + float(i) * (size.y - 32.0) / 3.5
				canvas.draw_line(Vector2(-half.x + 10, y_off), Vector2(half.x - 10, y_off), trace_col, 2.0)
			# Central silicon IC die
			var ic_sz := Vector2(clampf(size.x * 0.28, 22.0, 56.0), clampf(size.y * 0.34, 22.0, 52.0))
			draw_rounded_box(canvas, Rect2(-ic_sz * 0.5, ic_sz), Color(0.10, 0.11, 0.14, 1.0), Color(0.68, 0.74, 0.80, 0.75), 3.0, 1.5)
			# SMD capacitors
			for smd_x in [-half.x + 16.0, half.x - 24.0]:
				canvas.draw_rect(Rect2(Vector2(smd_x, -half.y + 16.0), Vector2(8, 5)), Color(0.86, 0.66, 0.30, 0.9), true)
				canvas.draw_rect(Rect2(Vector2(smd_x, half.y - 22.0), Vector2(8, 5)), Color(0.86, 0.66, 0.30, 0.9), true)
			if ptype == "usb_board":
				# Metallic USB-C port shroud at bottom edge
				draw_rounded_box(canvas, Rect2(Vector2(-18, half.y - 14), Vector2(36, 13)), Color(0.72, 0.76, 0.82, 1.0), Color(0.32, 0.36, 0.42, 1.0), 3.0, 1.5)

		"lcd_mono", "lcd_dmg", "oled", "ips_screen":
			var bezel := Color(0.16, 0.18, 0.22, 1.0)
			var glass := Color(0.46, 0.56, 0.42, 1.0)
			if ptype == "lcd_dmg":
				glass = Color(0.54, 0.64, 0.24, 1.0)
			elif ptype == "oled":
				glass = Color(0.08, 0.14, 0.22, 1.0)
			elif ptype == "ips_screen":
				glass = Color(0.10, 0.18, 0.30, 1.0)
			draw_rounded_box(canvas, r, bezel, Color(0.55, 0.60, 0.66, 0.8), 7.0, 2.0)
			var inner := r.grow(-9.0)
			draw_rounded_box(canvas, inner, glass, Color(0.06, 0.08, 0.10, 0.9), 4.0, 1.5)
			# Diagonal glass reflection
			canvas.draw_line(inner.position + Vector2(10, inner.size.y - 12), inner.position + Vector2(inner.size.x * 0.48, 10), Color(1, 1, 1, 0.16), 8.0)
			canvas.draw_line(inner.position + Vector2(26, inner.size.y - 12), inner.position + Vector2(inner.size.x * 0.62, 10), Color(1, 1, 1, 0.09), 4.0)

		"keypad":
			draw_rounded_box(canvas, r, Color(0.18, 0.21, 0.26, 1.0), Color(0.52, 0.58, 0.66, 0.75), 8.0, 2.0)
			var cols := 3 if size.x >= size.y else 2
			var rows := 4 if size.x >= size.y else 3
			var pad := 10.0
			var cw := (size.x - pad * 2.0) / float(cols)
			var ch := (size.y - pad * 2.0) / float(rows)
			for ry in range(rows):
				for rx in range(cols):
					var kr := Rect2(Vector2(-half.x + pad + rx * cw + 3, -half.y + pad + ry * ch + 3), Vector2(cw - 6, ch - 6))
					draw_rounded_box(canvas, kr, Color(0.32, 0.36, 0.44, 1.0), Color(0.70, 0.76, 0.84, 0.6), 4.0, 1.0)

		"dpad":
			draw_rounded_box(canvas, r, Color(0.22, 0.23, 0.27, 1.0), Color(0.54, 0.56, 0.62, 0.7), 8.0, 2.0)
			var d_center := Vector2(-half.x * 0.42, 0.0) if size.x > size.y else Vector2(0.0, -half.y * 0.15)
			var arm := minf(size.x, size.y) * 0.26
			var thick := arm * 0.62
			canvas.draw_rect(Rect2(d_center - Vector2(arm, thick * 0.5), Vector2(arm * 2.0, thick)), Color(0.10, 0.11, 0.14, 1.0), true)
			canvas.draw_rect(Rect2(d_center - Vector2(thick * 0.5, arm), Vector2(thick, arm * 2.0)), Color(0.10, 0.11, 0.14, 1.0), true)
			canvas.draw_circle(d_center, thick * 0.28, Color(0.22, 0.24, 0.28, 1.0))
			if size.x > size.y:
				# A and B magenta buttons
				canvas.draw_circle(Vector2(half.x * 0.26, 8.0), 11.0, Color(0.64, 0.14, 0.34, 1.0))
				canvas.draw_circle(Vector2(half.x * 0.60, -8.0), 11.0, Color(0.64, 0.14, 0.34, 1.0))

		"battery", "laptop_battery":
			var bcol := Color(0.13, 0.15, 0.18, 1.0)
			var btrim := Color(0.90, 0.68, 0.20, 0.85)
			draw_rounded_box(canvas, r, bcol, btrim, 7.0, 2.0)
			if ptype == "laptop_battery":
				# 6 distinct lithium pouches
				var cell_w := (size.x - 24.0) / 3.0
				var cell_h := (size.y - 24.0) / 2.0
				for cy in range(2):
					for cx in range(3):
						var cr := Rect2(Vector2(-half.x + 12 + cx * cell_w + 3, -half.y + 12 + cy * cell_h + 3), Vector2(cell_w - 6, cell_h - 6))
						draw_rounded_box(canvas, cr, Color(0.18, 0.20, 0.25, 1.0), Color(0.42, 0.46, 0.52, 0.65), 4.0, 1.0)
			else:
				# Foil sheen & bolt icon
				draw_rounded_box(canvas, r.grow(-8.0), Color(0.17, 0.20, 0.24, 1.0), Color(0.36, 0.42, 0.48, 0.5), 4.0, 1.0)
			var b_label := "99Wh Li-Po" if ptype == "laptop_battery" else "3.85V Li-Ion"
			canvas.draw_string(font, Vector2(-half.x + 6, 4), b_label, HORIZONTAL_ALIGNMENT_CENTER, size.x - 12, 10, Color(0.96, 0.82, 0.38, 0.92))

		"speaker":
			draw_rounded_box(canvas, r, Color(0.16, 0.18, 0.22, 1.0), Color(0.56, 0.62, 0.68, 0.8), 9.0, 2.0)
			var rad := minf(size.x, size.y) * 0.34
			canvas.draw_circle(Vector2.ZERO, rad, Color(0.08, 0.10, 0.13, 1.0))
			canvas.draw_arc(Vector2.ZERO, rad * 0.72, 0.0, TAU, 24, Color(0.76, 0.52, 0.26, 0.85), 2.5)
			canvas.draw_circle(Vector2.ZERO, rad * 0.32, Color(0.28, 0.32, 0.38, 1.0))

		"cartridge":
			draw_rounded_box(canvas, r, Color(0.24, 0.26, 0.30, 1.0), Color(0.62, 0.66, 0.72, 0.8), 5.0, 2.0)
			var pin_count := 16
			var span := size.x - 24.0
			for i in range(pin_count):
				var px := -half.x + 12.0 + float(i) * (span / float(pin_count - 1))
				canvas.draw_line(Vector2(px, -half.y + 8), Vector2(px, half.y - 8), Color(0.92, 0.76, 0.28, 0.92), 2.5)

		"ribbon":
			draw_rounded_box(canvas, r, Color(0.62, 0.34, 0.08, 1.0), Color(0.94, 0.68, 0.26, 0.9), 5.0, 2.0)
			for i in range(5):
				var ly := -half.y + 10.0 + float(i) * ((size.y - 20.0) / 4.0)
				canvas.draw_line(Vector2(-half.x + 8, ly), Vector2(half.x - 8, ly), Color(0.96, 0.78, 0.34, 0.75), 2.0)

		"camera_single", "camera_triple":
			draw_rounded_box(canvas, r, Color(0.12, 0.14, 0.18, 1.0), Color(0.64, 0.70, 0.78, 0.9), 14.0, 2.0)
			var lenses: Array[Vector2] = [Vector2.ZERO]
			var lrad := minf(size.x, size.y) * 0.30
			if ptype == "camera_triple":
				lrad = minf(size.x, size.y) * 0.19
				lenses = [Vector2(-22, -22), Vector2(-22, 22), Vector2(22, 0)]
			for lp in lenses:
				canvas.draw_circle(lp, lrad, Color(0.05, 0.06, 0.09, 1.0))
				canvas.draw_arc(lp, lrad, 0.0, TAU, 24, Color(0.62, 0.68, 0.76, 0.9), 2.2)
				canvas.draw_circle(lp, lrad * 0.56, Color(0.10, 0.24, 0.42, 0.95))
				canvas.draw_circle(lp + Vector2(-lrad * 0.22, -lrad * 0.22), lrad * 0.20, Color(0.65, 0.88, 1.0, 0.75))

		"haptic":
			draw_rounded_box(canvas, r, Color(0.24, 0.27, 0.32, 1.0), Color(0.68, 0.74, 0.80, 0.85), 6.0, 2.0)
			draw_rounded_box(canvas, r.grow(-9.0), Color(0.14, 0.16, 0.20, 1.0), Color(0.84, 0.56, 0.24, 0.75), 4.0, 1.5)
			canvas.draw_string(font, Vector2(-half.x + 6, 4), "TAPTIC", HORIZONTAL_ALIGNMENT_CENTER, size.x - 12, 10, Color(0.82, 0.88, 0.94, 0.85))

		"coil":
			draw_rounded_box(canvas, r, Color(0.10, 0.12, 0.15, 0.86), Color(0.42, 0.46, 0.54, 0.65), 14.0, 1.5)
			var max_r := minf(size.x, size.y) * 0.40
			for ring in range(6):
				var rr := max_r - float(ring) * 5.2
				if rr > 10.0:
					canvas.draw_arc(Vector2.ZERO, rr, 0.0, TAU, 36, Color(0.88, 0.54, 0.22, 0.92), 3.0)

		"shoulders":
			draw_rounded_box(canvas, r, Color(0.56, 0.62, 0.70, 1.0), Color(0.82, 0.86, 0.92, 0.9), 8.0, 2.0)
			draw_rounded_box(canvas, Rect2(-half + Vector2(6, 4), Vector2(88, size.y - 8)), Color(0.22, 0.26, 0.34, 1.0), Color.TRANSPARENT, 5.0, 0.0)
			draw_rounded_box(canvas, Rect2(Vector2(half.x - 94, -half.y + 4), Vector2(88, size.y - 8)), Color(0.22, 0.26, 0.34, 1.0), Color.TRANSPARENT, 5.0, 0.0)

		"vapor_cooler":
			# Central copper vapor chamber & heatpipes
			draw_rounded_box(canvas, Rect2(Vector2(-half.x + 60, -14), Vector2(size.x - 120, 28)), Color(0.76, 0.44, 0.22, 1.0), Color(0.96, 0.68, 0.40, 0.9), 6.0, 2.0)
			draw_rounded_box(canvas, Rect2(Vector2(-38, -24), Vector2(76, 48)), Color(0.68, 0.38, 0.18, 1.0), Color(0.95, 0.70, 0.42, 0.9), 5.0, 2.0)
			# Twin radial fans left & right
			for fx in [-half.x + 42.0, half.x - 42.0]:
				var fc := Vector2(fx, 0.0)
				canvas.draw_circle(fc, 36.0, Color(0.14, 0.16, 0.20, 1.0))
				canvas.draw_arc(fc, 36.0, 0.0, TAU, 28, Color(0.60, 0.66, 0.74, 0.9), 2.5)
				for b in range(7):
					var ang := fan_spin + float(b) * TAU / 7.0
					canvas.draw_line(fc + Vector2.from_angle(ang) * 8.0, fc + Vector2.from_angle(ang + 0.35) * 31.0, Color(0.46, 0.52, 0.60, 0.95), 4.0)
				canvas.draw_circle(fc, 9.0, Color(0.28, 0.32, 0.38, 1.0))

		"nvme_ssd":
			draw_rounded_box(canvas, r, Color(0.11, 0.13, 0.18, 1.0), Color(0.32, 0.76, 0.88, 0.85), 5.0, 2.0)
			# Gold M.2 edge pins on left
			for i in range(6):
				var py := -half.y + 8.0 + float(i) * ((size.y - 16.0) / 5.0)
				canvas.draw_line(Vector2(-half.x + 2, py), Vector2(-half.x + 12, py), Color(0.94, 0.76, 0.28, 0.95), 2.5)
			draw_rounded_box(canvas, Rect2(Vector2(-34, -14), Vector2(36, 28)), Color(0.18, 0.20, 0.26, 1.0), Color(0.58, 0.64, 0.72, 0.7), 3.0, 1.0)
			draw_rounded_box(canvas, Rect2(Vector2(14, -14), Vector2(44, 28)), Color(0.18, 0.20, 0.26, 1.0), Color(0.58, 0.64, 0.72, 0.7), 3.0, 1.0)
			canvas.draw_string(font, Vector2(-half.x + 14, 4), "NVMe 2TB", HORIZONTAL_ALIGNMENT_CENTER, size.x - 18, 9, Color(0.72, 0.94, 1.0, 0.9))

		"ddr5_ram":
			draw_rounded_box(canvas, r, Color(0.08, 0.16, 0.32, 1.0), Color(0.44, 0.66, 0.96, 0.85), 5.0, 2.0)
			var chip_w := (size.x - 28.0) / 4.0
			for i in range(4):
				var cr := Rect2(Vector2(-half.x + 14 + float(i) * chip_w + 3, -half.y + 10), Vector2(chip_w - 6, size.y - 24))
				draw_rounded_box(canvas, cr, Color(0.10, 0.11, 0.14, 1.0), Color(0.52, 0.58, 0.68, 0.65), 2.0, 1.0)
			# Bottom gold fingers
			canvas.draw_rect(Rect2(Vector2(-half.x + 10, half.y - 7), Vector2(size.x - 20, 6)), Color(0.92, 0.76, 0.28, 0.92), true)

		"wifi_card":
			draw_rounded_box(canvas, r, Color(0.10, 0.28, 0.24, 1.0), Color(0.45, 0.82, 0.72, 0.8), 5.0, 2.0)
			draw_rounded_box(canvas, r.grow(-10.0), Color(0.68, 0.72, 0.78, 1.0), Color(0.36, 0.40, 0.46, 0.9), 4.0, 1.5)
			canvas.draw_circle(Vector2(-12, -half.y + 16), 4.0, Color(0.94, 0.78, 0.26, 1.0))
			canvas.draw_circle(Vector2(12, -half.y + 16), 4.0, Color(0.94, 0.78, 0.26, 1.0))
			canvas.draw_string(font, Vector2(-half.x + 8, 5), "RF/BT", HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 9, Color(0.14, 0.16, 0.20, 0.9))

		_:
			draw_rounded_box(canvas, r, Color(0.20, 0.28, 0.34, 1.0), Color(0.65, 0.75, 0.82, 0.8), 6.0, 2.0)

	# TOP-EDGE ORIENTATION CONNECTOR TAB (Matches bay top-edge gold notch!)
	var tab_w := clampf(size.x * 0.26, 14.0, 40.0)
	canvas.draw_rect(Rect2(Vector2(-tab_w * 0.5, -half.y + 1.0), Vector2(tab_w, 5.0)), Color(0.96, 0.80, 0.28, 0.95), true)
	# Small silkscreen orientation arrow pointing UP
	var tri := PackedVector2Array([
		Vector2(0.0, -half.y + 8.0),
		Vector2(-4.5, -half.y + 15.0),
		Vector2(4.5, -half.y + 15.0),
	])
	canvas.draw_colored_polygon(tri, Color(0.96, 0.98, 1.0, 0.82))

	# Installed micro-screws in corners
	if installed:
		var inset := 7.0
		for sp in [
			Vector2(-half.x + inset, -half.y + inset),
			Vector2(half.x - inset, -half.y + inset),
			Vector2(-half.x + inset, half.y - inset),
			Vector2(half.x - inset, half.y - inset),
		]:
			canvas.draw_circle(sp, 3.6, Color(0.80, 0.85, 0.90, 0.95))
			canvas.draw_line(sp + Vector2(-2.2, 0), sp + Vector2(2.2, 0), Color(0.20, 0.24, 0.28, 1.0), 1.2)
			canvas.draw_line(sp + Vector2(0, -2.2), sp + Vector2(0, 2.2), Color(0.20, 0.24, 0.28, 1.0), 1.2)

	# FAULTY PCB DAMAGE OVERLAY (scorched crack + animated electric spark!)
	if needs_repair:
		var pulse := 0.55 + 0.45 * sin(time_s * 7.0)
		draw_rounded_box(canvas, r.grow(1.5), Color(0.95, 0.20, 0.16, 0.16 * pulse), Color(1.0, 0.36, 0.24, 0.92), 7.0, 2.5)
		# Jagged fracture trace across the board
		var crack := PackedVector2Array([
			Vector2(-half.x * 0.62, -half.y * 0.20),
			Vector2(-half.x * 0.18, half.y * 0.12),
			Vector2(half.x * 0.16, -half.y * 0.16),
			Vector2(half.x * 0.56, half.y * 0.22),
		])
		canvas.draw_polyline(crack, Color(0.06, 0.04, 0.04, 0.92), 4.5, true)
		canvas.draw_polyline(crack, Color(1.0, 0.62, 0.22, 0.65 + 0.35 * pulse), 1.8, true)
		# Live spark dot traveling along fracture
		var seg_t := fposmod(time_s * 2.6, 1.0)
		var spark_pt := crack[1].lerp(crack[2], seg_t)
		canvas.draw_circle(spark_pt, 4.0 * pulse + 2.0, Color(1.0, 0.90, 0.42, 0.92))
	elif is_repaired:
		# Subtle emerald "TRACE OK" corner LED
		canvas.draw_circle(Vector2(half.x - 10.0, -half.y + 10.0), 4.0, Color(0.26, 0.96, 0.54, 0.95))

	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_boot_screen(
	canvas: CanvasItem,
	font: Font,
	device: Dictionary,
	chassis_origin: Vector2,
	boot_progress: float,
	time_s: float
) -> void:
	if boot_progress <= 0.01:
		return
	var sr: Rect2 = device["screen_rect"]
	var world_sr := Rect2(chassis_origin + sr.position, sr.size)
	var style: String = str(device.get("boot_style", "brick_mono"))
	var alpha := clampf(boot_progress * 2.2, 0.0, 1.0)

	match style:
		"brick_mono":
			draw_rounded_box(canvas, world_sr, Color(0.56, 0.74, 0.46, alpha), Color(0.14, 0.22, 0.14, alpha), 6.0, 3.0)
			# Signal & battery bars
			for i in range(4):
				var bh := 6.0 + float(i) * 5.0
				canvas.draw_rect(Rect2(world_sr.position + Vector2(12 + i * 7, 28 - bh), Vector2(5, bh)), Color(0.10, 0.18, 0.10, alpha), true)
			if boot_progress > 0.25:
				canvas.draw_string(font, world_sr.position + Vector2(8, world_sr.size.y * 0.52), "BRICK 3310", HORIZONTAL_ALIGNMENT_CENTER, world_sr.size.x - 16, 18, Color(0.08, 0.16, 0.08, alpha))
			if boot_progress > 0.55:
				canvas.draw_string(font, world_sr.position + Vector2(8, world_sr.size.y * 0.78), "SIGNAL OK // READY", HORIZONTAL_ALIGNMENT_CENTER, world_sr.size.x - 16, 11, Color(0.10, 0.20, 0.10, alpha))

		"gameboy_dmg":
			draw_rounded_box(canvas, world_sr, Color(0.60, 0.72, 0.24, alpha), Color(0.18, 0.24, 0.10, alpha), 6.0, 3.0)
			var drop_t := clampf(boot_progress * 1.45, 0.0, 1.0)
			var logo_y := lerpf(world_sr.position.y + 24.0, world_sr.position.y + world_sr.size.y * 0.52, drop_t)
			canvas.draw_string(font, Vector2(world_sr.position.x + 8, logo_y), "GAMEBUDDY", HORIZONTAL_ALIGNMENT_CENTER, world_sr.size.x - 16, 22, Color(0.10, 0.20, 0.08, alpha))
			if boot_progress > 0.70:
				canvas.draw_string(font, world_sr.position + Vector2(8, world_sr.size.y * 0.76), "DMG-89  PASS!", HORIZONTAL_ALIGNMENT_CENTER, world_sr.size.x - 16, 12, Color(0.14, 0.26, 0.10, alpha))

		"flip_cyan":
			draw_rounded_box(canvas, world_sr, Color(0.04, 0.12, 0.18, alpha), Color(0.24, 0.90, 0.98, alpha), 8.0, 2.5)
			var center := world_sr.get_center()
			var r_wave := 18.0 + 38.0 * clampf(boot_progress, 0.0, 1.0)
			canvas.draw_arc(center, r_wave, 0.0, TAU, 36, Color(0.24, 0.92, 1.0, (1.0 - boot_progress * 0.45) * alpha), 3.0)
			canvas.draw_string(font, Vector2(world_sr.position.x + 8, center.y + 4), "FLIPSTAR V9", HORIZONTAL_ALIGNMENT_CENTER, world_sr.size.x - 16, 18, Color(0.76, 0.98, 1.0, alpha))
			if boot_progress > 0.6:
				canvas.draw_string(font, Vector2(world_sr.position.x + 8, center.y + 28), "FLEX BUS VERIFIED", HORIZONTAL_ALIGNMENT_CENTER, world_sr.size.x - 16, 11, Color(0.32, 0.96, 0.72, alpha))

		"smartphone_nova":
			draw_rounded_box(canvas, world_sr, Color(0.05, 0.07, 0.14, alpha * 0.94), Color(0.38, 0.74, 1.0, alpha), 20.0, 3.0)
			var center := world_sr.get_center()
			var rad := 36.0 + 6.0 * sin(time_s * 5.0)
			var pts := PackedVector2Array([
				center + Vector2(0, -rad),
				center + Vector2(rad * 0.8, 0),
				center + Vector2(0, rad),
				center + Vector2(-rad * 0.8, 0),
			])
			canvas.draw_colored_polygon(pts, Color(0.28, 0.72, 1.0, 0.35 * alpha))
			canvas.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.55, 0.92, 1.0, alpha), 3.0, true)
			canvas.draw_string(font, Vector2(world_sr.position.x + 8, center.y + 72), "NOVA OS 12", HORIZONTAL_ALIGNMENT_CENTER, world_sr.size.x - 16, 20, Color(0.92, 0.97, 1.0, alpha))
			if boot_progress > 0.6:
				canvas.draw_string(font, Vector2(world_sr.position.x + 8, center.y + 98), "ALL SENSORS ONLINE", HORIZONTAL_ALIGNMENT_CENTER, world_sr.size.x - 16, 11, Color(0.32, 0.96, 0.66, alpha))

		"advance_ips":
			draw_rounded_box(canvas, world_sr, Color(0.10, 0.10, 0.24, alpha), Color(0.68, 0.48, 1.0, alpha), 8.0, 2.5)
			var center := world_sr.get_center()
			canvas.draw_arc(center, 44.0 * clampf(boot_progress * 1.2, 0.0, 1.0), 0.0, TAU, 32, Color(0.74, 0.52, 1.0, 0.65 * alpha), 3.5)
			canvas.draw_string(font, Vector2(world_sr.position.x + 8, center.y + 2), "POCKET SP", HORIZONTAL_ALIGNMENT_CENTER, world_sr.size.x - 16, 20, Color(0.96, 0.94, 1.0, alpha))
			if boot_progress > 0.55:
				canvas.draw_string(font, Vector2(world_sr.position.x + 8, center.y + 26), "32-BIT IPS READY", HORIZONTAL_ALIGNMENT_CENTER, world_sr.size.x - 16, 11, Color(0.40, 0.96, 0.80, alpha))

		"laptop_bios":
			draw_rounded_box(canvas, world_sr, Color(0.03, 0.08, 0.11, alpha * 0.96), Color(0.22, 0.92, 0.78, alpha), 8.0, 2.5)
			var lines := [
				"AEROBOOK PRO 16 // UEFI POST v4.8",
				"[OK] VCORE & SYSTEM BUS VERIFIED",
				"[OK] 32GB DDR5-6400 DUAL CHANNEL",
				"[OK] 2TB NVMe GEN5 MOUNTED",
				"[OK] VAPOR COOLER 3200 RPM",
				">> SYSTEM BOOT COMPLETE! <<",
			]
			var visible_count := clampi(int(boot_progress * float(lines.size() + 1)), 1, lines.size())
			for i in range(visible_count):
				var lcol := Color(0.32, 0.98, 0.62, alpha) if i > 0 else Color(0.72, 0.95, 1.0, alpha)
				if i == lines.size() - 1:
					lcol = Color(1.0, 0.84, 0.34, alpha)
				canvas.draw_string(
					font,
					world_sr.position + Vector2(14, 30 + float(i) * 28.0),
					lines[i],
					HORIZONTAL_ALIGNMENT_LEFT,
					world_sr.size.x - 28,
					12,
					lcol
				)
