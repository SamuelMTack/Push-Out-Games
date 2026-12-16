class_name NumberFormatter
extends RefCounted
## Compact score, combo, and damage formatter.


static func format_int(val: int) -> String:
	var neg: bool = val < 0
	var s: String = str(absi(val))
	var out: String = ""
	var n: int = s.length()
	for i in range(n):
		if i > 0 and (n - i) % 3 == 0:
			out += ","
		out += s[i]
	return ("-" + out) if neg else out


static func format_compact(val: float) -> String:
	var av: float = absf(val)
	if av >= 1_000_000.0:
		return "%.2fM" % (val / 1_000_000.0)
	if av >= 10_000.0:
		return "%.1fK" % (val / 1_000.0)
	return format_int(int(round(val)))
