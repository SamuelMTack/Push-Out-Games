class_name ShadowState
extends RefCounted
## Tamagotchi Companion Vitality, Bond, Shared Aging Across 6 Life Chapters,
## Shadow-Puppet Mastery, Personality Evolution, Memory Journal & Save/Load.

signal stage_changed(new_stage: Dictionary)
signal trick_unlocked(trick: Dictionary)

const SAVE_PATH := "user://my_shadow_save.json"

var shadow_name: String = "Luma"
var age_years: float = 6.0
var generation: int = 1
var time_pace: int = 1  # 0=Gentle (1yr/90s), 1=Story (1yr/38s), 2=Real-ish (1yr/10m), 3=Paused

# Tamagotchi Companion Needs (0..100) + Lifelong Bond & Shadow Motes currency
var nourishment: float = 82.0
var joy: float = 78.0
var energy: float = 88.0
var bond: float = 12.0
var shadow_motes: int = 24
var is_napping: bool = false
var sun_angle: float = 0.28  # -1.0 (morning left) .. +1.0 (late afternoon right)

# Training & Shadow-Puppet Forms
var train_level: int = 0
var train_xp: float = 0.0
var active_form: String = "normal"

# Emergent Personality shaped by Talk replies
var traits: Dictionary = {
	"playful": 1,
	"gentle": 1,
	"curious": 1,
	"wise": 1,
}

# Cherished Memory Scrapbook entries: [{"age": 6, "text": "..."}]
var memories: Array = []
var _last_stage_idx: int = 0
var _last_save_unix: float = 0.0


func _init() -> void:
	add_memory("Met %s on the sunlit afternoon floorboards." % shadow_name)


func get_stage() -> Dictionary:
	return ShadowData.get_stage_for_age(age_years)


func get_stage_idx() -> int:
	return ShadowData.get_stage_index_for_age(age_years)


func get_dominant_personality() -> String:
	var best_k: String = "gentle"
	var best_v: int = -1
	for k in ["playful", "gentle", "curious", "wise"]:
		var v: int = int(traits.get(k, 0))
		if v > best_v:
			best_v = v
			best_k = k
	return best_k.capitalize()


func get_mood_label() -> String:
	if is_napping:
		return "Napping Peacefully"
	if nourishment < 28.0:
		return "Peckish for Dusk"
	if energy < 25.0:
		return "Sleepy & Heavy-Lidded"
	if joy > 82.0 and bond > 40.0:
		return "Radiantly Happy"
	if joy > 62.0:
		return "Playful & Warm"
	if joy < 32.0:
		return "Wishing to Play"
	return "Content & Close"


func get_xp_for_next_trick() -> float:
	return 30.0 + float(train_level) * 18.0


func is_trick_unlocked(trick_id: String) -> bool:
	for tr in ShadowData.TRICKS:
		if String(tr["id"]) == trick_id:
			return train_level >= int(tr["req_lvl"])
	return false


func add_memory(text: String) -> void:
	var age_i: int = int(floor(age_years))
	if not memories.is_empty():
		var last_m: Dictionary = memories[memories.size() - 1]
		if String(last_m.get("text", "")) == text:
			return
	memories.append({"age": age_i, "text": text})
	if memories.size() > 36:
		memories.pop_front()


func step(delta: float) -> void:
	# Gentle aging progression according to chosen Time Pace
	var years_per_sec: float = 0.0
	if time_pace == 0:
		years_per_sec = 1.0 / 90.0
	elif time_pace == 1:
		years_per_sec = 1.0 / 38.0
	elif time_pace == 2:
		years_per_sec = 1.0 / 600.0
	age_years = minf(99.0, age_years + years_per_sec * delta)

	# Detect Life Chapter transition!
	var new_idx: int = get_stage_idx()
	if new_idx != _last_stage_idx:
		_last_stage_idx = new_idx
		var st: Dictionary = get_stage()
		add_memory("Entered %s together: %s" % [String(st["title"]), String(st["milestone"])])
		bond += 12.0
		shadow_motes += 15
		stage_changed.emit(st)

	# Gentle cozy Tamagotchi vitality drift (forgiving, never harsh!)
	if is_napping:
		energy = minf(100.0, energy + delta * 5.8)
		nourishment = maxf(18.0, nourishment - delta * 0.16)
		joy = minf(100.0, joy + delta * 0.45)
		bond += delta * 0.08
	else:
		nourishment = maxf(12.0, nourishment - delta * 0.42)
		joy = maxf(15.0, joy - delta * 0.28)
		energy = maxf(12.0, energy - delta * 0.22)
		if nourishment > 50.0 and joy > 50.0:
			bond += delta * 0.05


func feed(treat_id: String) -> Dictionary:
	var t: Dictionary = ShadowData.get_treat(treat_id)
	var cost: int = int(t["cost"])
	if shadow_motes < cost:
		return {"ok": false, "msg": "Need %d Shadow Motes (play or train to gather more!)." % cost}
	shadow_motes -= cost
	nourishment = minf(100.0, nourishment + float(t["nourish"]))
	joy = minf(100.0, joy + float(t["joy"]))
	energy = minf(100.0, energy + float(t["energy"]))
	bond += float(t["bond"])
	if treat_id == "star_mallow":
		add_memory("Shared a toasted Starlight Marshmallow with %s." % shadow_name)
	elif treat_id == "rain_tea":
		add_memory("Sipped warm Raindrop Puddle Tea together.")
	return {"ok": true, "treat": t}


func pet_shadow() -> void:
	joy = minf(100.0, joy + 5.5)
	bond += 1.6
	shadow_motes += 1


func apply_talk_choice(choice: Dictionary) -> void:
	var tr: String = String(choice.get("trait", "gentle"))
	traits[tr] = int(traits.get(tr, 0)) + 1
	joy = minf(100.0, joy + float(choice.get("joy", 10.0)))
	bond += float(choice.get("bond", 10.0))
	shadow_motes += 4


func apply_training_result(hits: int) -> Dictionary:
	energy = maxf(10.0, energy - 11.0)
	var gained_xp: float = 10.0 + float(hits) * 12.0
	var gained_motes: int = 5 + hits * 4
	train_xp += gained_xp
	shadow_motes += gained_motes
	joy = minf(100.0, joy + 6.0 + float(hits) * 3.0)
	bond += 4.0 + float(hits) * 2.5

	var unlocked_new: Dictionary = {}
	var max_lvl: int = ShadowData.TRICKS.size() - 1
	while train_level < max_lvl and train_xp >= get_xp_for_next_trick():
		train_xp -= get_xp_for_next_trick()
		train_level += 1
		var tr: Dictionary = ShadowData.TRICKS[train_level]
		active_form = String(tr["id"])
		unlocked_new = tr
		add_memory("%s mastered the %s shadow-puppet form!" % [shadow_name, String(tr["name"])])
		trick_unlocked.emit(tr)

	return {"xp": gained_xp, "motes": gained_motes, "unlocked": unlocked_new}


func apply_play_reward(score: int, game_name: String) -> Dictionary:
	energy = maxf(10.0, energy - 12.0)
	var motes_g: int = 6 + score * 3
	var joy_g: float = minf(36.0, 12.0 + float(score) * 3.5)
	var bond_g: float = 4.0 + float(score) * 1.4
	shadow_motes += motes_g
	joy = minf(100.0, joy + joy_g)
	bond += bond_g
	if score >= 5:
		add_memory("Laughed together playing %s (score %d)." % [game_name, score])
	return {"motes": motes_g, "joy": joy_g, "bond": bond_g}


func start_next_generation() -> void:
	generation += 1
	age_years = 6.0
	_last_stage_idx = 0
	nourishment = 88.0
	joy = 86.0
	energy = 92.0
	is_napping = false
	shadow_motes += 30
	add_memory("Passed the afternoon lantern into Generation %d — a new childhood begins." % generation)
	save_game()


func save_game() -> void:
	_last_save_unix = Time.get_unix_time_from_system()
	var data := {
		"shadow_name": shadow_name,
		"age_years": age_years,
		"generation": generation,
		"time_pace": time_pace,
		"nourishment": nourishment,
		"joy": joy,
		"energy": energy,
		"bond": bond,
		"shadow_motes": shadow_motes,
		"is_napping": is_napping,
		"sun_angle": sun_angle,
		"train_level": train_level,
		"train_xp": train_xp,
		"active_form": active_form,
		"traits": traits,
		"memories": memories,
		"last_save_unix": _last_save_unix,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_game() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return {}
	var d: Dictionary = parsed as Dictionary
	shadow_name = String(d.get("shadow_name", shadow_name))
	age_years = clampf(float(d.get("age_years", 6.0)), 6.0, 99.0)
	generation = maxi(1, int(d.get("generation", 1)))
	time_pace = clampi(int(d.get("time_pace", 1)), 0, 3)
	nourishment = clampf(float(d.get("nourishment", 80.0)), 12.0, 100.0)
	joy = clampf(float(d.get("joy", 78.0)), 15.0, 100.0)
	energy = clampf(float(d.get("energy", 85.0)), 12.0, 100.0)
	bond = maxf(0.0, float(d.get("bond", 12.0)))
	shadow_motes = maxi(0, int(d.get("shadow_motes", 20)))
	is_napping = bool(d.get("is_napping", false))
	sun_angle = clampf(float(d.get("sun_angle", 0.28)), -1.0, 1.0)
	train_level = clampi(int(d.get("train_level", 0)), 0, ShadowData.TRICKS.size() - 1)
	train_xp = maxf(0.0, float(d.get("train_xp", 0.0)))
	active_form = String(d.get("active_form", "normal"))
	if not is_trick_unlocked(active_form):
		active_form = "normal"

	var tr_d: Variant = d.get("traits", null)
	if tr_d is Dictionary:
		for k in (tr_d as Dictionary).keys():
			traits[String(k)] = int((tr_d as Dictionary)[k])
	var mem_a: Variant = d.get("memories", null)
	if mem_a is Array and not (mem_a as Array).is_empty():
		memories = (mem_a as Array).duplicate(true)

	_last_stage_idx = get_stage_idx()

	# Gentle real-time offline passage (never cruel: restores rest, ages gently up to 3 years max)
	var prev_u: float = float(d.get("last_save_unix", 0.0))
	var now_u: float = Time.get_unix_time_from_system()
	if prev_u > 1000.0 and now_u > prev_u + 120.0:
		var elapsed_min: float = minf((now_u - prev_u) / 60.0, 1440.0)
		var aged: float = 0.0
		if time_pace != 3:
			aged = minf(3.0, elapsed_min * 0.015)
			age_years = minf(99.0, age_years + aged)
			_last_stage_idx = get_stage_idx()
		energy = minf(100.0, energy + elapsed_min * 0.4)
		nourishment = maxf(35.0, nourishment - elapsed_min * 0.08)
		joy = maxf(40.0, joy - elapsed_min * 0.05)
		var bonus_motes: int = clampi(int(elapsed_min * 0.25), 2, 25)
		shadow_motes += bonus_motes
		return {"elapsed_min": elapsed_min, "aged": aged, "motes": bonus_motes}
	return {}
