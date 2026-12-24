class_name ChessEngine
extends RefCounted
## Complete Chess + Tactical RPG Rules Engine & Alpha-Beta AI for Crownfall RPG Chess.
## Supports authentic chess rules (Castling, En Passant, Promotion, Check/Checkmate/Stalemate),
## per-piece XP & Leveling (Lv 1-5), 1-Hit Shields, Stuns, 6 unique Class Active Abilities,
## Class Passives, Undo snapshots, and a 3-tier Tactical RPG AI.

const DIR_ORTHO: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const DIR_DIAG: Array[Vector2i] = [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const DIR_ALL: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]
const KNIGHT_OFFS: Array[Vector2i] = [
	Vector2i(1, 2), Vector2i(2, 1), Vector2i(-1, 2), Vector2i(-2, 1),
	Vector2i(1, -2), Vector2i(2, -1), Vector2i(-1, -2), Vector2i(-2, -1),
]

var board: Array = []  # 64 entries: null or Dictionary piece
var turn: int = RpgData.SIDE_WHITE
var turn_number: int = 1
var en_passant_target: Vector2i = Vector2i(-1, -1)
var last_from: Vector2i = Vector2i(-1, -1)
var last_to: Vector2i = Vector2i(-1, -1)

var mode_def: Dictionary = {}
var xp_mult: float = 1.0
var _next_piece_id: int = 1

var captured_by_white: Array[Dictionary] = []
var captured_by_black: Array[Dictionary] = []
var total_abilities_cast: int = 0
var peak_hero_level: int = 1
var game_over: bool = false
var winner_side: int = -1  # 0=White, 1=Black, -2=Draw
var game_over_reason: String = ""

var _undo_stack: Array[Dictionary] = []


func _init() -> void:
	board.resize(64)
	setup_match("skirmish_tactician")


static func idx(pos: Vector2i) -> int:
	return pos.y * 8 + pos.x


static func in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < 8 and pos.y >= 0 and pos.y < 8


func get_piece(pos: Vector2i) -> Variant:
	if not in_bounds(pos):
		return null
	return board[idx(pos)]


func set_piece(pos: Vector2i, piece: Variant) -> void:
	if in_bounds(pos):
		board[idx(pos)] = piece


func setup_match(mode_id: String) -> void:
	mode_def = RpgData.get_mode(mode_id)
	xp_mult = float(mode_def.get("xp_mult", 1.0))
	board.fill(null)
	turn = RpgData.SIDE_WHITE
	turn_number = 1
	en_passant_target = Vector2i(-1, -1)
	last_from = Vector2i(-1, -1)
	last_to = Vector2i(-1, -1)
	_next_piece_id = 1
	captured_by_white.clear()
	captured_by_black.clear()
	total_abilities_cast = 0
	peak_hero_level = 1
	game_over = false
	winner_side = -1
	game_over_reason = ""
	_undo_stack.clear()

	var w_lv: int = int(mode_def.get("white_start_lv", 1))
	var b_lv: int = int(mode_def.get("black_start_lv", 1))
	var boss_shields: bool = bool(mode_def.get("boss_shields", false))

	var back_row: Array[String] = [
		RpgData.TYPE_ROOK, RpgData.TYPE_KNIGHT, RpgData.TYPE_BISHOP, RpgData.TYPE_QUEEN,
		RpgData.TYPE_KING, RpgData.TYPE_BISHOP, RpgData.TYPE_KNIGHT, RpgData.TYPE_ROOK,
	]

	for x in range(8):
		var bp_lv: int = 1 if boss_shields else b_lv
		var bm_lv: int = b_lv
		var b_main: Dictionary = _make_piece(RpgData.SIDE_BLACK, back_row[x], x, bm_lv)
		if boss_shields and back_row[x] in [RpgData.TYPE_QUEEN, RpgData.TYPE_ROOK, RpgData.TYPE_BISHOP]:
			b_main["shielded"] = true
		set_piece(Vector2i(x, 0), b_main)
		set_piece(Vector2i(x, 1), _make_piece(RpgData.SIDE_BLACK, RpgData.TYPE_PAWN, x, bp_lv))

		set_piece(Vector2i(x, 6), _make_piece(RpgData.SIDE_WHITE, RpgData.TYPE_PAWN, x, w_lv))
		set_piece(Vector2i(x, 7), _make_piece(RpgData.SIDE_WHITE, back_row[x], x, w_lv))

	peak_hero_level = maxi(w_lv, b_lv)


func _make_piece(side: int, ptype: String, file_idx: int, start_lv: int) -> Dictionary:
	var lv: int = clampi(start_lv, 1, RpgData.MAX_LEVEL)
	var start_xp: int = RpgData.XP_THRESHOLDS[lv]
	var p: Dictionary = {
		"id": _next_piece_id,
		"side": side,
		"type": ptype,
		"name": RpgData.get_hero_name(side, ptype, file_idx),
		"xp": start_xp,
		"level": lv,
		"cd": 0,
		"shielded": (ptype == RpgData.TYPE_ROOK and lv >= 2),
		"stunned": 0,
		"kills": 0,
		"moved": false,
	}
	_next_piece_id += 1
	return p


# ==============================================================================
# SNAPSHOT / UNDO SUPPORT
# ==============================================================================

func _capture_snapshot() -> Dictionary:
	var b_copy: Array = []
	b_copy.resize(64)
	for i in range(64):
		b_copy[i] = (board[i] as Dictionary).duplicate(true) if board[i] != null else null
	return {
		"board": b_copy,
		"turn": turn,
		"turn_number": turn_number,
		"ep": en_passant_target,
		"lf": last_from,
		"lt": last_to,
		"cw": captured_by_white.duplicate(true),
		"cb": captured_by_black.duplicate(true),
		"ab": total_abilities_cast,
		"pk": peak_hero_level,
		"go": game_over,
		"ws": winner_side,
		"gr": game_over_reason,
	}


func push_undo_snapshot() -> void:
	_undo_stack.append(_capture_snapshot())
	while _undo_stack.size() > 24:
		_undo_stack.remove_at(0)


func can_undo() -> bool:
	return not _undo_stack.is_empty()


func undo_last_turn() -> bool:
	if _undo_stack.is_empty():
		return false
	var snap: Dictionary = _undo_stack.pop_back()
	board = snap["board"]
	turn = int(snap["turn"])
	turn_number = int(snap["turn_number"])
	en_passant_target = snap["ep"]
	last_from = snap["lf"]
	last_to = snap["lt"]
	captured_by_white = snap["cw"]
	captured_by_black = snap["cb"]
	total_abilities_cast = int(snap["ab"])
	peak_hero_level = int(snap["pk"])
	game_over = bool(snap["go"])
	winner_side = int(snap["ws"])
	game_over_reason = String(snap["gr"])
	return true


func _clone_board_only() -> Array:
	var out: Array = []
	out.resize(64)
	for i in range(64):
		out[i] = (board[i] as Dictionary).duplicate() if board[i] != null else null
	return out


# ==============================================================================
# KING SAFETY & ATTACK DETECTION
# ==============================================================================

func find_king(side: int, custom_board: Array = []) -> Vector2i:
	var b: Array = board if custom_board.is_empty() else custom_board
	for y in range(8):
		for x in range(8):
			var p: Variant = b[y * 8 + x]
			if p != null and int(p["side"]) == side and String(p["type"]) == RpgData.TYPE_KING:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func is_square_attacked(sq: Vector2i, by_side: int, custom_board: Array = []) -> bool:
	var b: Array = board if custom_board.is_empty() else custom_board

	# 1. Pawn attacks (standard diagonal capture squares)
	var pawn_src_y: int = sq.y + (1 if by_side == RpgData.SIDE_WHITE else -1)
	if pawn_src_y >= 0 and pawn_src_y < 8:
		for dx in [-1, 1]:
			var px: int = sq.x + dx
			if px >= 0 and px < 8:
				var p: Variant = b[pawn_src_y * 8 + px]
				if p != null and int(p["side"]) == by_side and String(p["type"]) == RpgData.TYPE_PAWN:
					return true

	# 2. Knight jumps
	for off in KNIGHT_OFFS:
		var np: Vector2i = sq + off
		if in_bounds(np):
			var p: Variant = b[np.y * 8 + np.x]
			if p != null and int(p["side"]) == by_side and String(p["type"]) == RpgData.TYPE_KNIGHT:
				return true

	# 3. King adjacent
	for d in DIR_ALL:
		var kp: Vector2i = sq + d
		if in_bounds(kp):
			var p: Variant = b[kp.y * 8 + kp.x]
			if p != null and int(p["side"]) == by_side and String(p["type"]) == RpgData.TYPE_KING:
				return true

	# 4. Rook / Queen orthogonal rays
	for d in DIR_ORTHO:
		var cur: Vector2i = sq + d
		while in_bounds(cur):
			var p: Variant = b[cur.y * 8 + cur.x]
			if p != null:
				if int(p["side"]) == by_side and (String(p["type"]) == RpgData.TYPE_ROOK or String(p["type"]) == RpgData.TYPE_QUEEN):
					return true
				break
			cur += d

	# 5. Bishop / Queen diagonal rays
	for d in DIR_DIAG:
		var cur: Vector2i = sq + d
		while in_bounds(cur):
			var p: Variant = b[cur.y * 8 + cur.x]
			if p != null:
				if int(p["side"]) == by_side and (String(p["type"]) == RpgData.TYPE_BISHOP or String(p["type"]) == RpgData.TYPE_QUEEN):
					return true
				break
			cur += d

	return false


func is_in_check(side: int, custom_board: Array = []) -> bool:
	var kpos: Vector2i = find_king(side, custom_board)
	if kpos.x < 0:
		return true
	return is_square_attacked(kpos, 1 - side, custom_board)


# ==============================================================================
# LEGAL CHESS MOVES (INCLUDING CASTLING, EN PASSANT, PAWN LV3 FLANKING)
# ==============================================================================

func get_legal_moves(from: Vector2i) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var piece: Variant = get_piece(from)
	if piece == null or int(piece["side"]) != turn or int(piece["stunned"]) > 0:
		return out

	var pseudo: Array[Dictionary] = _get_pseudo_moves(from, piece)
	for mv in pseudo:
		if _is_action_king_safe(mv):
			out.append(mv)
	return out


func _get_pseudo_moves(from: Vector2i, piece: Dictionary) -> Array[Dictionary]:
	var moves: Array[Dictionary] = []
	var side: int = int(piece["side"])
	var ptype: String = String(piece["type"])
	var enemy: int = 1 - side

	match ptype:
		RpgData.TYPE_PAWN:
			var fdir: int = -1 if side == RpgData.SIDE_WHITE else 1
			var start_y: int = 6 if side == RpgData.SIDE_WHITE else 1
			var prom_y: int = 0 if side == RpgData.SIDE_WHITE else 7

			var step1: Vector2i = from + Vector2i(0, fdir)
			if in_bounds(step1) and get_piece(step1) == null:
				moves.append({"kind": "move", "from": from, "to": step1, "promo": step1.y == prom_y})
				var step2: Vector2i = from + Vector2i(0, fdir * 2)
				if from.y == start_y and in_bounds(step2) and get_piece(step2) == null:
					moves.append({"kind": "move", "from": from, "to": step2, "double_pawn": true})

			# Diagonal captures & En Passant
			for dx in [-1, 1]:
				var cap_sq: Vector2i = from + Vector2i(dx, fdir)
				if not in_bounds(cap_sq):
					continue
				var targ: Variant = get_piece(cap_sq)
				if targ != null and int(targ["side"]) == enemy:
					moves.append({"kind": "move", "from": from, "to": cap_sq, "capture": true, "promo": cap_sq.y == prom_y})
				elif cap_sq == en_passant_target:
					moves.append({"kind": "move", "from": from, "to": cap_sq, "capture": true, "en_passant": true})

			# RPG Lv 3+ Passive (Relentless March): 1-square sideways flank into empty square!
			if int(piece["level"]) >= 3:
				for dx in [-1, 1]:
					var flank: Vector2i = from + Vector2i(dx, 0)
					if in_bounds(flank) and get_piece(flank) == null:
						moves.append({"kind": "move", "from": from, "to": flank, "flank": true})

		RpgData.TYPE_KNIGHT:
			for off in KNIGHT_OFFS:
				var dst: Vector2i = from + off
				if not in_bounds(dst):
					continue
				var targ: Variant = get_piece(dst)
				if targ == null:
					moves.append({"kind": "move", "from": from, "to": dst})
				elif int(targ["side"]) == enemy:
					moves.append({"kind": "move", "from": from, "to": dst, "capture": true})

		RpgData.TYPE_BISHOP, RpgData.TYPE_ROOK, RpgData.TYPE_QUEEN:
			var dirs: Array[Vector2i] = DIR_DIAG if ptype == RpgData.TYPE_BISHOP else (DIR_ORTHO if ptype == RpgData.TYPE_ROOK else DIR_ALL)
			for d in dirs:
				var cur: Vector2i = from + d
				while in_bounds(cur):
					var targ: Variant = get_piece(cur)
					if targ == null:
						moves.append({"kind": "move", "from": from, "to": cur})
					else:
						if int(targ["side"]) == enemy:
							moves.append({"kind": "move", "from": from, "to": cur, "capture": true})
						break
					cur += d

		RpgData.TYPE_KING:
			for d in DIR_ALL:
				var dst: Vector2i = from + d
				if not in_bounds(dst):
					continue
				var targ: Variant = get_piece(dst)
				if targ == null:
					moves.append({"kind": "move", "from": from, "to": dst})
				elif int(targ["side"]) == enemy:
					moves.append({"kind": "move", "from": from, "to": dst, "capture": true})

			# Castling (standard chess rules: unmoved king & rook, clear path, not in/through check)
			if not bool(piece["moved"]) and not is_in_check(side):
				var rank_y: int = 7 if side == RpgData.SIDE_WHITE else 0
				if from == Vector2i(4, rank_y):
					# Kingside
					var rk: Variant = get_piece(Vector2i(7, rank_y))
					if rk != null and int(rk["side"]) == side and String(rk["type"]) == RpgData.TYPE_ROOK and not bool(rk["moved"]) and int(rk["stunned"]) == 0:
						if get_piece(Vector2i(5, rank_y)) == null and get_piece(Vector2i(6, rank_y)) == null:
							if not is_square_attacked(Vector2i(5, rank_y), enemy) and not is_square_attacked(Vector2i(6, rank_y), enemy):
								moves.append({"kind": "move", "from": from, "to": Vector2i(6, rank_y), "castle": "K"})
					# Queenside
					var rq: Variant = get_piece(Vector2i(0, rank_y))
					if rq != null and int(rq["side"]) == side and String(rq["type"]) == RpgData.TYPE_ROOK and not bool(rq["moved"]) and int(rq["stunned"]) == 0:
						if get_piece(Vector2i(1, rank_y)) == null and get_piece(Vector2i(2, rank_y)) == null and get_piece(Vector2i(3, rank_y)) == null:
							if not is_square_attacked(Vector2i(3, rank_y), enemy) and not is_square_attacked(Vector2i(2, rank_y), enemy):
								moves.append({"kind": "move", "from": from, "to": Vector2i(2, rank_y), "castle": "Q"})

	return moves


# ==============================================================================
# 6 UNIQUE RPG CLASS ACTIVE ABILITIES
# ==============================================================================

func get_legal_abilities(from: Vector2i) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var piece: Variant = get_piece(from)
	if piece == null or int(piece["side"]) != turn:
		return out
	if int(piece["cd"]) > 0 or int(piece["stunned"]) > 0:
		return out

	var side: int = int(piece["side"])
	var enemy: int = 1 - side
	var ptype: String = String(piece["type"])
	var lv: int = int(piece["level"])
	var cands: Array[Dictionary] = []

	match ptype:
		RpgData.TYPE_PAWN:
			# Vanguard Bash: strike enemy directly ahead (1 tile forward)
			var fdir: int = -1 if side == RpgData.SIDE_WHITE else 1
			var front: Vector2i = from + Vector2i(0, fdir)
			var targ: Variant = get_piece(front)
			if targ != null and int(targ["side"]) == enemy and String(targ["type"]) != RpgData.TYPE_KING:
				var prom_y: int = 0 if side == RpgData.SIDE_WHITE else 7
				cands.append({"kind": "ability", "ability": "pawn_bash", "from": from, "to": front, "promo": front.y == prom_y})

		RpgData.TYPE_KNIGHT:
			# Thunder Trample: leap to L-square (empty or non-King enemy) & stun adjacent foes
			for off in KNIGHT_OFFS:
				var dst: Vector2i = from + off
				if not in_bounds(dst):
					continue
				var targ: Variant = get_piece(dst)
				if targ != null and (int(targ["side"]) == side or String(targ["type"]) == RpgData.TYPE_KING):
					continue
				# Must either capture an enemy OR stun/shatter at least 1 adjacent enemy
				var adj_enemies: int = 0
				for d in DIR_ORTHO:
					var ap: Vector2i = dst + d
					var ae: Variant = get_piece(ap)
					if ae != null and int(ae["side"]) == enemy and String(ae["type"]) != RpgData.TYPE_KING:
						adj_enemies += 1
				if targ != null or adj_enemies > 0:
					cands.append({"kind": "ability", "ability": "knight_trample", "from": from, "to": dst})

		RpgData.TYPE_BISHOP:
			# Divine Mend & Smite: diagonal range 3 (5 at Lv3+)
			var rng: int = 5 if lv >= 3 else 3
			for d in DIR_DIAG:
				for step in range(1, rng + 1):
					var cur: Vector2i = from + d * step
					if not in_bounds(cur):
						break
					var targ: Variant = get_piece(cur)
					if targ != null:
						if int(targ["side"]) == side:
							if String(targ["type"]) != RpgData.TYPE_KING and (not bool(targ["shielded"]) or int(targ["stunned"]) > 0):
								cands.append({"kind": "ability", "ability": "bishop_ward", "from": from, "to": cur})
						else:
							if String(targ["type"]) != RpgData.TYPE_KING:
								cands.append({"kind": "ability", "ability": "bishop_smite", "from": from, "to": cur})
						break

		RpgData.TYPE_ROOK:
			# Catapult Siege (arc over up to 1 piece, range 4 or 7 at Lv3+) + Lv3+ Fortress Swap with Ally
			var rng: int = 7 if lv >= 3 else 4
			for d in DIR_ORTHO:
				var blockers: int = 0
				for step in range(1, rng + 1):
					var cur: Vector2i = from + d * step
					if not in_bounds(cur):
						break
					var targ: Variant = get_piece(cur)
					if targ != null:
						if int(targ["side"]) == enemy and String(targ["type"]) != RpgData.TYPE_KING:
							cands.append({"kind": "ability", "ability": "rook_siege", "from": from, "to": cur})
						elif lv >= 3 and int(targ["side"]) == side and String(targ["type"]) != RpgData.TYPE_KING:
							cands.append({"kind": "ability", "ability": "rook_swap", "from": from, "to": cur})
						blockers += 1
						if blockers > 1:
							break

		RpgData.TYPE_QUEEN:
			# Astral Blink: teleport to any empty square within Chebyshev dist 2 (3 at Lv3+)
			var rng: int = 3 if lv >= 3 else 2
			for dy in range(-rng, rng + 1):
				for dx in range(-rng, rng + 1):
					if dx == 0 and dy == 0:
						continue
					var dst: Vector2i = from + Vector2i(dx, dy)
					if in_bounds(dst) and get_piece(dst) == null:
						cands.append({"kind": "ability", "ability": "queen_blink", "from": from, "to": dst})

		RpgData.TYPE_KING:
			# Royal Rally: reset CDs & buff allies within 2 tiles (entire board at Lv3+)
			var rng: int = 8 if lv >= 3 else 2
			var allies_in_range: int = 0
			for y in range(8):
				for x in range(8):
					var ap := Vector2i(x, y)
					if ap == from:
						continue
					var p: Variant = get_piece(ap)
					if p != null and int(p["side"]) == side:
						var cheb: int = maxi(absi(x - from.x), absi(y - from.y))
						if cheb <= rng:
							allies_in_range += 1
			if allies_in_range > 0:
				cands.append({"kind": "ability", "ability": "king_rally", "from": from, "to": from})

	for ab in cands:
		if _is_action_king_safe(ab):
			out.append(ab)
	return out


func _is_action_king_safe(act: Dictionary) -> bool:
	var sim: Array = _clone_board_only()
	var side: int = turn
	var from: Vector2i = act["from"]
	var to: Vector2i = act["to"]
	var mover: Variant = sim[idx(from)]
	if mover == null:
		return false

	if String(act["kind"]) == "move":
		var targ: Variant = sim[idx(to)]
		if bool(act.get("en_passant", false)):
			var ep_pawn_pos := Vector2i(to.x, from.y)
			var ep_p: Variant = sim[idx(ep_pawn_pos)]
			if ep_p != null and bool(ep_p["shielded"]):
				ep_p["shielded"] = false
			else:
				sim[idx(ep_pawn_pos)] = null
				sim[idx(to)] = mover
				sim[idx(from)] = null
		elif targ != null and bool(targ["shielded"]):
			targ["shielded"] = false
		else:
			sim[idx(to)] = mover
			sim[idx(from)] = null
			var castle_dir: String = String(act.get("castle", ""))
			if castle_dir == "K":
				sim[idx(Vector2i(5, from.y))] = sim[idx(Vector2i(7, from.y))]
				sim[idx(Vector2i(7, from.y))] = null
			elif castle_dir == "Q":
				sim[idx(Vector2i(3, from.y))] = sim[idx(Vector2i(0, from.y))]
				sim[idx(Vector2i(0, from.y))] = null
	else:
		var ab_id: String = String(act["ability"])
		var targ: Variant = sim[idx(to)]
		match ab_id:
			"pawn_bash", "knight_trample":
				if targ != null and bool(targ["shielded"]):
					targ["shielded"] = false
				else:
					sim[idx(to)] = mover
					sim[idx(from)] = null
			"bishop_smite":
				if targ != null and not bool(targ["shielded"]) and int(targ["level"]) <= int(mover["level"]):
					sim[idx(to)] = null
			"rook_siege":
				if targ != null and not bool(targ["shielded"]) and String(targ["type"]) in [RpgData.TYPE_PAWN, RpgData.TYPE_KNIGHT, RpgData.TYPE_BISHOP]:
					sim[idx(to)] = null
			"rook_swap":
				sim[idx(from)] = targ
				sim[idx(to)] = mover
			"queen_blink":
				sim[idx(to)] = mover
				sim[idx(from)] = null
			"bishop_ward", "king_rally":
				pass

	return not is_in_check(side, sim)


# ==============================================================================
# EXECUTE MOVES & RPG ABILITIES (RETURNS RICH VISUAL EVENT LOG)
# ==============================================================================

func execute_action(act: Dictionary, promote_to: String = RpgData.TYPE_QUEEN, record_undo: bool = true) -> Dictionary:
	if game_over:
		return {"ok": false}
	if record_undo:
		push_undo_snapshot()

	var from: Vector2i = act["from"]
	var to: Vector2i = act["to"]
	var piece: Dictionary = get_piece(from)
	var side: int = int(piece["side"])
	var enemy: int = 1 - side
	var ptype: String = String(piece["type"])
	var events: Array[Dictionary] = []
	var log_text: String = ""
	var prev_ep: Vector2i = en_passant_target
	en_passant_target = Vector2i(-1, -1)

	if String(act["kind"]) == "move":
		var targ: Variant = get_piece(to)
		var is_ep: bool = bool(act.get("en_passant", false))
		if is_ep:
			var ep_pos := Vector2i(to.x, from.y)
			var ep_victim: Variant = get_piece(ep_pos)
			if ep_victim != null and bool(ep_victim["shielded"]):
				ep_victim["shielded"] = false
				events.append({"type": "shield_break", "pos": ep_pos})
				_award_xp(piece, from, 15, events)
				log_text = "%s shattered %s's Shield!" % [String(piece["name"]), String(ep_victim["name"])]
			else:
				set_piece(ep_pos, null)
				set_piece(to, piece)
				set_piece(from, null)
				piece["moved"] = true
				events.append({"type": "move", "from": from, "to": to, "capture": true})
				if ep_victim != null:
					_record_capture(side, piece, to, ep_victim, events)
				log_text = "%s captured %s (En Passant) at %s!" % [String(piece["name"]), String(ep_victim["name"]) if ep_victim != null else "Pawn", RpgData.square_name(to)]
		elif targ != null and bool(targ["shielded"]):
			# Shield absorbs capture! Attacker rebounds cleanly and earns +15 XP!
			targ["shielded"] = false
			events.append({"type": "shield_break", "from": from, "to": to, "pos": to})
			_award_xp(piece, from, 15, events)
			log_text = "%s broke %s's Arcane Shield at %s! (+15 XP)" % [String(piece["name"]), String(targ["name"]), RpgData.square_name(to)]
		else:
			set_piece(to, piece)
			set_piece(from, null)
			piece["moved"] = true
			var did_cap: bool = (targ != null)
			events.append({"type": "move", "from": from, "to": to, "capture": did_cap})
			if bool(act.get("double_pawn", false)):
				en_passant_target = Vector2i(from.x, (from.y + to.y) >> 1)
			var castle_dir: String = String(act.get("castle", ""))
			if castle_dir == "K":
				var rk: Dictionary = get_piece(Vector2i(7, from.y))
				set_piece(Vector2i(5, from.y), rk)
				set_piece(Vector2i(7, from.y), null)
				rk["moved"] = true
				events.append({"type": "move", "from": Vector2i(7, from.y), "to": Vector2i(5, from.y), "capture": false})
				log_text = "%s Castled Kingside!" % RpgData.side_name(side)
			elif castle_dir == "Q":
				var rq: Dictionary = get_piece(Vector2i(0, from.y))
				set_piece(Vector2i(3, from.y), rq)
				set_piece(Vector2i(0, from.y), null)
				rq["moved"] = true
				events.append({"type": "move", "from": Vector2i(0, from.y), "to": Vector2i(3, from.y), "capture": false})
				log_text = "%s Castled Queenside!" % RpgData.side_name(side)
			elif did_cap:
				_record_capture(side, piece, to, targ, events)
				log_text = "%s (%s) captured %s at %s!" % [String(piece["name"]), RpgData.get_class_def(ptype)["short"], String(targ["name"]), RpgData.square_name(to)]
			else:
				var extra_tag: String = " (Flank)" if bool(act.get("flank", false)) else ""
				log_text = "%s moved %s → %s%s" % [String(piece["name"]), RpgData.square_name(from), RpgData.square_name(to), extra_tag]

			if bool(act.get("promo", false)) and String(piece["type"]) == RpgData.TYPE_PAWN:
				_promote_piece(piece, to, promote_to, events)
				log_text += " — PROMOTED to %s!" % String(RpgData.get_class_def(promote_to)["short"])
	else:
		# Execute RPG Class Active Ability!
		total_abilities_cast += 1
		var ab_id: String = String(act["ability"])
		var lv: int = int(piece["level"])
		piece["cd"] = RpgData.get_ability_cooldown(ptype, lv)
		var targ: Variant = get_piece(to)

		match ab_id:
			"pawn_bash":
				if targ != null and bool(targ["shielded"]):
					targ["shielded"] = false
					events.append({"type": "ability", "ability": ab_id, "from": from, "to": to, "color": Color("#63E098")})
					events.append({"type": "shield_break", "pos": to})
					_award_xp(piece, from, 25, events)
					log_text = "⚔ %s used Vanguard Bash, shattering %s's Shield!" % [String(piece["name"]), String(targ["name"])]
				else:
					set_piece(to, piece)
					set_piece(from, null)
					piece["moved"] = true
					events.append({"type": "ability", "ability": ab_id, "from": from, "to": to, "color": Color("#63E098")})
					if targ != null:
						_record_capture(side, piece, to, targ, events)
					if lv >= 3:
						piece["shielded"] = true
						events.append({"type": "shield_gain", "pos": to})
					if bool(act.get("promo", false)):
						_promote_piece(piece, to, promote_to, events)
					log_text = "⚔ %s smashed %s with Vanguard Bash!" % [String(piece["name"]), String(targ["name"]) if targ != null else "foe"]

			"knight_trample":
				var landed_pos: Vector2i = to
				if targ != null and bool(targ["shielded"]):
					targ["shielded"] = false
					landed_pos = from
					events.append({"type": "ability", "ability": ab_id, "from": from, "to": to, "color": Color("#5EE8FA")})
					events.append({"type": "shield_break", "pos": to})
					_award_xp(piece, from, 20, events)
				else:
					set_piece(to, piece)
					set_piece(from, null)
					piece["moved"] = true
					events.append({"type": "ability", "ability": ab_id, "from": from, "to": to, "color": Color("#5EE8FA")})
					if targ != null:
						_record_capture(side, piece, to, targ, events)
				var stun_cnt: int = 0
				for d in DIR_ORTHO:
					var ap: Vector2i = landed_pos + d
					var ae: Variant = get_piece(ap)
					if ae != null and int(ae["side"]) == enemy and String(ae["type"]) != RpgData.TYPE_KING:
						if lv >= 3 and bool(ae["shielded"]):
							ae["shielded"] = false
							events.append({"type": "shield_break", "pos": ap})
						ae["stunned"] = maxi(int(ae["stunned"]), 1)
						events.append({"type": "stun", "pos": ap})
						stun_cnt += 1
				if stun_cnt > 0:
					_award_xp(piece, landed_pos, stun_cnt * 15, events)
				log_text = "⚡ %s unleashed Thunder Trample at %s (%d stunned)!" % [String(piece["name"]), RpgData.square_name(to), stun_cnt]

			"bishop_ward":
				events.append({"type": "ability", "ability": ab_id, "from": from, "to": to, "color": Color("#FFD65E")})
				if targ != null:
					targ["shielded"] = true
					targ["stunned"] = 0
					events.append({"type": "shield_gain", "pos": to})
					_award_xp(piece, from, 20, events)
					log_text = "✦ %s cast Sanctified Ward on %s!" % [String(piece["name"]), String(targ["name"])]

			"bishop_smite":
				events.append({"type": "ability", "ability": ab_id, "from": from, "to": to, "color": Color("#FFD65E")})
				if targ != null:
					if bool(targ["shielded"]):
						targ["shielded"] = false
						events.append({"type": "shield_break", "pos": to})
						_award_xp(piece, from, 20, events)
						log_text = "✦ %s's Radiant Smite shattered %s's Shield!" % [String(piece["name"]), String(targ["name"])]
					elif int(targ["level"]) <= lv:
						set_piece(to, null)
						_record_capture(side, piece, from, targ, events)
						log_text = "✦ %s vaporized %s with Radiant Smite!" % [String(piece["name"]), String(targ["name"])]
					else:
						targ["stunned"] = maxi(int(targ["stunned"]), 1)
						events.append({"type": "stun", "pos": to})
						_award_xp(piece, from, 25, events)
						log_text = "✦ %s stunned Lv.%d %s with Radiant Smite!" % [String(piece["name"]), int(targ["level"]), String(targ["name"])]

			"rook_siege":
				events.append({"type": "ability", "ability": ab_id, "from": from, "to": to, "color": Color("#FF9B4D")})
				if targ != null:
					if bool(targ["shielded"]):
						targ["shielded"] = false
						events.append({"type": "shield_break", "pos": to})
						_award_xp(piece, from, 20, events)
						log_text = "☄ %s's Catapult Siege shattered %s's Shield!" % [String(piece["name"]), String(targ["name"])]
					elif String(targ["type"]) in [RpgData.TYPE_PAWN, RpgData.TYPE_KNIGHT, RpgData.TYPE_BISHOP]:
						set_piece(to, null)
						_record_capture(side, piece, from, targ, events)
						log_text = "☄ %s obliterated %s with Catapult Siege!" % [String(piece["name"]), String(targ["name"])]
					else:
						targ["stunned"] = maxi(int(targ["stunned"]), 2)
						events.append({"type": "stun", "pos": to})
						_award_xp(piece, from, 30, events)
						log_text = "☄ %s staggered %s for 2 turns with Catapult Siege!" % [String(piece["name"]), String(targ["name"])]

			"rook_swap":
				events.append({"type": "ability", "ability": ab_id, "from": from, "to": to, "color": Color("#FF9B4D")})
				if targ != null:
					set_piece(from, targ)
					set_piece(to, piece)
					piece["moved"] = true
					targ["moved"] = true
					targ["shielded"] = true
					events.append({"type": "shield_gain", "pos": from})
					_award_xp(piece, to, 20, events)
					log_text = "🛡 %s executed Fortress Swap with %s & shielded them!" % [String(piece["name"]), String(targ["name"])]

			"queen_blink":
				set_piece(to, piece)
				set_piece(from, null)
				piece["moved"] = true
				events.append({"type": "ability", "ability": ab_id, "from": from, "to": to, "color": Color("#DE73FF")})
				var hit_cnt: int = 0
				for d in DIR_ALL:
					if hit_cnt >= 2:
						break
					var ap: Vector2i = to + d
					var ae: Variant = get_piece(ap)
					if ae != null and int(ae["side"]) == enemy and String(ae["type"]) != RpgData.TYPE_KING:
						if bool(ae["shielded"]):
							ae["shielded"] = false
							events.append({"type": "shield_break", "pos": ap})
						ae["stunned"] = maxi(int(ae["stunned"]), 1)
						events.append({"type": "stun", "pos": ap})
						hit_cnt += 1
				_award_xp(piece, to, 15 + hit_cnt * 15, events)
				log_text = "✧ %s blinked to %s (Violet Nova hit %d foes)!" % [String(piece["name"]), RpgData.square_name(to), hit_cnt]

			"king_rally":
				events.append({"type": "ability", "ability": ab_id, "from": from, "to": from, "color": Color("#FFE066")})
				var rng: int = 8 if lv >= 3 else 2
				var rallied: int = 0
				for y in range(8):
					for x in range(8):
						var ap := Vector2i(x, y)
						if ap == from:
							continue
						var ally: Variant = get_piece(ap)
						if ally != null and int(ally["side"]) == side:
							if maxi(absi(x - from.x), absi(y - from.y)) <= rng:
								ally["cd"] = 0
								ally["stunned"] = 0
								_award_xp(ally, ap, 15, events)
								events.append({"type": "rally_buff", "pos": ap})
								rallied += 1
				_award_xp(piece, from, 15, events)
				log_text = "👑 %s sounded Royal Rally (%d allies refreshed & +15 XP)!" % [String(piece["name"]), rallied]

	last_from = from
	last_to = to

	# Tick down stun on current player's pieces at end of their turn
	for i in range(64):
		var p: Variant = board[i]
		if p != null and int(p["side"]) == side and int(p["stunned"]) > 0:
			p["stunned"] = maxi(0, int(p["stunned"]) - 1)

	# Switch turn & tick down cooldowns for the incoming active side
	turn = enemy
	if turn == RpgData.SIDE_WHITE:
		turn_number += 1
	for i in range(64):
		var p: Variant = board[i]
		if p != null and int(p["side"]) == turn and int(p["cd"]) > 0:
			p["cd"] = maxi(0, int(p["cd"]) - 1)

	# Check / Checkmate / Stalemate evaluation
	var in_chk: bool = is_in_check(turn)
	if in_chk:
		# Bonus +10 XP for putting the enemy King in Check!
		var mover_pos: Vector2i = to if get_piece(to) == piece else from
		if get_piece(mover_pos) == piece:
			_award_xp(piece, mover_pos, 10, events)
		events.append({"type": "check", "pos": find_king(turn)})

	var any_legal: bool = _side_has_any_legal_action(turn)
	if not any_legal:
		game_over = true
		if in_chk:
			winner_side = side
			game_over_reason = "Checkmate! %s claims the Crown!" % RpgData.side_name(side)
			events.append({"type": "checkmate", "winner": side})
		else:
			winner_side = -2
			game_over_reason = "Stalemate — Neither Monarch could prevail."
			events.append({"type": "draw"})
	elif _is_insufficient_material():
		game_over = true
		winner_side = -2
		game_over_reason = "Draw — Insufficient Material remaining."
		events.append({"type": "draw"})

	return {
		"ok": true,
		"log": log_text,
		"events": events,
		"in_check": in_chk,
		"game_over": game_over,
		"prev_ep": prev_ep,
	}


func _record_capture(attacker_side: int, attacker: Dictionary, attacker_pos: Vector2i, victim: Dictionary, events: Array[Dictionary]) -> void:
	attacker["kills"] = int(attacker["kills"]) + 1
	if attacker_side == RpgData.SIDE_WHITE:
		captured_by_white.append(victim.duplicate())
	else:
		captured_by_black.append(victim.duplicate())

	var vtype: String = String(victim["type"])
	var vlv: int = int(victim["level"])
	var base_xp: int = int(RpgData.CAPTURE_XP.get(vtype, 35)) + (vlv - 1) * 15
	# Tempest Knight Lv3+ passive: +15 extra XP on captures
	if String(attacker["type"]) == RpgData.TYPE_KNIGHT and int(attacker["level"]) >= 3:
		base_xp += 15
	_award_xp(attacker, attacker_pos, base_xp, events)


func _promote_piece(piece: Dictionary, pos: Vector2i, new_type: String, events: Array[Dictionary]) -> void:
	var valid: String = new_type if new_type in [RpgData.TYPE_QUEEN, RpgData.TYPE_ROOK, RpgData.TYPE_BISHOP, RpgData.TYPE_KNIGHT] else RpgData.TYPE_QUEEN
	piece["type"] = valid
	piece["cd"] = 0
	events.append({"type": "promote", "pos": pos, "new_type": valid})
	_award_xp(piece, pos, 45, events)


func _award_xp(piece: Dictionary, pos: Vector2i, raw_xp: int, events: Array[Dictionary]) -> void:
	if raw_xp <= 0:
		return
	var mult: float = xp_mult
	if String(piece["type"]) == RpgData.TYPE_PAWN:
		mult *= 1.35
	# Check nearby Allied Queen Imperial Aura (+25% XP within 1 square)
	if _has_allied_queen_nearby(int(piece["side"]), pos, int(piece["id"])):
		mult *= 1.25

	var gain: int = maxi(5, int(round(float(raw_xp) * mult)))
	var old_lv: int = int(piece["level"])
	piece["xp"] = int(piece["xp"]) + gain
	var new_lv: int = RpgData.level_for_xp(int(piece["xp"]))
	piece["level"] = new_lv
	peak_hero_level = maxi(peak_hero_level, new_lv)
	events.append({"type": "xp", "pos": pos, "amount": gain})

	if new_lv > old_lv:
		events.append({"type": "level_up", "pos": pos, "level": new_lv, "name": String(piece["name"])})
		# Rook Passive (Living Bastion): Shield on Lv 2+ level-ups
		if String(piece["type"]) == RpgData.TYPE_ROOK and new_lv >= 2:
			piece["shielded"] = true
			events.append({"type": "shield_gain", "pos": pos})
		# Mythic Paragon Lv 5 Aegis (non-King)
		if new_lv >= RpgData.MAX_LEVEL and String(piece["type"]) != RpgData.TYPE_KING:
			piece["shielded"] = true
			events.append({"type": "shield_gain", "pos": pos})
		# King Passive (Crown's Inspiration): ALL living allies gain +20 XP!
		if String(piece["type"]) == RpgData.TYPE_KING:
			var side: int = int(piece["side"])
			for y in range(8):
				for x in range(8):
					var ap := Vector2i(x, y)
					var ally: Variant = get_piece(ap)
					if ally != null and int(ally["side"]) == side and int(ally["id"]) != int(piece["id"]):
						_award_xp(ally, ap, 20, events)


func _has_allied_queen_nearby(side: int, pos: Vector2i, ignore_id: int) -> bool:
	for d in DIR_ALL:
		var np: Vector2i = pos + d
		var p: Variant = get_piece(np)
		if p != null and int(p["side"]) == side and String(p["type"]) == RpgData.TYPE_QUEEN and int(p["id"]) != ignore_id:
			return true
	return false


func _side_has_any_legal_action(side: int) -> bool:
	var saved_turn: int = turn
	turn = side
	for y in range(8):
		for x in range(8):
			var pos := Vector2i(x, y)
			var p: Variant = get_piece(pos)
			if p != null and int(p["side"]) == side and int(p["stunned"]) == 0:
				if not get_legal_moves(pos).is_empty():
					turn = saved_turn
					return true
				if not get_legal_abilities(pos).is_empty():
					turn = saved_turn
					return true
	turn = saved_turn
	return false


func _is_insufficient_material() -> bool:
	var minors: int = 0
	for i in range(64):
		var p: Variant = board[i]
		if p == null:
			continue
		var t: String = String(p["type"])
		if t in [RpgData.TYPE_PAWN, RpgData.TYPE_ROOK, RpgData.TYPE_QUEEN]:
			return false
		if t in [RpgData.TYPE_KNIGHT, RpgData.TYPE_BISHOP]:
			minors += 1
	return minors <= 1


func get_all_legal_actions(side: int, include_abilities: bool = true) -> Array[Dictionary]:
	var saved_turn: int = turn
	turn = side
	var actions: Array[Dictionary] = []
	for y in range(8):
		for x in range(8):
			var pos := Vector2i(x, y)
			var p: Variant = get_piece(pos)
			if p != null and int(p["side"]) == side and int(p["stunned"]) == 0:
				actions.append_array(get_legal_moves(pos))
				if include_abilities:
					actions.append_array(get_legal_abilities(pos))
	turn = saved_turn
	return actions


func get_mvp_hero() -> Dictionary:
	var best: Dictionary = {}
	var best_score: int = -1
	for i in range(64):
		var p: Variant = board[i]
		if p == null:
			continue
		var sc: int = int(p["xp"]) + int(p["kills"]) * 50
		if sc > best_score:
			best_score = sc
			best = p
	return best


func get_army_power(side: int) -> Dictionary:
	var mat: int = 0
	var total_lv: int = 0
	var count: int = 0
	for i in range(64):
		var p: Variant = board[i]
		if p != null and int(p["side"]) == side:
			count += 1
			total_lv += int(p["level"])
			var t: String = String(p["type"])
			if t != RpgData.TYPE_KING:
				mat += int(round(float(RpgData.get_class_def(t)["value"]) / 100.0))
	return {"material": mat, "levels": total_lv, "count": count}


# ==============================================================================
# TACTICAL RPG CHESS AI (ALPHA-BETA SEARCH + SMART ABILITY USAGE)
# ==============================================================================

func choose_ai_action(ai_side: int, depth: int = 2, ability_chance: float = 0.8) -> Dictionary:
	var use_abilities: bool = randf() <= ability_chance
	var actions: Array[Dictionary] = get_all_legal_actions(ai_side, use_abilities)
	if actions.is_empty():
		actions = get_all_legal_actions(ai_side, true)
	if actions.is_empty():
		return {}

	actions.shuffle()
	_order_actions(actions)

	# Cap branching on wide blink/ability turns so AI responds swiftly at 60 FPS
	var max_eval: int = 38 if depth >= 3 else 52
	if actions.size() > max_eval:
		actions.resize(max_eval)

	var best_act: Dictionary = actions[0]
	var best_score: int = -9999999
	var alpha: int = -9999999
	var beta: int = 9999999

	for act in actions:
		var child: ChessEngine = _clone_for_search()
		child.execute_action(act, RpgData.TYPE_QUEEN, false)
		var score: int
		if depth <= 1 or child.game_over:
			score = child._evaluate_board(ai_side)
		else:
			score = -child._negamax(depth - 1, -beta, -alpha, 1 - ai_side)
		# Tiny noise on Apprentice so games stay varied
		if depth <= 1:
			score += randi_range(-35, 35)
		if score > best_score:
			best_score = score
			best_act = act
		if score > alpha:
			alpha = score

	return best_act


func _clone_for_search() -> ChessEngine:
	var c := ChessEngine.new()
	c.board = _clone_board_only()
	c.turn = turn
	c.turn_number = turn_number
	c.en_passant_target = en_passant_target
	c.mode_def = mode_def
	c.xp_mult = xp_mult
	c.game_over = game_over
	c.winner_side = winner_side
	return c


func _negamax(depth: int, alpha: int, beta: int, side: int) -> int:
	if game_over:
		if winner_side == -2:
			return 0
		return 900000 + depth * 100 if winner_side == side else -(900000 + depth * 100)
	if depth <= 0:
		return _evaluate_board(side)

	# Include abilities only on depth >= 2 to keep deep search lightning fast
	var actions: Array[Dictionary] = get_all_legal_actions(side, depth >= 2)
	if actions.is_empty():
		return -900000 if is_in_check(side) else 0
	_order_actions(actions)
	if actions.size() > 26:
		actions.resize(26)

	var best: int = -9999999
	for act in actions:
		var child: ChessEngine = _clone_for_search()
		child.execute_action(act, RpgData.TYPE_QUEEN, false)
		var val: int = -child._negamax(depth - 1, -beta, -alpha, 1 - side)
		if val > best:
			best = val
		if val > alpha:
			alpha = val
		if alpha >= beta:
			break
	return best


func _order_actions(actions: Array[Dictionary]) -> void:
	actions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _action_priority(a) > _action_priority(b)
	)


func _action_priority(act: Dictionary) -> int:
	var sc: int = 0
	if String(act["kind"]) == "ability":
		sc += 180
		var ab: String = String(act["ability"])
		if ab in ["bishop_smite", "rook_siege", "pawn_bash", "knight_trample"]:
			sc += 120
	var targ: Variant = get_piece(act["to"])
	if targ != null and int(targ["side"]) != turn:
		sc += int(RpgData.get_class_def(String(targ["type"]))["value"]) + int(targ["level"]) * 40
	if bool(act.get("promo", false)):
		sc += 800
	return sc


func _evaluate_board(perspective_side: int) -> int:
	if game_over:
		if winner_side == -2:
			return 0
		return 950000 if winner_side == perspective_side else -950000

	var score: int = 0
	for y in range(8):
		for x in range(8):
			var p: Variant = board[y * 8 + x]
			if p == null:
				continue
			var pside: int = int(p["side"])
			var ptype: String = String(p["type"])
			var lv: int = int(p["level"])
			var val: int = int(RpgData.get_class_def(ptype)["value"])

			# RPG Level & Status evaluation
			val += (lv - 1) * 52
			if bool(p["shielded"]):
				val += 72
			if int(p["stunned"]) > 0:
				val -= 65
			if int(p["cd"]) == 0 and ptype != RpgData.TYPE_KING:
				val += 14

			# Positional center & advancement bonus
			var center_dist: float = absf(float(x) - 3.5) + absf(float(y) - 3.5)
			val += int(round((7.0 - center_dist) * 4.5))
			if ptype == RpgData.TYPE_PAWN:
				var adv: int = (6 - y) if pside == RpgData.SIDE_WHITE else (y - 1)
				val += adv * 14

			if pside == perspective_side:
				score += val
			else:
				score -= val

	if is_in_check(1 - perspective_side):
		score += 45
	if is_in_check(perspective_side):
		score -= 45
	return score
