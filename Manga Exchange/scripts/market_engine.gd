class_name MarketEngine
extends RefCounted
## Core simulated Manga Stock Exchange engine.
## Drives real-time price ticks weighted by Issue Number, Print Rarity, and Condition Grade,
## schedules Advance Hype Briefs far ahead of market impact, manages positions & P&L,
## and enforces the Closing Bell exchange countdown.

signal market_ticked()
signal brief_arrived(brief: Dictionary)
signal brief_triggered(brief: Dictionary)
signal trade_executed(info: Dictionary)
signal urgent_second(seconds_left: int)
signal session_closed(summary: Dictionary)

const HISTORY_MAX := 52

var rng := RandomNumberGenerator.new()

var day_number: int = 1
var day_duration: float = 75.0
var time_left: float = 75.0
var elapsed: float = 0.0
var tick_interval: float = 0.72
var _tick_accum: float = 0.0
var _last_urgent_sec: int = -1

var is_running: bool = false
var is_paused: bool = false
var is_closed: bool = false

var starting_cash: float = 1000.0
var cash: float = 1000.0
var quota_target: float = 1450.0

var listings: Array[Dictionary] = []
var briefs: Array[Dictionary] = []
var _next_brief_id: int = 1
var _next_brief_spawn_at: float = 0.4
var _initial_briefs_dropped: int = 0

var market_mood: float = 0.0 # -1.0 crash to +1.0 bull
var active_hype_intensity: float = 0.0

# Day telemetry
var day_trades: int = 0
var briefs_capitalized: int = 0
var best_flip_profit: float = 0.0
var best_flip_label: String = "—"
var best_flip_series_id: StringName = &""
var _brief_owned_flags: Dictionary = {} # brief_id -> bool (owned before trigger)


func setup_day(day_num: int, start_cash: float) -> void:
	rng.randomize()
	day_number = maxi(1, day_num)
	starting_cash = maxf(500.0, start_cash)
	cash = starting_cash

	var diff: Dictionary = GameState.get_difficulty_cfg()
	day_duration = GameState.get_day_duration()
	time_left = day_duration
	elapsed = 0.0
	tick_interval = maxf(0.42, float(diff["tick_interval"]) - float(mini(day_number - 1, 6)) * 0.025)
	_tick_accum = 0.0
	_last_urgent_sec = -1

	var q_mult: float = float(diff["quota_mult"]) + float(mini(day_number - 1, 8)) * 0.045
	quota_target = round(starting_cash * q_mult / 10.0) * 10.0

	is_running = true
	is_paused = false
	is_closed = false
	market_mood = 0.0
	active_hype_intensity = 0.0

	day_trades = 0
	briefs_capitalized = 0
	best_flip_profit = 0.0
	best_flip_label = "—"
	best_flip_series_id = &""
	briefs.clear()
	_brief_owned_flags.clear()
	_next_brief_id = 1
	_initial_briefs_dropped = 0
	_next_brief_spawn_at = 0.55

	_generate_listings()


func _generate_listings() -> void:
	listings.clear()
	var count: int = 7 if day_number == 1 else 8
	var grail_lv: int = GameState.get_upgrade_level(&"grail_pass")

	# Shuffle series order so every day feels fresh and diverse
	var indices: Array[int] = []
	for i in range(MangaCatalog.SERIES.size()):
		indices.append(i)
	for i in range(indices.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = indices[i]
		indices[i] = indices[j]
		indices[j] = tmp

	# Guarantee a great spread of rarities across the trading board:
	# Slot 0-1: Entry/Standard (Common/Uncommon) so player always has high-volume bargain picks
	# Slot 2-4: Collector Mid-Cap (Uncommon/Rare/Ultra)
	# Slot 5+: Showcase High-Ticket (Rare -> Ultra -> 1st-Print Foil -> Mythic Grail!)
	var forced_rarities: Array[int] = [0, 1, 2, 2, 3, 4]
	if count >= 7:
		forced_rarities.append(5 if (day_number >= 2 or grail_lv >= 1 or rng.randf() < 0.55) else 4)
	if count >= 8:
		forced_rarities.append(clampi(int(MangaCatalog.pick_weighted_rarity(rng, grail_lv, day_number)["id"]), 1, 5))

	# On Day 2+, slot 7 can showcase a different Issue/Rarity variant of slot 0's manga
	# so the player sees Issue & Rarity price differences side by side!
	var duplicate_showcase: bool = day_number >= 2 and count >= 8

	for slot in range(count):
		var s_idx: int = indices[0] if (duplicate_showcase and slot == count - 1) else indices[slot % indices.size()]
		var series: Dictionary = MangaCatalog.SERIES[s_idx]

		var rarity_id: int = forced_rarities[slot]
		if slot >= 2 and slot <= 4:
			var rolled: int = int(MangaCatalog.pick_weighted_rarity(rng, grail_lv, day_number)["id"])
			rarity_id = clampi(maxi(rarity_id - 1, mini(rolled, 4)), 1, 4)
		elif duplicate_showcase and slot == count - 1:
			rarity_id = 4 if rng.randf() < 0.65 else 5

		var rarity: Dictionary = MangaCatalog.get_rarity(rarity_id)
		var issue: Dictionary = MangaCatalog.pick_weighted_issue(rng, rarity_id >= 3)
		if duplicate_showcase and slot == count - 1:
			issue = MangaCatalog.ISSUE_PROFILES[0] # Vol. 1 Debut for the Foil/Grail showcase!
		elif slot == 0:
			issue = MangaCatalog.ISSUE_PROFILES[rng.randi_range(5, 8)] # Standard / Reprint for cheap starter

		var cond: Dictionary = MangaCatalog.pick_weighted_condition(rng, rarity_id)

		var raw_price: float = float(series["base_price"]) \
			* float(issue["mult"]) \
			* float(rarity["mult"]) \
			* float(cond["mult"]) \
			* rng.randf_range(0.92, 1.08)

		# Keep even the top Grail affordable (max ~58% of starting cash) so the player can play it!
		var max_cap: float = starting_cash * (0.52 if rarity_id >= 5 else 0.42)
		var base_fair: float = clampf(raw_price, 14.0, maxf(180.0, max_cap))
		base_fair = round(base_fair * 2.0) * 0.5

		# Seed 18 ticks of realistic pre-bell history
		var hist: Array[float] = []
		var sim_p: float = base_fair * rng.randf_range(0.92, 1.08)
		var vol: float = float(series["volatility"]) * float(rarity["vol_mult"])
		for _h in range(18):
			var pull: float = (base_fair - sim_p) / maxf(1.0, base_fair) * 0.14
			var step_pct: float = pull + rng.randf_range(-vol * 0.65, vol * 0.65)
			sim_p = maxf(6.0, sim_p * (1.0 + step_pct))
			hist.append(sim_p)

		var open_p: float = hist[hist.size() - 1]
		var short_code: String = "%s • %s" % [str(series["ticker"]), str(issue["code"])]

		listings.append({
			"slot": slot,
			"listing_id": "%s_%d" % [str(series["id"]), slot],
			"series_id": series["id"],
			"ticker": str(series["ticker"]),
			"short_code": short_code,
			"title": str(series["title"]),
			"author": str(series["author"]),
			"imprint": str(series["imprint"]),
			"genre": str(series["genre"]),
			"synopsis": str(series["synopsis"]),
			"accent": series["accent"],
			"secondary": series["secondary"],
			"issue_code": str(issue["code"]),
			"issue_tag": str(issue["tag"]),
			"issue_mult": float(issue["mult"]),
			"rarity_id": rarity_id,
			"rarity_label": str(rarity["label"]),
			"rarity_short": str(rarity["short"]),
			"rarity_mult": float(rarity["mult"]),
			"rarity_color": rarity["color"],
			"holo": float(rarity["holo"]),
			"rainbow": float(rarity["rainbow"]),
			"condition_grade": str(cond["grade"]),
			"condition_mult": float(cond["mult"]),
			"volatility": vol,
			"intrinsic_price": base_fair,
			"open_price": open_p,
			"price": open_p,
			"prev_price": open_p,
			"session_high": open_p,
			"session_low": open_p,
			"history": hist,
			"catalyst_marks": [], # Array of {tick_index, bullish, label}
			"momentum": 0.0,
			"owned": 0,
			"avg_cost": 0.0,
			"realized_pnl": 0.0,
			"flash_timer": 0.0,
			"flash_dir": 0, # +1 up, -1 down
		})


func step(delta: float) -> void:
	if not is_running or is_paused or is_closed:
		return

	elapsed += delta
	time_left = maxf(0.0, time_left - delta)

	# Decay visual flash timers on listings
	for item in listings:
		var ft: float = float(item["flash_timer"])
		if ft > 0.0:
			item["flash_timer"] = maxf(0.0, ft - delta)

	# Urgent final 15 seconds heartbeat ticks
	if time_left <= 15.0 and time_left > 0.0:
		var sec_ceil: int = int(ceil(time_left))
		if sec_ceil != _last_urgent_sec:
			_last_urgent_sec = sec_ceil
			urgent_second.emit(sec_ceil)

	# Advance Hype Brief spawning & countdowns
	_update_briefs(delta)

	# Market price tick cadence (speeds up slightly during Closing Bell Panic!)
	var speed_mult: float = 1.25 if time_left <= 15.0 else 1.0
	_tick_accum += delta * speed_mult
	if _tick_accum >= tick_interval:
		_tick_accum -= tick_interval
		_advance_market_prices()

	if time_left <= 0.0:
		_close_session()


func _update_briefs(delta: float) -> void:
	# Spawn advance briefs far ahead of impact!
	if elapsed >= _next_brief_spawn_at and time_left > 19.0:
		var active_upcoming: int = 0
		for b in briefs:
			if str(b["state"]) == "UPCOMING":
				active_upcoming += 1
		if active_upcoming < 4:
			_spawn_advance_brief()
			if _initial_briefs_dropped < 2:
				_initial_briefs_dropped += 1
				_next_brief_spawn_at = elapsed + 1.15
			else:
				_next_brief_spawn_at = elapsed + rng.randf_range(8.5, 12.5)

	# Tick every brief countdown & active wave
	var max_active_glow: float = 0.0
	for b in briefs:
		var st: String = str(b["state"])
		if st == "UPCOMING":
			var cd: float = float(b["countdown"]) - delta
			b["countdown"] = maxf(0.0, cd)
			if cd <= 0.0:
				_trigger_brief(b)
		elif st == "ACTIVE":
			var rem: float = float(b["active_left"]) - delta
			b["active_left"] = maxf(0.0, rem)
			max_active_glow = maxf(max_active_glow, 1.0)
			if rem <= 0.0:
				b["state"] = "COOLING"
				b["cool_left"] = 6.5
		elif st == "COOLING":
			var cr: float = float(b["cool_left"]) - delta
			b["cool_left"] = maxf(0.0, cr)
			max_active_glow = maxf(max_active_glow, 0.35)
			if cr <= 0.0:
				b["state"] = "EXPIRED"

	# Keep only relevant recent briefs (upcoming, active, cooling, plus 1 latest expired)
	var pruned: Array[Dictionary] = []
	var expired_kept: int = 0
	for i in range(briefs.size() - 1, -1, -1):
		var b: Dictionary = briefs[i]
		if str(b["state"]) == "EXPIRED":
			if expired_kept < 1:
				pruned.push_front(b)
				expired_kept += 1
		else:
			pruned.push_front(b)
	briefs = pruned
	active_hype_intensity = lerpf(active_hype_intensity, max_active_glow, clampf(delta * 4.0, 0.0, 1.0))


func _spawn_advance_brief() -> void:
	if listings.is_empty():
		return

	# Pick a listing that does not already have an UPCOMING brief
	var candidates: Array[int] = []
	for i in range(listings.size()):
		var busy: bool = false
		for b in briefs:
			if int(b["slot"]) == i and (str(b["state"]) == "UPCOMING" or str(b["state"]) == "ACTIVE"):
				busy = true
				break
		if not busy:
			candidates.append(i)
	if candidates.is_empty():
		return

	var slot: int = candidates[rng.randi_range(0, candidates.size() - 1)]
	var item: Dictionary = listings[slot]
	var series: Dictionary = MangaCatalog.get_series_by_id(item["series_id"])

	# ~72% bullish hype opportunities (so you hunt great deals!), ~28% bearish warnings (dump before crash!)
	var is_bullish: bool = rng.randf() < 0.72
	if _initial_briefs_dropped == 0:
		is_bullish = true # First opening brief is ALWAYS an exciting buying lead!

	var pool: Array = series["bull_briefs"] if is_bullish else series["bear_briefs"]
	var headline: String = str(pool[rng.randi_range(0, pool.size() - 1)])

	# Signal tier & reliability
	var sig_roll: float = rng.randf()
	var source_tag: String = "VERIFIED LEAK"
	var reliability: float = 0.96
	if sig_roll < 0.34:
		source_tag = "OFFICIAL PRESS"
		reliability = 1.00
	elif sig_roll > 0.72 and _initial_briefs_dropped >= 2:
		source_tag = "FORUM RUMOR"
		reliability = clampf(0.74 + GameState.get_rumor_reliability_bonus(), 0.74, 0.98)

	# Strength scales with rarity & excitement!
	var mag_roll: float = rng.randf()
	var strength_tier: int = 2 # 1 = Mild, 2 = Strong, 3 = MEGA
	var target_pct: float = 0.0
	var strength_label: String = ""
	if is_bullish:
		if mag_roll > 0.65:
			strength_tier = 3
			target_pct = rng.randf_range(0.54, 0.88)
			strength_label = "MEGA HYPE"
		elif mag_roll > 0.25:
			strength_tier = 2
			target_pct = rng.randf_range(0.32, 0.52)
			strength_label = "STRONG SURGE"
		else:
			strength_tier = 1
			target_pct = rng.randf_range(0.18, 0.30)
			strength_label = "RISING BUZZ"
	else:
		if mag_roll > 0.58:
			strength_tier = 3
			target_pct = -rng.randf_range(0.30, 0.46)
			strength_label = "REPRINT CRASH"
		else:
			strength_tier = 2
			target_pct = -rng.randf_range(0.18, 0.29)
			strength_label = "HYPE DIP"

	# Lead time FAR in advance so player can grab a bargain before the market reacts!
	var lead_bonus: float = GameState.get_brief_lead_bonus()
	var base_lead: float = rng.randf_range(16.0, 24.0) + lead_bonus
	# Make sure brief fires with at least 9 seconds left before Closing Bell!
	var max_lead: float = maxf(8.0, time_left - 10.5)
	var lead_sec: float = clampf(base_lead, 8.0, max_lead)

	# Subtle pre-news bargain discount on bullish leads so early buyers truly get a sweet deal!
	if is_bullish:
		item["momentum"] = float(item["momentum"]) - 0.018

	var brief: Dictionary = {
		"id": _next_brief_id,
		"slot": slot,
		"series_id": item["series_id"],
		"ticker": str(item["ticker"]),
		"short_code": str(item["short_code"]),
		"title": str(item["title"]),
		"issue_code": str(item["issue_code"]),
		"rarity_short": str(item["rarity_short"]),
		"rarity_color": item["rarity_color"],
		"headline": headline,
		"source_tag": source_tag,
		"reliability": reliability,
		"is_bullish": is_bullish,
		"strength_tier": strength_tier,
		"strength_label": strength_label,
		"projected_pct": target_pct,
		"actual_pct": target_pct,
		"lead_total": lead_sec,
		"countdown": lead_sec,
		"active_total": rng.randf_range(10.5, 13.5),
		"active_left": 0.0,
		"cool_left": 0.0,
		"state": "UPCOMING", # UPCOMING -> ACTIVE -> COOLING -> EXPIRED
		"debunked": false,
	}
	_next_brief_id += 1
	briefs.append(brief)
	brief_arrived.emit(brief)


func _trigger_brief(b: Dictionary) -> void:
	var slot: int = int(b["slot"])
	var item: Dictionary = listings[slot]
	var rel: float = float(b["reliability"])
	var fired_true: bool = rng.randf() <= rel

	b["state"] = "ACTIVE"
	b["active_left"] = float(b["active_total"])

	if not fired_true:
		b["debunked"] = true
		b["actual_pct"] = -0.06 if bool(b["is_bullish"]) else 0.08
		b["strength_label"] = "RUMOR DEBUNKED"
	else:
		b["debunked"] = false
		b["actual_pct"] = float(b["projected_pct"])
		# Immediate opening catalyst jolt so player sees the instant reaction on chart!
		var jolt: float = float(b["actual_pct"]) * 0.24
		item["momentum"] = float(item["momentum"]) + jolt * 0.45

	# Record whether player positioned before the brief went public!
	var owned_now: int = int(item["owned"])
	if bool(b["is_bullish"]) and not bool(b["debunked"]) and owned_now > 0:
		_brief_owned_flags[int(b["id"])] = true
		briefs_capitalized += 1

	# Stamp catalyst marker onto listing's chart history
	var hist: Array = item["history"]
	var marks: Array = item["catalyst_marks"]
	marks.append({
		"idx": hist.size() - 1,
		"bullish": float(b["actual_pct"]) >= 0.0,
		"label": "🔥" if float(b["actual_pct"]) >= 0.0 else "📉",
	})

	brief_triggered.emit(b)


func _advance_market_prices() -> void:
	var delta_sum: float = 0.0
	var panic_vol: float = 1.32 if time_left <= 15.0 else 1.0

	for slot in range(listings.size()):
		var item: Dictionary = listings[slot]
		var old_p: float = float(item["price"])
		var fair_p: float = float(item["intrinsic_price"])
		var vol: float = float(item["volatility"]) * panic_vol

		# Check active / cooling brief forces targeting this listing
		var catalyst_push: float = 0.0
		var has_active_catalyst: bool = false
		for b in briefs:
			if int(b["slot"]) != slot:
				continue
			var st: String = str(b["state"])
			var actual_pct: float = float(b["actual_pct"])
			if st == "ACTIVE":
				has_active_catalyst = true
				var dur_ticks: float = maxf(4.0, float(b["active_total"]) / tick_interval)
				var prog: float = 1.0 - (float(b["active_left"]) / maxf(0.1, float(b["active_total"])))
				# Strong wave peaking around 65% of active window
				var wave_shape: float = sin(clampf(prog, 0.0, 1.0) * PI) * 1.45
				catalyst_push += (actual_pct / dur_ticks) * wave_shape
			elif st == "COOLING":
				# Mild post-hype profit-taking pullback so timing your exit matters!
				catalyst_push += -actual_pct * 0.018

		# Mean reversion (relaxed while a hype catalyst is pushing price!)
		var rev_strength: float = 0.025 if has_active_catalyst else 0.09
		var reversion: float = ((fair_p - old_p) / maxf(1.0, fair_p)) * rev_strength

		# Momentum decay + stochastic floor fluctuation
		var mom: float = float(item["momentum"]) * 0.62
		var noise: float = rng.randf_range(-vol, vol) * 0.72
		var total_pct: float = clampf(reversion + mom + noise + catalyst_push, -0.22, 0.28)

		var new_p: float = maxf(4.0, old_p * (1.0 + total_pct))
		new_p = round(new_p * 100.0) / 100.0

		item["prev_price"] = old_p
		item["price"] = new_p
		item["momentum"] = mom + noise * 0.25 + catalyst_push * 0.18
		item["session_high"] = maxf(float(item["session_high"]), new_p)
		item["session_low"] = minf(float(item["session_low"]), new_p)

		# Slowly drift intrinsic anchor slightly when huge catalysts hit so prices don't rubberband artificially
		if has_active_catalyst:
			item["intrinsic_price"] = lerpf(fair_p, new_p, 0.08)

		var hist: Array = item["history"]
		hist.append(new_p)
		if hist.size() > HISTORY_MAX:
			hist.remove_at(0)
			# Shift catalyst mark indices left
			var marks: Array = item["catalyst_marks"]
			var kept: Array = []
			for m in marks:
				var ni: int = int(m["idx"]) - 1
				if ni >= 0:
					m["idx"] = ni
					kept.append(m)
			item["catalyst_marks"] = kept

		if absf(new_p - old_p) > 0.02:
			item["flash_timer"] = 0.36
			item["flash_dir"] = 1 if new_p >= old_p else -1

		delta_sum += (new_p - old_p) / maxf(1.0, old_p)

	var avg_delta: float = delta_sum / maxf(1.0, float(listings.size()))
	market_mood = clampf(lerpf(market_mood, clampf(avg_delta * 26.0, -1.0, 1.0), 0.35), -1.0, 1.0)
	market_ticked.emit()


func get_buy_unit_cost(slot: int) -> float:
	if slot < 0 or slot >= listings.size():
		return 0.0
	var p: float = float(listings[slot]["price"])
	var fee: float = GameState.get_commission_rate()
	var rebate: float = GameState.get_buy_rebate_rate()
	return p * (1.0 + fee - rebate)


func get_sell_unit_net(slot: int) -> float:
	if slot < 0 or slot >= listings.size():
		return 0.0
	var p: float = float(listings[slot]["price"])
	var fee: float = GameState.get_commission_rate()
	return p * (1.0 - fee)


func get_max_affordable(slot: int) -> int:
	var unit: float = get_buy_unit_cost(slot)
	if unit <= 0.01:
		return 0
	return int(floor((cash + 0.0001) / unit))


func buy(slot: int, requested_qty: int) -> Dictionary:
	if is_closed or is_paused or slot < 0 or slot >= listings.size():
		return {"ok": false}
	var max_q: int = get_max_affordable(slot)
	var qty: int = mini(requested_qty, max_q)
	if qty <= 0:
		return {"ok": false, "reason": "INSUFFICIENT FUNDS"}

	var item: Dictionary = listings[slot]
	var unit_cost: float = get_buy_unit_cost(slot)
	var total_cost: float = unit_cost * float(qty)
	cash = maxf(0.0, cash - total_cost)

	var prev_owned: int = int(item["owned"])
	var prev_avg: float = float(item["avg_cost"])
	var new_owned: int = prev_owned + qty
	item["avg_cost"] = ((prev_avg * float(prev_owned)) + total_cost) / float(new_owned)
	item["owned"] = new_owned
	day_trades += 1

	GameState.record_purchase(item["series_id"], qty, int(item["rarity_id"]))

	var info: Dictionary = {
		"ok": true,
		"action": "BUY",
		"slot": slot,
		"qty": qty,
		"total": total_cost,
		"profit": 0.0,
		"profit_pct": 0.0,
		"ticker": str(item["ticker"]),
		"title": str(item["title"]),
	}
	trade_executed.emit(info)
	return info


func sell(slot: int, requested_qty: int) -> Dictionary:
	if is_closed or is_paused or slot < 0 or slot >= listings.size():
		return {"ok": false}
	var item: Dictionary = listings[slot]
	var owned: int = int(item["owned"])
	var qty: int = mini(requested_qty, owned)
	if qty <= 0:
		return {"ok": false, "reason": "NO COPIES OWNED"}

	var unit_net: float = get_sell_unit_net(slot)
	var proceeds: float = unit_net * float(qty)
	var cost_basis: float = float(item["avg_cost"]) * float(qty)
	var profit: float = proceeds - cost_basis
	var profit_pct: float = (profit / maxf(1.0, cost_basis)) * 100.0

	cash += proceeds
	item["owned"] = owned - qty
	item["realized_pnl"] = float(item["realized_pnl"]) + profit
	if int(item["owned"]) <= 0:
		item["avg_cost"] = 0.0
	day_trades += 1

	if profit > best_flip_profit:
		best_flip_profit = profit
		best_flip_label = "%s (%s • %s)" % [str(item["title"]), str(item["issue_code"]), str(item["rarity_short"])]
		best_flip_series_id = item["series_id"]

	GameState.record_sale_profit(item["series_id"], str(item["title"]), profit)

	var info: Dictionary = {
		"ok": true,
		"action": "SELL",
		"slot": slot,
		"qty": qty,
		"total": proceeds,
		"profit": profit,
		"profit_pct": profit_pct,
		"ticker": str(item["ticker"]),
		"title": str(item["title"]),
	}
	trade_executed.emit(info)
	return info


func liquidate_all() -> Dictionary:
	var total_sold: int = 0
	var total_profit: float = 0.0
	var total_proceeds: float = 0.0
	for i in range(listings.size()):
		var owned: int = int(listings[i]["owned"])
		if owned > 0:
			var res: Dictionary = sell(i, owned)
			if bool(res.get("ok", false)):
				total_sold += int(res["qty"])
				total_profit += float(res["profit"])
				total_proceeds += float(res["total"])
	return {
		"ok": total_sold > 0,
		"sold": total_sold,
		"profit": total_profit,
		"proceeds": total_proceeds,
	}


func get_portfolio_value() -> float:
	var v: float = 0.0
	for item in listings:
		v += float(item["price"]) * float(int(item["owned"]))
	return v


func get_net_worth() -> float:
	return cash + get_portfolio_value()


func get_day_profit() -> float:
	return get_net_worth() - starting_cash


func get_listing_pct_change(slot: int) -> float:
	if slot < 0 or slot >= listings.size():
		return 0.0
	var item: Dictionary = listings[slot]
	var op: float = maxf(0.01, float(item["open_price"]))
	return ((float(item["price"]) - op) / op) * 100.0


func get_active_brief_for_slot(slot: int) -> Dictionary:
	# Priority: ACTIVE first, then soonest UPCOMING
	for b in briefs:
		if int(b["slot"]) == slot and str(b["state"]) == "ACTIVE":
			return b
	var best: Dictionary = {}
	var min_cd: float = 9999.0
	for b in briefs:
		if int(b["slot"]) == slot and str(b["state"]) == "UPCOMING":
			var cd: float = float(b["countdown"])
			if cd < min_cd:
				min_cd = cd
				best = b
	return best


func get_sorted_briefs() -> Array[Dictionary]:
	var active_list: Array[Dictionary] = []
	var upcoming_list: Array[Dictionary] = []
	var other_list: Array[Dictionary] = []
	for b in briefs:
		var st: String = str(b["state"])
		if st == "ACTIVE":
			active_list.append(b)
		elif st == "UPCOMING":
			upcoming_list.append(b)
		else:
			other_list.append(b)
	upcoming_list.sort_custom(func(a: Dictionary, b_item: Dictionary) -> bool:
		return float(a["countdown"]) < float(b_item["countdown"])
	)
	var merged: Array[Dictionary] = []
	merged.append_array(active_list)
	merged.append_array(upcoming_list)
	merged.append_array(other_list)
	return merged


func _close_session() -> void:
	if is_closed:
		return
	# Auto-liquidate all remaining holdings at closing bell price!
	liquidate_all()
	is_closed = true
	is_running = false

	var final_worth: float = cash
	var profit: float = final_worth - starting_cash
	var roi: float = (profit / maxf(1.0, starting_cash)) * 100.0
	var passed: bool = final_worth >= quota_target

	var grade: String = "C"
	if roi >= 120.0:
		grade = "S+"
	elif roi >= 75.0:
		grade = "S"
	elif passed and roi >= 45.0:
		grade = "A"
	elif passed:
		grade = "B"
	elif roi >= 0.0:
		grade = "C"
	else:
		grade = "D"

	var vault_award: int = GameState.record_day_settlement(day_number, final_worth, profit, briefs_capitalized)

	session_closed.emit({
		"day": day_number,
		"starting_cash": starting_cash,
		"final_worth": final_worth,
		"quota_target": quota_target,
		"profit": profit,
		"roi_pct": roi,
		"passed": passed,
		"grade": grade,
		"trades": day_trades,
		"briefs_hit": briefs_capitalized,
		"best_flip_profit": best_flip_profit,
		"best_flip_label": best_flip_label,
		"best_flip_series_id": best_flip_series_id,
		"vault_award": vault_award,
	})
