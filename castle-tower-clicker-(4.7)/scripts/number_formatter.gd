class_name NumberFormatter
extends RefCounted
## Compact and exact number, altitude, and Roman numeral formatting for endless clicker scales.

const SUFFIXES: Array[String] = [
	"", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd", "Td"
]


static func compact(value: float) -> String:
	if is_nan(value) or is_inf(value):
		return "∞"
	var neg: bool = value < 0.0
	var v: float = absf(value)
	var prefix: String = "-" if neg else ""
	if v < 1000.0:
		return "%s%d" % [prefix, int(floor(v + 0.0001))]
	if v < 10000.0:
		return "%s%s" % [prefix, _with_commas(int(floor(v + 0.0001)))]

	var tier: int = 0
	var scaled: float = v
	while scaled >= 1000.0 and tier < SUFFIXES.size() - 1:
		scaled /= 1000.0
		tier += 1

	if scaled >= 1000.0:
		var exp10: int = int(floor(log(v) / log(10.0)))
		var mantissa: float = v / pow(10.0, float(exp10))
		return "%s%.2fe%d" % [prefix, mantissa, exp10]

	if scaled < 10.0:
		return "%s%.2f%s" % [prefix, scaled, SUFFIXES[tier]]
	if scaled < 100.0:
		return "%s%.1f%s" % [prefix, scaled, SUFFIXES[tier]]
	return "%s%.0f%s" % [prefix, scaled, SUFFIXES[tier]]


static func compact_rate(value: float) -> String:
	var v: float = maxf(0.0, value)
	if v < 10.0:
		return "%.1f" % v
	if v < 1000.0:
		return "%.0f" % v
	return compact(v)


static func exact(value: float) -> String:
	var neg: bool = value < 0.0
	var n: int = int(floor(absf(value) + 0.0001))
	return ("-" if neg else "") + _with_commas(n)


static func format_altitude(meters: float) -> String:
	var m: float = maxf(0.0, meters)
	if m < 100.0:
		return "%.1f m" % m
	if m < 10000.0:
		return "%s m" % _with_commas(int(floor(m)))
	if m < 1000000.0:
		return "%.2f km" % (m / 1000.0)
	if m < 1000000000.0:
		return "%.2f Mm" % (m / 1000000.0)
	return "%s km" % compact(m / 1000.0)


static func to_roman(num: int) -> String:
	var n: int = maxi(1, num)
	if n > 3999:
		return str(n)
	var vals: Array[int] = [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1]
	var syms: Array[String] = ["M", "CM", "D", "CD", "C", "XC", "L", "XL", "X", "IX", "V", "IV", "I"]
	var out: String = ""
	for i in range(vals.size()):
		while n >= vals[i]:
			out += syms[i]
			n -= vals[i]
	return out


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
