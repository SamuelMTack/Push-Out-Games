class_name NumberFormatter
extends RefCounted
## Compact and comma-separated number formatting for points, depth, and stats.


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
	if v < 1000000000000.0:
		return "%s%.2fB" % [prefix, v / 1000000000.0] if v < 100000000000.0 else "%s%.1fB" % [prefix, v / 1000000000.0]
	return "%s%.2fT" % [prefix, v / 1000000000000.0]


static func exact(value: float) -> String:
	var neg: bool = value < 0.0
	var n: int = int(floor(absf(value) + 0.0001))
	return ("-" if neg else "") + _with_commas(n)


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
