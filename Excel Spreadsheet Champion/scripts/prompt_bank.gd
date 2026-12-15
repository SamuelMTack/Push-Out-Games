class_name PromptBank
extends RefCounted
## Curated comedy banks of Pro-Gamer Trash Talk Insults (spaces auto-skipped while holding SPACE),
## Corporate Excel Spreadsheet entries, Enemy Team Rage Replies, Tournament Brackets, and Boss Quips.

## All prompts use clean A-Z letters + visual spaces (spaces & punctuation auto-skip during typing
## so the player NEVER needs to release SPACE while typing insults or press SPACE in Excel!).

const INSULTS_TIER_1: Array[String] = [
	"SKILL ISSUE",
	"NOOB DIFF",
	"FREE ELO",
	"NICE AIM BOT",
	"UNINSTALL NOW",
	"BRONZE BRAIN",
	"EZ CLAP",
	"BOT LOBBY",
	"WRONG BUTTON",
	"LAG EXCUSE",
	"CLIP THAT FAIL",
	"TOUCH GRASS",
	"CARRY ME NOT",
	"ZERO MAP SENSE",
	"POTATO PC",
	"WHIFF CITY",
	"BACK TO TUTORIAL",
	"LOOT PINATA",
]

const INSULTS_TIER_2: Array[String] = [
	"YOUR AIM USES A TRACKPAD",
	"NICE FLASH ON YOUR OWN TEAM",
	"MY GRANDMA HAS FASTER APM",
	"DID YOUR CAT PLAY THAT ROUND",
	"PLUG IN YOUR MOUSE BRO",
	"UNINSTALL AND OPEN EXCEL",
	"PAID ACTORS ON ENEMY TEAM",
	"CTRL Z THAT ULTIMATE",
	"STOP FEEDING CALL CATERING",
	"YOUR PING IS HIGHER THAN YOUR IQ",
	"PLAYING WITH MONITOR OFF",
	"FREE POINTS THANK YOU",
	"YOU MISSED A STATIONARY ROCK",
	"REPORTED FOR BEING A CONE",
	"EVEN THE TUTORIAL BOT CRIED",
	"NICE ROTATION TO NOWHERE",
]

const INSULTS_TIER_3: Array[String] = [
	"YOU HAVE NEGATIVE MACRO SYNERGY",
	"I AM BEATING YOU BETWEEN MEETINGS",
	"MY SPREADSHEET HAS MORE DAMAGE",
	"YOU PLAY LIKE AN EXPIRED TRIAL",
	"IMAGINE LOSING TO AN ACCOUNTANT",
	"I JUST CLUTCHED WHILE AUDITING",
	"YOUR STRAT BELONGS IN THE TRASH",
	"ENEMY CARRY IS ON PTO TODAY",
	"NICE TRY SEE YOU IN BRONZE",
	"I AM MULTITASKING YOUR DEFEAT",
	"CHECK MY PIVOT TABLE OF YOUR LOSS",
	"YOU NEED A PATCH FOR YOUR HANDS",
	"SURRENDER BEFORE MY BOSS WALKS BY",
	"HOLDING SPACE AND STILL TOP FRAG",
]

const INSULTS_TIER_4: Array[String] = [
	"I AM LITERALLY ON COMPANY WIFI DESTROYING YOU",
	"MY BOSS THINKS THIS IS A QUARTERLY FORECAST",
	"YOU JUST GOT DIFFED BY A MID LEVEL ANALYST",
	"FILING YOUR ENTIRE SQUAD UNDER TAX WRITE OFF",
	"YOUR ESPORTS CAREER IS A CIRCULAR REFERENCE",
	"THIS MATCH IS EASIER THAN VLOOKUP ON FRIDAY",
	"I TYPE FASTER WITH ONE THUMB ON SPACEBAR",
	"YOUR TEAM MORALE JUST DROPPED BELOW BUDGET",
	"PACK IT UP IM CLOCKING OUT AS CHAMPION",
	"SCHEDULING A MEETING TO DISCUSS YOUR WHIFF",
]

const ENEMY_HANDLES: Array[String] = [
	"xX_SnipeGod_Xx",
	"NoScopeGary",
	"TiltedTimmy",
	"LagMaster9000",
	"CarryOrFeed",
	"BronzeWarlord",
	"KeyboardSmasher",
	"PingDiffAndy",
]

const ENEMY_REPLIES: Array[String] = [
	"BRO MY MOUSE BATTERY DIED!!",
	"STOP TYPING AND PLAY THE GAME",
	"REPORTED FOR EMOTIONAL DAMAGE",
	"WAIT TIL MY ULTIMATE IS UP",
	"WHO EVEN ARE YOU??",
	"LAG!! THIS SERVER IS RIGGED!!",
	"STOP ROASTING ME IM CRYING",
	"MY TEAM IS LITERALLY THROWING",
	"NO WAY AN ACCOUNTANT DIFFED US",
	"GG GO NEXT IM UNINSTALLING",
	"HOW ARE YOU TYPING SO FAST?!",
	"CALL A TIMEOUT MY HANDS ARE SHAKING",
	"REPORT HIM FOR CYBERBULLYING",
	"OKAY THAT ONE ACTUALLY HURT",
]

## Corporate Excel entries: clean A-Z prompt + realistic Excel display metadata for the live grid
const EXCEL_TASKS_SHORT: Array[Dictionary] = [
	{"prompt": "REVENUE", "formula": "=SUM(B2:B9)", "value": "$148,200", "delta": "+14.2%", "dept": "North Sales"},
	{"prompt": "SYNERGY", "formula": "=AVERAGE(C2:C8)", "value": "98.4%", "delta": "+6.8%", "dept": "Exec Ops"},
	{"prompt": "BUDGET", "formula": "=B4-C4", "value": "$62,450", "delta": "+4.1%", "dept": "Finance"},
	{"prompt": "PAYROLL", "formula": "=SUMIF(A:A,D2)", "value": "$91,800", "delta": "+1.9%", "dept": "HR Core"},
	{"prompt": "FORECAST", "formula": "=TREND(B2:E2)", "value": "$214,000", "delta": "+19.5%", "dept": "Growth"},
	{"prompt": "MARGIN", "formula": "=(B5-C5)/B5", "value": "42.7%", "delta": "+8.3%", "dept": "Product"},
	{"prompt": "INVOICE", "formula": "=VLOOKUP(A7,F:G,2)", "value": "$18,920", "delta": "+11.0%", "dept": "Billing"},
	{"prompt": "LEDGER", "formula": "=ROUND(SUM(D:D),2)", "value": "$305,110", "delta": "+9.4%", "dept": "Audit"},
	{"prompt": "METRICS", "formula": "=MAX(B2:F7)", "value": "99.1 pts", "delta": "+12.6%", "dept": "Analytics"},
	{"prompt": "QUARTER", "formula": "=SUM(E2:E9)*1.12", "value": "$412,900", "delta": "+22.1%", "dept": "Q4 Rollup"},
	{"prompt": "BALANCE", "formula": "=C9-D9", "value": "$77,640", "delta": "+5.5%", "dept": "Treasury"},
	{"prompt": "TARGETS", "formula": "=IF(B8>50,OK,LOW)", "value": "106.3%", "delta": "+15.0%", "dept": "KPI Desk"},
	{"prompt": "VLOOKUP", "formula": "=VLOOKUP(B3,A:E,4)", "value": "#MATCHED", "delta": "+10.0%", "dept": "Data Ops"},
	{"prompt": "DIVIDEND", "formula": "=B6*0.085", "value": "$34,500", "delta": "+7.2%", "dept": "Board"},
]

const EXCEL_TASKS_LONG: Array[Dictionary] = [
	{"prompt": "PIVOT TABLE", "formula": "=GETPIVOTDATA(Q4)", "value": "$528,400", "delta": "+24.8%", "dept": "BI Suite"},
	{"prompt": "PROFIT MARGIN", "formula": "=(REV-COGS)/REV", "value": "48.2%", "delta": "+11.4%", "dept": "Margin HQ"},
	{"prompt": "FISCAL AUDIT", "formula": "=AUDIT_PASS(A1:G9)", "value": "VERIFIED", "delta": "+100%", "dept": "Compliance"},
	{"prompt": "CASH FLOW", "formula": "=NPV(0.08,B2:G2)", "value": "$196,750", "delta": "+16.3%", "dept": "Treasury"},
	{"prompt": "BOARD DECK", "formula": "=EXPORT_SLIDES()", "value": "READY", "delta": "+18.0%", "dept": "VP Brief"},
	{"prompt": "SALES FUNNEL", "formula": "=COUNTIF(C:C,WON)", "value": "1,420", "delta": "+27.5%", "dept": "Pipeline"},
	{"prompt": "COST CUTTING", "formula": "=MIN(D2:D12)*0.85", "value": "-$44,200", "delta": "+13.9%", "dept": "Efficiency"},
	{"prompt": "TAX LEDGER", "formula": "=SUM(F2:F12)*0.21", "value": "$83,110", "delta": "+3.7%", "dept": "Tax Dept"},
	{"prompt": "RISK MATRIX", "formula": "=STDEV(B2:F9)", "value": "LOW 0.04", "delta": "+9.2%", "dept": "Strategy"},
	{"prompt": "ANNUAL REVIEW", "formula": "=RATING(EXCEL_GOD)", "value": "EXCEEDS", "delta": "+35.0%", "dept": "HR Review"},
	{"prompt": "QUARTER REPORT", "formula": "=CONSOLIDATE(Q1:Q4)", "value": "$1.24M", "delta": "+29.4%", "dept": "Executive"},
	{"prompt": "GROWTH CHART", "formula": "=SPARKLINE(B2:G2)", "value": "UP +31%", "delta": "+31.0%", "dept": "Forecast"},
]

## Tournament Match Ladder (5 named rounds + seamless Endless Championship Defense)
const TOURNAMENT_MATCHES: Array[Dictionary] = [
	{
		"match_num": 1,
		"stage": "OPEN QUALIFIER",
		"enemy_team": "Team Basement Dwellers",
		"enemy_morale": 100.0,
		"time_sec": 78.0,
		"prize_cash": 180,
		"insult_tier_max": 2,
		"boss_quota": 2,
		"viewers": "42.8K",
	},
	{
		"match_num": 2,
		"stage": "QUARTERFINALS",
		"enemy_team": "Ctrl-Alt-Defeat",
		"enemy_morale": 145.0,
		"time_sec": 80.0,
		"prize_cash": 280,
		"insult_tier_max": 3,
		"boss_quota": 2,
		"viewers": "118.4K",
	},
	{
		"match_num": 3,
		"stage": "SEMIFINALS",
		"enemy_team": "404 Aim Not Found",
		"enemy_morale": 195.0,
		"time_sec": 84.0,
		"prize_cash": 420,
		"insult_tier_max": 3,
		"boss_quota": 3,
		"viewers": "286.1K",
	},
	{
		"match_num": 4,
		"stage": "REGIONAL FINALS",
		"enemy_team": "Zero Synergy Gaming",
		"enemy_morale": 250.0,
		"time_sec": 88.0,
		"prize_cash": 600,
		"insult_tier_max": 4,
		"boss_quota": 3,
		"viewers": "512.9K",
	},
	{
		"match_num": 5,
		"stage": "GRAND FINALS",
		"enemy_team": "MegaCorp Esports",
		"enemy_morale": 315.0,
		"time_sec": 92.0,
		"prize_cash": 950,
		"insult_tier_max": 4,
		"boss_quota": 4,
		"viewers": "1.24M",
	},
]

const BOSS_APPROACH_QUIPS: Array[String] = [
	"Just circling back...",
	"Checking Q4 synergy...",
	"Got those spreadsheets?",
	"Quick desk audit!",
	"Let's touch base!",
	"How's that pivot table?",
]

const BOSS_FAKEOUT_QUIPS: Array[String] = [
	"Oh, nice work Brenda!",
	"Wait, forgot my stapler...",
	"Hold on, phone call!",
	"Coffee refill first...",
]

const BOSS_WATCH_QUIPS: Array[String] = [
	"Show me those Q4 numbers!",
	"Let's see that spreadsheet hustle!",
	"Keep typing, I love productivity!",
	"Audit team needs those cells!",
	"Type faster, synergy waits for no one!",
]

const BOSS_IDLE_QUIPS: Array[String] = [
	"Why aren't you typing?!",
	"Staring at empty cells?",
	"Hello? Fingers on the keys!",
	"Is your keyboard broken?!",
]

const BOSS_IMPRESSED_QUIPS: Array[String] = [
	"Ooh, crisp formatting!",
	"NOW that's synergy!",
	"Look at those pivot tables!",
	"Cleanest VLOOKUP all quarter!",
	"Those margins are immaculate!",
]

const BOSS_SATISFIED_QUIPS: Array[String] = [
	"PROMOTION MATERIAL! Keep it up!",
	"Employee of the Month energy!",
	"Give this kid a pizza party!",
	"Best Excel Champ on floor 4!",
	"Immaculate Q4 hustle! Carry on!",
]

const BOSS_CAUGHT_QUIPS: Array[String] = [
	"IS THAT ESPORTS ON COMPANY TIME?!",
	"WHAT IS THAT NEON ON YOUR MONITOR?!",
	"ARE YOU GAMING AT YOUR CUBICLE?!",
	"HR IS GOING TO HEAR ABOUT THIS!",
	"GET BACK TO EXCEL RIGHT NOW!",
]


static func get_match_config(match_num: int) -> Dictionary:
	if match_num <= TOURNAMENT_MATCHES.size():
		return TOURNAMENT_MATCHES[maxi(0, match_num - 1)].duplicate(true)
	var extra: int = match_num - TOURNAMENT_MATCHES.size()
	var endless_teams: Array[String] = [
		"Alt-Tab Assassins",
		"Overtime Overlords",
		"Reply-All Raiders",
		"Deadline Destroyers",
		"KPI Kings",
		"Quarterly Crushers",
	]
	return {
		"match_num": match_num,
		"stage": "TITLE DEFENSE #%d" % extra,
		"enemy_team": endless_teams[(extra - 1) % endless_teams.size()],
		"enemy_morale": 330.0 + float(extra) * 55.0,
		"time_sec": 92.0 + minf(float(extra) * 2.0, 14.0),
		"prize_cash": 950 + extra * 240,
		"insult_tier_max": 4,
		"boss_quota": mini(5, 3 + int(extra / 2)),
		"viewers": "%.2fM" % (1.25 + float(extra) * 0.28),
	}


static func pick_insult(match_num: int, difficulty: int, last_prompt: String = "") -> String:
	var pool: Array[String] = []
	var max_tier: int = clampi(match_num + (1 if difficulty == 2 else 0), 1, 4)
	if difficulty == 0:
		max_tier = mini(max_tier, 3)

	if max_tier == 1:
		pool.append_array(INSULTS_TIER_1)
	elif max_tier == 2:
		pool.append_array(INSULTS_TIER_1)
		pool.append_array(INSULTS_TIER_2)
	elif max_tier == 3:
		pool.append_array(INSULTS_TIER_2)
		pool.append_array(INSULTS_TIER_3)
	else:
		pool.append_array(INSULTS_TIER_2)
		pool.append_array(INSULTS_TIER_3)
		pool.append_array(INSULTS_TIER_4)

	var candidate: String = pool[randi() % pool.size()]
	var tries: int = 0
	while candidate == last_prompt and tries < 6:
		candidate = pool[randi() % pool.size()]
		tries += 1
	return candidate


static func pick_excel_task(match_num: int, difficulty: int, last_prompt: String = "") -> Dictionary:
	var pool: Array[Dictionary] = []
	pool.append_array(EXCEL_TASKS_SHORT)
	if match_num >= 2 or difficulty >= 1:
		pool.append_array(EXCEL_TASKS_LONG)
	if match_num >= 4 and difficulty >= 1:
		pool.append_array(EXCEL_TASKS_LONG)

	var item: Dictionary = pool[randi() % pool.size()]
	var tries: int = 0
	while str(item["prompt"]) == last_prompt and tries < 6:
		item = pool[randi() % pool.size()]
		tries += 1
	return item.duplicate(true)


static func pick_enemy_reply() -> Dictionary:
	return {
		"handle": ENEMY_HANDLES[randi() % ENEMY_HANDLES.size()],
		"text": ENEMY_REPLIES[randi() % ENEMY_REPLIES.size()],
	}


static func pick_quip(list: Array[String]) -> String:
	if list.is_empty():
		return ""
	return list[randi() % list.size()]


static func is_typable_char(ch: String) -> bool:
	if ch.is_empty():
		return false
	var c: int = ch.unicode_at(0)
	return (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or (c >= 48 and c <= 57)


static func advance_past_non_typable(prompt: String, idx: int) -> int:
	var i: int = idx
	while i < prompt.length() and not is_typable_char(prompt.substr(i, 1)):
		i += 1
	return i


static func count_typable_chars(prompt: String) -> int:
	var total: int = 0
	for i in range(prompt.length()):
		if is_typable_char(prompt.substr(i, 1)):
			total += 1
	return total
