class_name NumberFormatter
extends RefCounted
## Compact, currency, and percentage formatting helpers for Manga Exchange.


static func compact(value: float) -> String:
	var neg: bool = value < 0.0
	var v: float = absf(value)
	var prefix: String = "-" if neg else ""
	if v < 1000.0:
		return "%s%d" % [prefix, int(floor(v + 0.0001))]
	if v < 10000.0:
		return "%s%s" % [prefix, _with_commas(int(floor(v + 0.0001)))]
	if v < 1000000.0:
		return "%s%.2fK" % [prefix, v / 1000.0] if v < 100000.0 else "%s%.1fK" % [prefix, v / 1000.0]
	if v < 1000000000.0:
		return "%s%.2fM" % [prefix, v / 1000000.0] if v < 100000000.0 else "%s%.1fM" % [prefix, v / 1000000.0]
	return "%s%.2fB" % [prefix, v / 1000000000.0]


static func exact(value: float) -> String:
	var neg: bool = value < 0.0
	var n: int = int(floor(absf(value) + 0.0001))
	return ("-" if neg else "") + _with_commas(n)


static func cash(value: float) -> String:
	var neg: bool = value < 0.0
	return "%s$%s" % ["-" if neg else "", exact(absf(value))]


static func cash_precise(value: float) -> String:
	var neg: bool = value < 0.0
	var v: float = absf(value)
	var prefix: String = "-$" if neg else "$"
	if v >= 1000.0:
		return "%s%s" % [prefix, _with_commas(int(round(v)))]
	if v >= 100.0:
		return "%s%.1f" % [prefix, v]
	return "%s%.2f" % [prefix, v]


static func signed_cash(value: float) -> String:
	if absf(value) < 0.5:
		return "$0"
	var sign_txt: String = "+" if value >= 0.0 else "-"
	return "%s$%s" % [sign_txt, exact(absf(value))]


static func signed_pct(pct: float) -> String:
	var sign_txt: String = "+" if pct >= 0.0 else ""
	return "%s%.1f%%" % [sign_txt, pct]


static func clock(seconds: float) -> String:
	var s: float = maxf(0.0, seconds)
	var mins: int = int(floor(s / 60.0))
	var rem: float = s - float(mins) * 60.0
	if s < 15.0:
		return "%02d:%04.1f" % [mins, rem]
	return "%02d:%02d" % [mins, int(floor(rem))]


static func _with_commas(n: int) -> String:
	var raw: String = str(n)
	var out: String = ""
	var count: int = 0
	for i in range(raw.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = raw[i] + out
		count += 1
	return out
