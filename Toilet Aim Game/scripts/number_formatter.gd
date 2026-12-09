class_name NumberFormatter
extends RefCounted
## Compact and comma-separated number formatting helpers for HUD and shops.


static func format_int(val: int) -> String:
	var s: String = str(absi(val))
	var out: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return ("-" + out) if val < 0 else out


static func format_compact(val: float) -> String:
	var neg: bool = val < 0.0
	var v: float = absf(val)
	var prefix: String = "-" if neg else ""
	if v >= 1_000_000_000.0:
		return "%s%.2fB" % [prefix, v / 1_000_000_000.0]
	if v >= 1_000_000.0:
		return "%s%.2fM" % [prefix, v / 1_000_000.0]
	if v >= 10_000.0:
		return "%s%.1fK" % [prefix, v / 1_000.0]
	return prefix + format_int(int(round(v)))
