extends Control
## Master Scene Controller for Quiet Desk: A Minimalist Soundscape Game.
## Connects OfficeScene (18 interactive visual objects), RoomAudio (18 live spatial sound loops),
## MinimalHud (soundscape chips & mixer drawer), and SfxPlayer (tactile relief chimes).

var office: OfficeScene
var hud: MinimalHud
var _celebrated_minimalism: bool = false

const LIGHT_LABELS := ["Auto", "Morning", "Golden", "Evening"]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	office = OfficeScene.new()
	office.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(office)

	hud = MinimalHud.new()
	add_child(hud)

	office.object_clicked.connect(_on_toggle_object)
	hud.toggle_object_requested.connect(_on_toggle_object)
	hud.preset_requested.connect(_on_preset_requested)
	hud.waves_toggled.connect(func(on: bool) -> void:
		office.show_sound_waves = on
	)
	hud.light_mode_cycled.connect(_on_cycle_light)
	hud.save_requested.connect(func() -> void:
		RoomAudio.save_soundscape()
		SfxPlayer.play("restore_tap", 1.15, 0.65)
		hud.show_toast("Saved your minimalist room soundscape.")
	)
	hud.load_requested.connect(func() -> void:
		if RoomAudio.load_soundscape():
			SfxPlayer.play("sanctuary_bowl", 1.0, 0.55)
			hud.show_toast("Restored your saved minimalist soundscape.")
		else:
			hud.show_toast("No saved soundscape yet — sculpt your room and click Save My Mix.")
	)

	hud.show_toast("Click noisy objects in your home office to clear them and quiet the room.", 5.5)


func _on_toggle_object(oid: String) -> void:
	var was_clutter_left: int = RoomAudio.get_active_clutter_count()
	var now_on: bool = RoomAudio.toggle_object(oid)
	var obj: Dictionary = RoomData.get_obj(oid)
	office.spawn_declutter_poof(oid, now_on)

	if not now_on:
		var calm: float = RoomAudio.get_calmness()
		SfxPlayer.play_declutter_relief(calm)
		var msg: String = String(obj.get("remove_msg", "Cleared from your room."))
		# Celebrate the exact moment the final noisy clutter object disappears!
		if was_clutter_left > 0 and RoomAudio.get_active_clutter_count() == 0:
			_celebrated_minimalism = true
			SfxPlayer.play("sanctuary_bowl", 1.0, 0.85)
			hud.show_toast("All harsh noise cleared. Enjoy your quiet desk — or mix calm sounds in the Mixer.", 5.8)
		else:
			hud.show_toast(msg)
	else:
		_celebrated_minimalism = false
		SfxPlayer.play("restore_tap", 1.0, 0.65)
		hud.show_toast("Placed %s back into the room." % String(obj.get("name", "object")))


func _on_preset_requested(preset_id: String) -> void:
	RoomAudio.apply_preset(preset_id)
	if preset_id == "chaotic":
		_celebrated_minimalism = false
		SfxPlayer.play("restore_tap", 0.85, 0.65)
		hud.show_toast("Reset to the busy, noisy home office.")
	elif preset_id == "pure_silence":
		SfxPlayer.play("sanctuary_bowl", 1.0, 0.72)
		hud.show_toast("Pure sunlit silence.")
	else:
		SfxPlayer.play("sanctuary_bowl", 1.08, 0.65)
		hud.show_toast("Curated minimalist soundscape loaded.")


func _on_cycle_light() -> void:
	office.light_mode = (office.light_mode + 1) % LIGHT_LABELS.size()
	hud.set_light_label(String(LIGHT_LABELS[office.light_mode]))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke: InputEventKey = event as InputEventKey
		match ke.keycode:
			KEY_H:
				SfxPlayer.play("ui_tap")
				hud.set_pure_hidden(not hud.is_pure_hidden())
				get_viewport().set_input_as_handled()
			KEY_M:
				hud.toggle_drawer()
				get_viewport().set_input_as_handled()
			KEY_L:
				SfxPlayer.play("ui_tap")
				_on_cycle_light()
				get_viewport().set_input_as_handled()
			KEY_W:
				SfxPlayer.play("ui_tap")
				office.show_sound_waves = not office.show_sound_waves
				hud.set_waves_enabled(office.show_sound_waves)
				get_viewport().set_input_as_handled()
			KEY_R:
				_on_preset_requested("chaotic")
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				if hud.is_pure_hidden():
					hud.set_pure_hidden(false)
					get_viewport().set_input_as_handled()
