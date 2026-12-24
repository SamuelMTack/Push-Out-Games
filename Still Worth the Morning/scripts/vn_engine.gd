class_name VnEngine
extends RefCounted
## Stateful Visual Novel Narrative Engine for Still Worth the Morning.
## Manages progression, variable interpolation, Heart Virtues, keepsakes,
## character bonds, backlog history, ending resolution, and full JSON save/load.

var nodes: Dictionary = {}
var current_node_id: String = "ch1_start"
var player_name: String = "Rowan"

# Persistent stage state (survives across lines that omit bg/music/chars)
var current_chapter: int = 1
var current_chapter_title: String = "Chapter I — The Kettle Still Whistles"
var current_bg: String = "teahouse"
var current_music: String = "morning"
var current_chars: Dictionary = {}

# Heart Virtues & Character Bonds
var stats: Dictionary = {
	"compassion": 1,
	"honesty": 1,
	"warmth": 1,
}
var bonds: Dictionary = {
	"pip": 1,
	"maren": 1,
	"soren": 1,
	"echo": 1,
}
var keepsakes: Array[String] = []
var backlog: Array[Dictionary] = []


func _init() -> void:
	nodes = StoryData.get_story_nodes()


func start_new(custom_name: String = "Rowan") -> Dictionary:
	var trimmed: String = custom_name.strip_edges()
	player_name = trimmed if not trimmed.is_empty() else "Rowan"
	current_node_id = "ch1_start"
	current_chapter = 1
	current_chapter_title = "Chapter I — The Kettle Still Whistles"
	current_bg = "teahouse"
	current_music = "morning"
	current_chars = {}
	stats = {"compassion": 1, "honesty": 1, "warmth": 1}
	bonds = {"pip": 1, "maren": 1, "soren": 1, "echo": 1}
	keepsakes.clear()
	backlog.clear()
	return enter_node(current_node_id, true)


func enter_node(node_id: String, record_history: bool = true) -> Dictionary:
	if not nodes.has(node_id):
		return {}
	current_node_id = node_id
	var node: Dictionary = nodes[node_id]

	if node.has("chapter"):
		current_chapter = int(node["chapter"])
	if node.has("chapter_title"):
		current_chapter_title = String(node["chapter_title"])
	if node.has("bg"):
		current_bg = String(node["bg"])
		GameSettings.unlock_bg(current_bg)
	if node.has("music"):
		current_music = String(node["music"])
	if node.has("chars"):
		current_chars = (node["chars"] as Dictionary).duplicate(true)

	var newly_awarded_keepsake: String = ""
	if node.has("keepsake"):
		var k_id: String = String(node["keepsake"])
		if not keepsakes.has(k_id):
			keepsakes.append(k_id)
			newly_awarded_keepsake = k_id
		GameSettings.unlock_keepsake(k_id)

	GameSettings.mark_node_seen(node_id)

	var speaker_id: String = String(node.get("speaker", "narrator"))
	var speaker_name: String = format_speaker_name(speaker_id)
	var line_text: String = format_text(String(node.get("text", "")))

	if record_history and not line_text.is_empty():
		backlog.append({
			"speaker_id": speaker_id,
			"speaker_name": speaker_name,
			"text": line_text,
		})
		if backlog.size() > 260:
			backlog.remove_at(0)

	return {
		"node_id": node_id,
		"node": node,
		"speaker_id": speaker_id,
		"speaker_name": speaker_name,
		"text": line_text,
		"new_keepsake": newly_awarded_keepsake,
	}


func advance() -> Dictionary:
	if not nodes.has(current_node_id):
		return {}
	var node: Dictionary = nodes[current_node_id]
	if node.has("choices"):
		return {}
	if bool(node.get("resolve_ending", false)):
		var target: String = resolve_ending_node()
		return enter_node(target, true)
	if node.has("ending"):
		return {"finished_ending": String(node["ending"])}
	var nxt: String = String(node.get("next", ""))
	if nxt.is_empty():
		return {}
	return enter_node(nxt, true)


func select_choice(choice_idx: int) -> Dictionary:
	if not nodes.has(current_node_id):
		return {}
	var node: Dictionary = nodes[current_node_id]
	if not node.has("choices"):
		return {}
	var choices: Array = node["choices"]
	if choice_idx < 0 or choice_idx >= choices.size():
		return {}
	var choice: Dictionary = choices[choice_idx]

	var choice_text: String = format_text(String(choice.get("text", "")))
	backlog.append({
		"speaker_id": "player",
		"speaker_name": player_name + " (Choice)",
		"text": choice_text,
	})

	if choice.has("effects") and choice["effects"] is Dictionary:
		var eff: Dictionary = choice["effects"]
		for k in eff.keys():
			var key_str: String = String(k)
			var delta: int = int(eff[k])
			if stats.has(key_str):
				stats[key_str] = int(stats[key_str]) + delta
			elif bonds.has(key_str):
				bonds[key_str] = int(bonds[key_str]) + delta

	var nxt: String = String(choice.get("next", ""))
	if nxt.is_empty():
		return {}
	return enter_node(nxt, true)


func resolve_ending_node() -> String:
	var comp: int = int(stats.get("compassion", 0))
	var hon: int = int(stats.get("honesty", 0))
	var warm: int = int(stats.get("warmth", 0))
	# Ending II (Keeper of the Open Hearth): Warmth & Found Family lead
	if warm >= 8 and warm >= hon and (warm >= comp - 2):
		return "end_hearth_01"
	# Ending I (The Golden Seam — True Ending): Deep Honesty paired with Self-Compassion
	if hon >= 9 and comp >= 9:
		return "end_golden_01"
	# Ending III (Gentle Horizons): Soft introspective Self-Compassion & Peace
	if comp >= warm and comp >= hon:
		return "end_horizons_01"
	if warm >= hon:
		return "end_hearth_01"
	return "end_golden_01"


func format_text(raw: String) -> String:
	return raw.replace("{name}", player_name)


func format_speaker_name(speaker_id: String) -> String:
	if not StoryData.CHARACTERS.has(speaker_id):
		return ""
	var raw_name: String = String(StoryData.CHARACTERS[speaker_id]["name"])
	return format_text(raw_name)


func serialize() -> Dictionary:
	var snippet: String = ""
	if nodes.has(current_node_id):
		snippet = format_text(String(nodes[current_node_id].get("text", "")))
		if snippet.length() > 74:
			snippet = snippet.substr(0, 71) + "..."
	return {
		"node_id": current_node_id,
		"player_name": player_name,
		"chapter": current_chapter,
		"chapter_title": current_chapter_title,
		"bg": current_bg,
		"music": current_music,
		"chars": current_chars.duplicate(true),
		"stats": stats.duplicate(true),
		"bonds": bonds.duplicate(true),
		"keepsakes": keepsakes.duplicate(),
		"backlog": backlog.slice(maxi(0, backlog.size() - 60)),
		"snippet": snippet,
	}


func deserialize(data: Dictionary) -> Dictionary:
	player_name = String(data.get("player_name", "Rowan"))
	current_node_id = String(data.get("node_id", "ch1_start"))
	if not nodes.has(current_node_id):
		current_node_id = "ch1_start"
	current_chapter = int(data.get("chapter", 1))
	current_chapter_title = String(data.get("chapter_title", "Chapter I — The Kettle Still Whistles"))
	current_bg = String(data.get("bg", "teahouse"))
	current_music = String(data.get("music", "morning"))
	current_chars = (data.get("chars", {}) as Dictionary).duplicate(true)

	var st: Variant = data.get("stats", {})
	if st is Dictionary:
		stats = {"compassion": int((st as Dictionary).get("compassion", 1)), "honesty": int((st as Dictionary).get("honesty", 1)), "warmth": int((st as Dictionary).get("warmth", 1))}
	var bd: Variant = data.get("bonds", {})
	if bd is Dictionary:
		bonds = {"pip": int((bd as Dictionary).get("pip", 1)), "maren": int((bd as Dictionary).get("maren", 1)), "soren": int((bd as Dictionary).get("soren", 1)), "echo": int((bd as Dictionary).get("echo", 1))}

	keepsakes.clear()
	for k in data.get("keepsakes", []):
		keepsakes.append(String(k))

	backlog.clear()
	for entry in data.get("backlog", []):
		if entry is Dictionary:
			backlog.append((entry as Dictionary).duplicate(true))

	return enter_node(current_node_id, false)
