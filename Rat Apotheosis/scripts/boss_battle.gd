extends Control
class_name BossBattle

## Side-View 2D Roguelike Card Battler for "Rat Apotheosis"!
## Both your Max HP AND your entire Card Deck (+ card numbers!) are built directly
## from your Swarm Size and Food Diet from the Top-Down Foraging phase!

signal battle_won(hp_ratio: float)
signal battle_lost

var active: bool = false

# Combat state
var _lvl: Dictionary = {}
var _swarm_n: int = 10
var _player_hp: int = 50
var _player_max_hp: int = 50
var _player_block: int = 0
var _player_fury: int = 0
var _player_thorns: int = 0
var _player_weak: int = 0

var _boss_hp: int = 80
var _boss_max_hp: int = 80
var _boss_block: int = 0
var _boss_fury: int = 0
var _boss_vuln: int = 0
var _boss_poison: int = 0
var _intent_idx: int = 0

var _energy: int = 3
var _max_energy: int = 3
var _turn_locked: bool = false # True during enemy turn animation

var _draw_pile: Array[Dictionary] = []
var _hand: Array[Dictionary] = []
var _discard_pile: Array[Dictionary] = []

# Visual animation & juice state
var _time: float = 0.0
var _swarm_lunge: float = 0.0
var _boss_lunge: float = 0.0
var _swarm_hurt: float = 0.0
var _boss_hurt: float = 0.0
var _apotheosis_beam: float = 0.0
var _shake: float = 0.0
var _popups: Array[Dictionary] = []
var _slashes: Array[Dictionary] = []

# UI refs
var _stage_canvas: Control
var _hand_box: HBoxContainer
var _energy_lbl: Label
var _draw_lbl: Label
var _discard_lbl: Label
var _turn_banner: Label
var _relic_strip: Label
var _end_turn_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _make_style(bg: Color, border: Color, rad: int = 10, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _style_btn(btn: Button, bg: Color, border: Color) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 10, 2))
	btn.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.16), border.lightened(0.15), 10, 2))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.14), Color(1.0, 0.90, 0.30), 10, 2))
	btn.add_theme_stylebox_override("disabled", _make_style(Color(0.12, 0.10, 0.18, 0.7), Color(0.28, 0.25, 0.35), 10, 1))
	btn.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))


func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	# --- TOP SIDE-VIEW BATTLE ARENA CANVAS ---
	_stage_canvas = Control.new()
	_stage_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_canvas.draw.connect(_draw_stage)
	root.add_child(_stage_canvas)

	# --- BOTTOM TACTICAL CARD HAND DECK ---
	var deck_panel := PanelContainer.new()
	deck_panel.custom_minimum_size = Vector2(0, 248)
	deck_panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.04, 0.13, 0.95), Color(1.0, 0.82, 0.26, 0.80), 0, 2))
	root.add_child(deck_panel)

	var deck_vb := VBoxContainer.new()
	deck_vb.add_theme_constant_override("separation", 6)
	deck_panel.add_child(deck_vb)

	# Slim Status & Relics Strip above hand
	var status_hb := HBoxContainer.new()
	status_hb.add_theme_constant_override("separation", 14)
	deck_vb.add_child(status_hb)

	_turn_banner = Label.new()
	_turn_banner.text = "YOUR TURN — PLAY CARDS [1-7] OR CLICK!"
	_turn_banner.add_theme_font_size_override("font_size", 14)
	_turn_banner.add_theme_color_override("font_color", Color(1.0, 0.90, 0.32))
	status_hb.add_child(_turn_banner)

	_relic_strip = Label.new()
	_relic_strip.text = ""
	_relic_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_relic_strip.add_theme_font_size_override("font_size", 12)
	_relic_strip.add_theme_color_override("font_color", Color(0.42, 0.96, 1.0))
	status_hb.add_child(_relic_strip)

	# Main Hand Row: Left Energy/Draw | Center Cards | Right Discard/End Turn
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	deck_vb.add_child(row)

	# Left Column: Energy Orb + Draw Pile
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(128, 0)
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.add_theme_constant_override("separation", 10)
	row.add_child(left_col)

	var orb := PanelContainer.new()
	orb.custom_minimum_size = Vector2(108, 76)
	orb.add_theme_stylebox_override("panel", _make_style(Color(0.24, 0.14, 0.04), Color(1.0, 0.88, 0.24), 24, 3))
	left_col.add_child(orb)

	var orb_vb := VBoxContainer.new()
	orb_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	orb.add_child(orb_vb)

	var e_hdr := Label.new()
	e_hdr.text = "ENERGY"
	e_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e_hdr.add_theme_font_size_override("font_size", 11)
	e_hdr.add_theme_color_override("font_color", Color(1.0, 0.84, 0.35))
	orb_vb.add_child(e_hdr)

	_energy_lbl = Label.new()
	_energy_lbl.text = "3 / 3"
	_energy_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_energy_lbl.add_theme_font_size_override("font_size", 26)
	_energy_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.45))
	orb_vb.add_child(_energy_lbl)

	_draw_lbl = Label.new()
	_draw_lbl.text = "DRAW: 10"
	_draw_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_draw_lbl.add_theme_font_size_override("font_size", 13)
	_draw_lbl.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	left_col.add_child(_draw_lbl)

	# Center Hand Fan Box
	var hand_scroll := ScrollContainer.new()
	hand_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(hand_scroll)

	_hand_box = HBoxContainer.new()
	_hand_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hand_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hand_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_hand_box.add_theme_constant_override("separation", 10)
	hand_scroll.add_child(_hand_box)

	# Right Column: Discard + END TURN
	var right_col := VBoxContainer.new()
	right_col.custom_minimum_size = Vector2(142, 0)
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	right_col.add_theme_constant_override("separation", 12)
	row.add_child(right_col)

	_end_turn_btn = Button.new()
	_end_turn_btn.text = "END TURN\n[SPACE]"
	_end_turn_btn.custom_minimum_size = Vector2(134, 76)
	_end_turn_btn.add_theme_font_size_override("font_size", 16)
	_style_btn(_end_turn_btn, Color(0.64, 0.16, 0.34), Color(1.0, 0.86, 0.28))
	_end_turn_btn.pressed.connect(_on_end_turn)
	right_col.add_child(_end_turn_btn)

	_discard_lbl = Label.new()
	_discard_lbl.text = "DISCARD: 0"
	_discard_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_discard_lbl.add_theme_font_size_override("font_size", 13)
	_discard_lbl.add_theme_color_override("font_color", Color(0.84, 0.72, 0.94))
	right_col.add_child(_discard_lbl)


func start_battle(level_idx: int) -> void:
	active = true
	visible = true
	_lvl = RatData.get_level(level_idx)
	_swarm_n = RatData.swarm_size

	# Both Max HP and entire Deck come directly from your Swarm Size & Diet!
	_player_max_hp = RatData.compute_boss_max_hp(_swarm_n)
	_player_hp = _player_max_hp
	_player_block = 12 if RatData.has_relic("blessed_whiskers") else 0
	_player_fury = 3 if RatData.has_relic("blessed_whiskers") else 0
	_player_thorns = 3 if RatData.has_relic("venom_fangs") else 0
	_player_weak = 0

	_boss_max_hp = int(_lvl["boss_hp"])
	_boss_hp = _boss_max_hp
	_boss_block = 0
	_boss_fury = 0
	_boss_vuln = 0
	_boss_poison = 6 if RatData.has_relic("venom_fangs") else 0
	_intent_idx = 0

	_max_energy = RatData.compute_base_energy(_swarm_n)
	_energy = _max_energy
	_turn_locked = false

	_popups.clear()
	_slashes.clear()
	_swarm_lunge = 0.0
	_boss_lunge = 0.0
	_apotheosis_beam = 0.0

	# Build & shuffle your Swarm-Scaled Deck!
	_draw_pile = RatData.build_swarm_deck(_swarm_n)
	_draw_pile.shuffle()
	_hand.clear()
	_discard_pile.clear()

	# Display active relics & swarm tier
	var tier_t: String = str(RatData.get_swarm_tier(_swarm_n)["title"])
	var r_names: PackedStringArray = []
	for rid in RatData.owned_relics:
		r_names.append(str(RatData.get_relic(rid)["name"]))
	var r_txt := ("Relics: " + ", ".join(r_names)) if r_names.size() > 0 else "No Relics Yet"
	_relic_strip.text = "%s (%d Rats)  |  %s" % [tier_t, _swarm_n, r_txt]

	_start_player_turn(true)


func stop_battle() -> void:
	active = false
	visible = false


func _start_player_turn(is_first_turn: bool = false) -> void:
	_turn_locked = false
	if not is_first_turn:
		_player_block = 0
	_energy = _max_energy
	var draw_n: int = 5 + (1 if RatData.has_relic("golden_tail") else 0)
	_draw_cards(draw_n)
	_turn_banner.text = "YOUR TURN — SWARM OF %d READY! CLICK CARDS OR PRESS [1-7]" % _swarm_n
	_turn_banner.add_theme_color_override("font_color", Color(1.0, 0.90, 0.30))
	_end_turn_btn.disabled = false
	_rebuild_hand_ui()


func _draw_cards(count: int) -> void:
	for _i in range(count):
		if _hand.size() >= 8:
			break
		if _draw_pile.is_empty():
			if _discard_pile.is_empty():
				break
			_draw_pile = _discard_pile.duplicate(true)
			_discard_pile.clear()
			_draw_pile.shuffle()
		if not _draw_pile.is_empty():
			_hand.append(_draw_pile.pop_back())


func _rebuild_hand_ui() -> void:
	for ch in _hand_box.get_children():
		ch.queue_free()

	_energy_lbl.text = "%d / %d" % [_energy, _max_energy]
	_draw_lbl.text = "DRAW: %d" % _draw_pile.size()
	_discard_lbl.text = "DISCARD: %d" % _discard_pile.size()

	for i in range(_hand.size()):
		var card: Dictionary = _hand[i]
		var cost: int = int(card["cost"])
		var can_play: bool = (not _turn_locked) and (_energy >= cost)
		var col: Color = card["color"]

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(154, 172)
		btn.disabled = not can_play
		btn.focus_mode = Control.FOCUS_NONE
		btn.clip_text = false

		var bg_norm := Color(0.12, 0.08, 0.22, 0.96) if can_play else Color(0.08, 0.07, 0.14, 0.72)
		var b_col := col if can_play else Color(0.28, 0.26, 0.36)
		btn.add_theme_stylebox_override("normal", _make_style(bg_norm, b_col, 12, 2))
		btn.add_theme_stylebox_override("hover", _make_style(bg_norm.lightened(0.18), Color(1.0, 0.94, 0.38), 12, 3))
		btn.add_theme_stylebox_override("pressed", _make_style(bg_norm.darkened(0.12), Color(1.0, 0.94, 0.38), 12, 3))
		btn.add_theme_stylebox_override("disabled", _make_style(Color(0.08, 0.07, 0.13, 0.65), Color(0.24, 0.22, 0.32), 12, 1))

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 4)
		btn.add_child(vb)

		var top_r := HBoxContainer.new()
		top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(top_r)

		var cost_l := Label.new()
		cost_l.text = " %d E " % cost
		cost_l.add_theme_font_size_override("font_size", 14)
		cost_l.add_theme_color_override("font_color", Color(1.0, 0.94, 0.32) if can_play else Color(0.85, 0.36, 0.40))
		top_r.add_child(cost_l)

		var type_l := Label.new()
		type_l.text = str(card["type"]).to_upper()
		type_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		type_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		type_l.add_theme_font_size_override("font_size", 10)
		type_l.add_theme_color_override("font_color", col)
		top_r.add_child(type_l)

		var name_l := Label.new()
		name_l.text = str(card["name"])
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_l.add_theme_font_size_override("font_size", 14)
		name_l.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85) if can_play else Color(0.55, 0.55, 0.65))
		vb.add_child(name_l)

		var sep := HSeparator.new()
		sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(sep)

		var desc_l := Label.new()
		desc_l.text = RatData.format_card_desc(card, _player_fury, _swarm_n)
		desc_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc_l.add_theme_font_size_override("font_size", 11)
		desc_l.add_theme_color_override("font_color", Color(0.88, 0.90, 0.98) if can_play else Color(0.48, 0.48, 0.58))
		vb.add_child(desc_l)

		var key_l := Label.new()
		key_l.text = "[%d]" % (i + 1)
		key_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_l.add_theme_font_size_override("font_size", 10)
		key_l.add_theme_color_override("font_color", Color(0.62, 0.68, 0.82))
		vb.add_child(key_l)

		var card_idx := i
		btn.pressed.connect(func() -> void: _play_card(card_idx))
		_hand_box.add_child(btn)


func _unhandled_input(event: InputEvent) -> void:
	if not active or _turn_locked:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if not ke.pressed or ke.echo:
			return
		if ke.keycode == KEY_SPACE:
			_on_end_turn()
			return
		var num: int = int(ke.keycode) - int(KEY_1)
		if num >= 0 and num < _hand.size():
			_play_card(num)


func _play_card(idx: int) -> void:
	if _turn_locked or idx < 0 or idx >= _hand.size():
		return
	var card: Dictionary = _hand[idx]
	var cost: int = int(card["cost"])
	if _energy < cost:
		return

	_energy -= cost
	_hand.remove_at(idx)
	_discard_pile.append(card)
	AudioEngine.play("card_play", randf_range(0.95, 1.08), -5.0)

	var swarm_pos := _swarm_anchor()
	var boss_pos := _boss_anchor()

	# 1. Damage + Multi-hit
	var base_dmg: int = RatData.eval_card_dmg(card, _player_fury, _swarm_n)
	if base_dmg > 0:
		var hits: int = int(card.get("hits", 1))
		var mult: float = 1.0
		if _player_weak > 0:
			mult *= 0.75
		if _boss_vuln > 0:
			mult *= 1.50
		var per_hit: int = maxi(1, int(round(float(base_dmg) * mult)))
		_swarm_lunge = 1.0
		_boss_hurt = 1.0
		_shake = maxf(_shake, 11.0 if str(card["id"]) == "rat_apotheosis" else 6.0)
		if str(card["id"]) == "rat_apotheosis":
			_apotheosis_beam = 1.0
			AudioEngine.play("apotheosis", 1.0, -2.0)
		else:
			AudioEngine.play("hit", randf_range(0.92, 1.15), -3.5)

		for h in range(hits):
			_damage_boss(per_hit)
			_slashes.append({
				"pos": boss_pos + Vector2(randf_range(-42.0, 42.0), randf_range(-65.0, 20.0)),
				"ang": randf_range(-0.9, 0.9),
				"color": card["color"],
				"age": 0.0,
				"life": 0.28,
			})
			_add_popup(boss_pos + Vector2(randf_range(-35.0, 35.0), -110.0 - float(h) * 22.0), "-%d!" % per_hit, Color(1.0, 0.36, 0.28), 24)

	# 2. Block
	var blk: int = RatData.eval_card_block(card, _swarm_n)
	if blk > 0:
		_player_block += blk
		AudioEngine.play("shield", randf_range(0.95, 1.08), -4.5)
		_add_popup(swarm_pos + Vector2(-20.0, -125.0), "+%d BLOCK" % blk, Color(0.36, 0.85, 1.0), 20)

	# 3. Heal
	var heal: int = int(card.get("heal", 0))
	if heal > 0:
		_player_hp = mini(_player_max_hp, _player_hp + heal)
		_add_popup(swarm_pos + Vector2(20.0, -150.0), "+%d HP" % heal, Color(0.38, 1.0, 0.56), 20)

	# 4. Buffs / Debuffs / Draw / Energy
	if int(card.get("fury", 0)) > 0:
		var f: int = int(card["fury"])
		_player_fury += f
		_add_popup(swarm_pos + Vector2(0.0, -170.0), "+%d FURY!" % f, Color(1.0, 0.62, 0.20), 20)
	if int(card.get("thorns", 0)) > 0:
		var th: int = int(card["thorns"])
		_player_thorns += th
		_add_popup(swarm_pos + Vector2(0.0, -170.0), "+%d THORNS!" % th, Color(0.84, 0.46, 1.0), 20)
	if int(card.get("vuln", 0)) > 0:
		_boss_vuln += int(card["vuln"])
		_add_popup(boss_pos + Vector2(0.0, -145.0), "VULNERABLE!", Color(1.0, 0.56, 0.24), 18)
	if int(card.get("poison", 0)) > 0:
		var ps: int = int(card["poison"])
		_boss_poison += ps
		AudioEngine.play("poison", 1.0, -4.0)
		_add_popup(boss_pos + Vector2(0.0, -145.0), "+%d VENOM!" % ps, Color(0.42, 1.0, 0.50), 20)
	if int(card.get("energy", 0)) > 0:
		_energy += int(card["energy"])
	if int(card.get("draw", 0)) > 0:
		_draw_cards(int(card["draw"]))

	# Check Boss Defeat!
	if _boss_hp <= 0:
		_turn_locked = true
		_rebuild_hand_ui()
		AudioEngine.play("win", 1.0, -2.0)
		_add_popup(boss_pos + Vector2(-40.0, -120.0), "BOSS VANQUISHED!!", Color(1.0, 0.92, 0.28), 28)
		get_tree().create_timer(1.1).timeout.connect(func() -> void:
			if active:
				battle_won.emit(float(_player_hp) / float(maxi(_player_max_hp, 1)))
		)
		return

	_rebuild_hand_ui()


func _damage_boss(amount: int) -> void:
	var rem: int = amount
	if _boss_block > 0:
		var absorbed: int = mini(_boss_block, rem)
		_boss_block -= absorbed
		rem -= absorbed
	_boss_hp = maxi(0, _boss_hp - rem)


func _on_end_turn() -> void:
	if _turn_locked or not active:
		return
	_turn_locked = true
	_end_turn_btn.disabled = true
	# Discard remaining hand
	while not _hand.is_empty():
		_discard_pile.append(_hand.pop_back())
	_rebuild_hand_ui()

	_turn_banner.text = "%s TAKES ACTION!" % str(_lvl["boss_name"])
	_turn_banner.add_theme_color_override("font_color", Color(1.0, 0.42, 0.48))

	get_tree().create_timer(0.55).timeout.connect(_execute_boss_turn)


func _execute_boss_turn() -> void:
	if not active:
		return
	var boss_pos := _boss_anchor()
	var swarm_pos := _swarm_anchor()

	# Boss Block resets, Poison ticks first!
	_boss_block = 0
	if _boss_poison > 0:
		AudioEngine.play("poison", 1.1, -5.0)
		_boss_hp = maxi(0, _boss_hp - _boss_poison)
		_boss_hurt = 0.8
		_add_popup(boss_pos + Vector2(0.0, -135.0), "-%d VENOM" % _boss_poison, Color(0.42, 1.0, 0.50), 22)
		_boss_poison = maxi(0, _boss_poison - 1)
		if _boss_hp <= 0:
			AudioEngine.play("win", 1.0, -2.0)
			get_tree().create_timer(0.9).timeout.connect(func() -> void:
				if active:
					battle_won.emit(float(_player_hp) / float(maxi(_player_max_hp, 1)))
			)
			return

	var intents: Array = _lvl["intents"]
	var intent: Dictionary = intents[_intent_idx % intents.size()]
	var itype: String = str(intent["type"])
	_intent_idx += 1

	var hits: int = int(intent.get("hits", 1))
	var raw_val: int = int(intent.get("val", 0))
	if raw_val > 0:
		var dmg_per_hit: int = raw_val + _boss_fury
		_boss_lunge = 1.0
		_swarm_hurt = 1.0
		_shake = maxf(_shake, 10.0)
		AudioEngine.play("boss_hit", randf_range(0.92, 1.06), -2.5)
		for h in range(hits):
			var rem: int = dmg_per_hit
			if _player_block > 0:
				var abs_b: int = mini(_player_block, rem)
				_player_block -= abs_b
				rem -= abs_b
			if rem > 0:
				_player_hp = maxi(0, _player_hp - rem)
				_add_popup(swarm_pos + Vector2(randf_range(-25.0, 25.0), -110.0 - float(h) * 20.0), "-%d HP" % rem, Color(1.0, 0.30, 0.32), 23)
			else:
				_add_popup(swarm_pos + Vector2(0.0, -110.0 - float(h) * 20.0), "BLOCKED!", Color(0.42, 0.88, 1.0), 19)
			# Thorns retaliation!
			if _player_thorns > 0:
				_damage_boss(_player_thorns)
				_add_popup(boss_pos + Vector2(0.0, -90.0), "-%d THORNS!" % _player_thorns, Color(0.86, 0.48, 1.0), 18)

	if int(intent.get("block", 0)) > 0:
		var b_blk: int = int(intent["block"])
		_boss_block += b_blk
		AudioEngine.play("shield", 0.8, -4.0)
		_add_popup(boss_pos + Vector2(0.0, -150.0), "+%d BLOCK" % b_blk, Color(0.42, 0.86, 1.0), 20)

	if int(intent.get("fury", 0)) > 0:
		var bf: int = int(intent["fury"])
		_boss_fury += bf
		_add_popup(boss_pos + Vector2(0.0, -172.0), "+%d BOSS FURY!" % bf, Color(1.0, 0.50, 0.22), 19)

	if int(intent.get("weak", 0)) > 0:
		_player_weak += int(intent["weak"])
		_add_popup(swarm_pos + Vector2(0.0, -145.0), "WEAKENED!", Color(0.84, 0.56, 1.0), 19)

	# Decay turn-based statuses
	_boss_vuln = maxi(0, _boss_vuln - 1)
	_player_weak = maxi(0, _player_weak - 1)

	# Check Player Defeat or Thorns Victory!
	if _boss_hp <= 0:
		AudioEngine.play("win", 1.0, -2.0)
		get_tree().create_timer(0.9).timeout.connect(func() -> void:
			if active:
				battle_won.emit(float(_player_hp) / float(maxi(_player_max_hp, 1)))
		)
		return

	if _player_hp <= 0:
		AudioEngine.play("lose", 1.0, -2.5)
		_add_popup(swarm_pos + Vector2(-40.0, -120.0), "SWARM SCATTERED...", Color(1.0, 0.34, 0.38), 26)
		get_tree().create_timer(1.1).timeout.connect(func() -> void:
			if active:
				battle_lost.emit()
		)
		return

	get_tree().create_timer(0.65).timeout.connect(func() -> void:
		if active:
			_start_player_turn(false)
	)


func _process(delta: float) -> void:
	if not active:
		return
	_time += delta
	_swarm_lunge = maxf(0.0, _swarm_lunge - delta * 3.8)
	_boss_lunge = maxf(0.0, _boss_lunge - delta * 3.4)
	_swarm_hurt = maxf(0.0, _swarm_hurt - delta * 3.8)
	_boss_hurt = maxf(0.0, _boss_hurt - delta * 3.8)
	_apotheosis_beam = maxf(0.0, _apotheosis_beam - delta * 1.6)
	_shake = maxf(0.0, _shake - delta * 32.0)

	for i in range(_popups.size() - 1, -1, -1):
		var p: Dictionary = _popups[i]
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) >= float(p["life"]):
			_popups.remove_at(i)
			continue
		p["pos"] = p["pos"] + Vector2(0.0, -42.0) * delta

	for i in range(_slashes.size() - 1, -1, -1):
		var s: Dictionary = _slashes[i]
		s["age"] = float(s["age"]) + delta
		if float(s["age"]) >= float(s["life"]):
			_slashes.remove_at(i)

	_stage_canvas.queue_redraw()


func _add_popup(pos: Vector2, txt: String, col: Color, sz: int = 20) -> void:
	_popups.append({"pos": pos, "text": txt, "color": col, "size": sz, "age": 0.0, "life": 1.15})


func _swarm_anchor() -> Vector2:
	var sz := _stage_canvas.size
	return Vector2(sz.x * 0.26, sz.y * 0.78)


func _boss_anchor() -> Vector2:
	var sz := _stage_canvas.size
	return Vector2(sz.x * 0.74, sz.y * 0.78)


func _draw_stage() -> void:
	var sz := _stage_canvas.size
	var shake_off := Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)) if _shake > 0.2 else Vector2.ZERO
	var font: Font = ThemeDB.fallback_font

	# Side-view stone battle floor platform
	var floor_y: float = sz.y * 0.79
	var glow_c: Color = _lvl.get("col_glow", Color(1.0, 0.78, 0.28))
	_stage_canvas.draw_rect(Rect2(0.0, floor_y, sz.x, sz.y - floor_y), Color(0.07, 0.05, 0.11, 0.92), true)
	_stage_canvas.draw_line(Vector2(0.0, floor_y), Vector2(sz.x, floor_y), glow_c, 3.0)

	# Top Battle Title Banner
	if font:
		_stage_canvas.draw_string(font, Vector2(0.0, 34.0), "%s  —  BOSS DUEL" % str(_lvl.get("name", "")).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 20, Color(1.0, 0.90, 0.34))

	# Golden Apotheosis Sunbeam FX!
	if _apotheosis_beam > 0.02:
		var sp := _swarm_anchor() + Vector2(40.0, -70.0)
		var bp := _boss_anchor() + Vector2(0.0, -85.0)
		_stage_canvas.draw_line(sp, bp, Color(1.0, 0.92, 0.30, _apotheosis_beam * 0.55), 54.0 * _apotheosis_beam)
		_stage_canvas.draw_line(sp, bp, Color(1.0, 1.0, 0.90, _apotheosis_beam * 0.90), 18.0 * _apotheosis_beam)

	var sw_pos := _swarm_anchor() + Vector2(_swarm_lunge * 95.0, 0.0) + shake_off
	var bs_pos := _boss_anchor() + Vector2(-_boss_lunge * 95.0, 0.0) + shake_off

	_draw_rat_swarm_pyramid(sw_pos, font)
	_draw_boss(bs_pos, font)

	# Slash FX
	for s in _slashes:
		var p: float = clampf(float(s["age"]) / maxf(float(s["life"]), 0.01), 0.0, 1.0)
		var c: Color = s["color"]
		c.a = 1.0 - p
		var pos: Vector2 = s["pos"]
		var ang: float = float(s["ang"])
		var dir := Vector2(cos(ang), sin(ang)) * (45.0 + p * 25.0)
		_stage_canvas.draw_line(pos - dir, pos + dir, c, 7.0 * (1.0 - p * 0.5))
		_stage_canvas.draw_line(pos - dir * 0.8, pos + dir * 0.8, Color(1.0, 1.0, 1.0, c.a), 2.5)

	# Popups
	if font:
		for pop in _popups:
			var p: float = clampf(float(pop["age"]) / maxf(float(pop["life"]), 0.01), 0.0, 1.0)
			var c: Color = pop["color"]
			c.a = 1.0 - p * p
			var pos: Vector2 = pop["pos"]
			_stage_canvas.draw_string(font, pos + Vector2(2.0, 2.0), str(pop["text"]), HORIZONTAL_ALIGNMENT_CENTER, 220.0, int(pop["size"]), Color(0.0, 0.0, 0.0, c.a * 0.85))
			_stage_canvas.draw_string(font, pos, str(pop["text"]), HORIZONTAL_ALIGNMENT_CENTER, 220.0, int(pop["size"]), c)


func _draw_rat_swarm_pyramid(base: Vector2, font: Font) -> void:
	# Living stacked mound of side-profile rats scaled directly by your current HP & Swarm Size!
	var hp_frac: float = clampf(float(_player_hp) / float(maxi(_player_max_hp, 1)), 0.0, 1.0)
	var visible_rats: int = maxi(1, mini(38, int(ceil(float(_swarm_n) * maxf(hp_frac, 0.12)))))
	var tier: int = int(RatData.get_swarm_tier(_swarm_n)["tier"])

	# Radiant golden Apotheosis halo behind swarm at Tier 3+!
	if tier >= 2:
		var halo_c := Color(1.0, 0.88, 0.25, 0.14 + float(tier - 1) * 0.08)
		_stage_canvas.draw_circle(base + Vector2(0.0, -76.0), 68.0 + float(tier) * 14.0, halo_c)

	# Draw stacked rows of writhing rats
	var drawn: int = 0
	var row: int = 0
	var apex := base + Vector2(0.0, -40.0)
	while drawn < visible_rats:
		var row_cap: int = maxi(1, 7 - row)
		var in_row: int = mini(row_cap, visible_rats - drawn)
		for col_i in range(in_row):
			var ox: float = (float(col_i) - float(in_row - 1) * 0.5) * 26.0 + sin(_time * 5.0 + float(drawn) * 1.3) * 3.0
			var oy: float = -12.0 - float(row) * 20.0 + absf(sin(_time * 6.5 + float(drawn))) * -3.5
			var rp := base + Vector2(ox, oy)
			var is_apex: bool = (drawn == visible_rats - 1)
			var body_c := Color(0.86, 0.82, 0.90) if is_apex else Color(0.46 + fmod(float(drawn) * 0.11, 0.22), 0.42, 0.50)
			if _swarm_hurt > 0.1:
				body_c = body_c.lerp(Color(1.0, 0.25, 0.25), _swarm_hurt)
			var rs: float = 1.35 if is_apex else 0.95
			# Side-view rat silhouette facing right!
			_stage_canvas.draw_line(rp + Vector2(-10.0 * rs, 2.0), rp + Vector2(-24.0 * rs, -2.0 + sin(_time * 9.0 + float(drawn)) * 4.0), Color(0.90, 0.56, 0.64), 2.6 * rs)
			_stage_canvas.draw_circle(rp, 10.5 * rs, body_c)
			_stage_canvas.draw_circle(rp + Vector2(9.0 * rs, -3.0 * rs), 7.2 * rs, body_c.lightened(0.08))
			_stage_canvas.draw_circle(rp + Vector2(5.0 * rs, -9.5 * rs), 4.2 * rs, Color(0.88, 0.58, 0.64))
			_stage_canvas.draw_circle(rp + Vector2(15.5 * rs, -2.0 * rs), 2.4 * rs, Color(0.95, 0.58, 0.68))
			_stage_canvas.draw_circle(rp + Vector2(11.5 * rs, -5.0 * rs), 2.2 * rs, Color(1.0, 0.92, 0.28) if is_apex else Color(1.0, 0.30, 0.34))
			if is_apex:
				apex = rp
				# Golden Crown Halo above Alpha Rat!
				_stage_canvas.draw_arc(rp + Vector2(4.0, -24.0), 15.0, 0.0, TAU, 24, Color(1.0, 0.90, 0.28), 3.0, true)
			drawn += 1
		row += 1

	# Shield bubble when Block > 0!
	if _player_block > 0:
		_stage_canvas.draw_arc(base + Vector2(0.0, -64.0), 96.0, -PI * 0.85, PI * 0.15, 28, Color(0.32, 0.88, 1.0, 0.78), 5.0, true)

	# Swarm HP Bar & Badges below base
	_draw_hp_bar(base + Vector2(-110.0, 14.0), 220.0, _player_hp, _player_max_hp, _player_block, Color(0.32, 0.96, 0.54), "RAT SWARM (%d)" % _swarm_n, font)
	var buffs: PackedStringArray = []
	if _player_fury > 0:
		buffs.append("FURY +%d" % _player_fury)
	if _player_thorns > 0:
		buffs.append("THORNS %d" % _player_thorns)
	if _player_weak > 0:
		buffs.append("WEAK (%d)" % _player_weak)
	if font and buffs.size() > 0:
		_stage_canvas.draw_string(font, base + Vector2(-120.0, 56.0), "  |  ".join(buffs), HORIZONTAL_ALIGNMENT_CENTER, 240.0, 12, Color(1.0, 0.84, 0.30))
	var _u := apex


func _draw_boss(base: Vector2, font: Font) -> void:
	var bid: String = str(_lvl.get("boss_id", "moustrap"))
	var bob: float = sin(_time * 2.8) * 6.0
	var c: Vector2 = base + Vector2(0.0, -96.0 + bob)
	var tint := Color(1.0, 1.0, 1.0).lerp(Color(1.0, 0.30, 0.30), _boss_hurt)

	match bid:
		"moustrap":
			# Giant Gothic Clockwork Moustrap Boss!
			_stage_canvas.draw_rect(Rect2(c.x - 84.0, c.y + 32.0, 168.0, 56.0), Color(0.58, 0.38, 0.20) * tint, true)
			_stage_canvas.draw_rect(Rect2(c.x - 84.0, c.y + 32.0, 168.0, 56.0), Color(0.92, 0.74, 0.30), false, 3.0)
			# Giant Steel Spring Jaw arching over top!
			_stage_canvas.draw_arc(c + Vector2(10.0, 32.0), 76.0, PI * 1.05, PI * 1.95, 24, Color(0.80, 0.84, 0.90) * tint, 11.0)
			# Evil glowing red eyes + golden monocle!
			_stage_canvas.draw_circle(c + Vector2(-28.0, 52.0), 11.0, Color(1.0, 0.22, 0.22))
			_stage_canvas.draw_circle(c + Vector2(14.0, 52.0), 11.0, Color(1.0, 0.22, 0.22))
			_stage_canvas.draw_arc(c + Vector2(-28.0, 52.0), 15.0, 0.0, TAU, 20, Color(1.0, 0.86, 0.24), 3.0)
		"chef":
			# Towering Maniacal Chef Cleaver!
			_stage_canvas.draw_rect(Rect2(c.x - 56.0, c.y - 10.0, 112.0, 102.0), Color(0.92, 0.90, 0.88) * tint, true)
			_stage_canvas.draw_circle(c + Vector2(0.0, -34.0), 38.0, Color(0.95, 0.74, 0.62) * tint)
			# Giant white chef toque hat!
			_stage_canvas.draw_rect(Rect2(c.x - 36.0, c.y - 106.0, 72.0, 46.0), Color(0.98, 0.98, 1.0) * tint, true)
			_stage_canvas.draw_circle(c + Vector2(-22.0, -104.0), 22.0, Color(0.98, 0.98, 1.0) * tint)
			_stage_canvas.draw_circle(c + Vector2(0.0, -112.0), 25.0, Color(0.98, 0.98, 1.0) * tint)
			_stage_canvas.draw_circle(c + Vector2(22.0, -104.0), 22.0, Color(0.98, 0.98, 1.0) * tint)
			# Giant Gleaming Cleaver!
			_stage_canvas.draw_rect(Rect2(c.x - 102.0, c.y - 44.0, 44.0, 68.0), Color(0.84, 0.88, 0.95) * tint, true)
			_stage_canvas.draw_circle(c + Vector2(-90.0, -32.0), 5.0, Color(0.15, 0.12, 0.18))
			_stage_canvas.draw_circle(c + Vector2(-14.0, -36.0), 6.0, Color(1.0, 0.25, 0.18))
			_stage_canvas.draw_circle(c + Vector2(12.0, -36.0), 6.0, Color(1.0, 0.25, 0.18))
		"felinus":
			# Archbishop Felinus IX (Cat Inquisitor!)
			var robe := PackedVector2Array([c + Vector2(-64.0, 92.0), c + Vector2(64.0, 92.0), c + Vector2(44.0, -24.0), c + Vector2(-44.0, -24.0)])
			_stage_canvas.draw_colored_polygon(robe, Color(0.46, 0.14, 0.68) * tint)
			_stage_canvas.draw_polyline(robe, Color(1.0, 0.84, 0.26), 3.0)
			# Cat head + pointed ears
			_stage_canvas.draw_circle(c + Vector2(0.0, -48.0), 38.0, Color(0.76, 0.72, 0.82) * tint)
			_stage_canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-34.0, -68.0), c + Vector2(-14.0, -82.0), c + Vector2(-28.0, -108.0)]), Color(0.72, 0.66, 0.78) * tint)
			_stage_canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(34.0, -68.0), c + Vector2(14.0, -82.0), c + Vector2(28.0, -108.0)]), Color(0.72, 0.66, 0.78) * tint)
			# Ornate Gold Bishop Miter!
			_stage_canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-24.0, -78.0), c + Vector2(24.0, -78.0), c + Vector2(0.0, -138.0)]), Color(1.0, 0.84, 0.26) * tint)
			# Glowing violet feline eyes!
			_stage_canvas.draw_circle(c + Vector2(-14.0, -50.0), 7.5, Color(0.95, 0.30, 1.0))
			_stage_canvas.draw_circle(c + Vector2(14.0, -50.0), 7.5, Color(0.95, 0.30, 1.0))
		_:
			# Final Boss: THE GRAND DEMIURGE (Spinning Golden Celestial Seraph!)
			for wi in range(3):
				var wing_y: float = -35.0 + float(wi) * 32.0
				var flap: float = sin(_time * 4.5 + float(wi)) * 14.0
				_stage_canvas.draw_line(c + Vector2(-20.0, wing_y), c + Vector2(-115.0, wing_y - 26.0 + flap), Color(1.0, 0.90, 0.42) * tint, 11.0)
				_stage_canvas.draw_line(c + Vector2(20.0, wing_y), c + Vector2(115.0, wing_y - 26.0 + flap), Color(1.0, 0.90, 0.42) * tint, 11.0)
			# Spinning Ophanim Halo Rings!
			_stage_canvas.draw_arc(c + Vector2(0.0, -10.0), 78.0, _time * 1.2, _time * 1.2 + TAU * 0.85, 32, Color(1.0, 0.88, 0.28) * tint, 5.0, true)
			_stage_canvas.draw_arc(c + Vector2(0.0, -10.0), 54.0, -_time * 1.8, -_time * 1.8 + TAU * 0.80, 28, Color(0.95, 0.98, 1.0) * tint, 4.0, true)
			# Radiant Central Eye
			_stage_canvas.draw_circle(c + Vector2(0.0, -10.0), 30.0, Color(1.0, 0.96, 0.82) * tint)
			_stage_canvas.draw_circle(c + Vector2(0.0, -10.0), 14.0, Color(1.0, 0.56, 0.14))
			_stage_canvas.draw_circle(c + Vector2(0.0, -10.0), 6.0, Color(0.10, 0.04, 0.14))

	# Boss Intent Telegraph Floating Box!
	var intents: Array = _lvl.get("intents", [])
	if intents.size() > 0 and font:
		var intent: Dictionary = intents[_intent_idx % intents.size()]
		var lbl: String = str(intent.get("label", "STRIKE"))
		var val: int = int(intent.get("val", 0))
		var hits: int = int(intent.get("hits", 1))
		var blk: int = int(intent.get("block", 0))
		var desc := lbl
		if val > 0:
			var eff := val + _boss_fury
			desc += "  %d DMG" % eff if hits <= 1 else "  %dx%d DMG" % [eff, hits]
		if blk > 0:
			desc += "  +%d BLK" % blk
		var ibox := Rect2(c.x - 125.0, c.y - 168.0, 250.0, 30.0)
		var icol := Color(1.0, 0.34, 0.34) if val > 0 else Color(0.38, 0.86, 1.0)
		_stage_canvas.draw_rect(ibox, Color(0.10, 0.04, 0.16, 0.92), true)
		_stage_canvas.draw_rect(ibox, icol, false, 2.2)
		_stage_canvas.draw_string(font, Vector2(ibox.position.x, ibox.position.y + 20.0), "INTENT: " + desc, HORIZONTAL_ALIGNMENT_CENTER, ibox.size.x, 12, icol)

	# Boss HP Bar + Statuses below base
	_draw_hp_bar(base + Vector2(-120.0, 14.0), 240.0, _boss_hp, _boss_max_hp, _boss_block, Color(0.98, 0.28, 0.36), str(_lvl.get("boss_name", "BOSS")), font)
	var b_stats: PackedStringArray = []
	if _boss_poison > 0:
		b_stats.append("VENOM %d" % _boss_poison)
	if _boss_vuln > 0:
		b_stats.append("VULNERABLE (%d)" % _boss_vuln)
	if _boss_fury > 0:
		b_stats.append("FURY +%d" % _boss_fury)
	if font and b_stats.size() > 0:
		_stage_canvas.draw_string(font, base + Vector2(-125.0, 56.0), "  |  ".join(b_stats), HORIZONTAL_ALIGNMENT_CENTER, 250.0, 12, Color(0.45, 1.0, 0.56))


func _draw_hp_bar(pos: Vector2, w: float, hp: int, max_hp: int, blk: int, fill_c: Color, title: String, font: Font) -> void:
	var r := Rect2(pos.x, pos.y, w, 24.0)
	_stage_canvas.draw_rect(r, Color(0.09, 0.06, 0.14), true)
	var frac: float = clampf(float(hp) / float(maxi(max_hp, 1)), 0.0, 1.0)
	_stage_canvas.draw_rect(Rect2(pos.x + 2.0, pos.y + 2.0, (w - 4.0) * frac, 20.0), fill_c, true)
	_stage_canvas.draw_rect(r, Color(0.36, 0.88, 1.0) if blk > 0 else Color(0.95, 0.84, 0.36), false, 2.2)
	if font:
		var txt := "%s  %d/%d%s" % [title, hp, max_hp, ("  [BLK %d]" % blk) if blk > 0 else ""]
		_stage_canvas.draw_string(font, Vector2(pos.x, pos.y + 17.0), txt, HORIZONTAL_ALIGNMENT_CENTER, w, 12, Color(1.0, 1.0, 1.0))
