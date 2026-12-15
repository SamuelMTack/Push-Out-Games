class_name TickerTape
extends Control
## Smoothly scrolling Akihabara Stock Exchange LED ticker tape bar.

const SCROLL_SPEED := 72.0

var _segments: Array[Dictionary] = [] # {text: String, color: Color, width: float}
var _total_width: float = 600.0
var _offset: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(0.0, 26.0)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func update_from_engine(engine: MarketEngine) -> void:
	var font: Font = ThemeDB.fallback_font
	var fsize: int = 12
	_segments.clear()
	_total_width = 0.0

	# First add urgent upcoming / active Hype Briefs to the wire!
	for b in engine.get_sorted_briefs():
		var st: String = str(b["state"])
		if st == "ACTIVE":
			var bull: bool = float(b["actual_pct"]) >= 0.0
			var msg: String = "  ★ LIVE WAVE: %s %s (%s)  •" % [
				str(b["ticker"]),
				str(b["strength_label"]),
				str(b["issue_code"]),
			]
			_append_seg(msg, UiThemeFactory.ACCENT_GOLD if bull else UiThemeFactory.ACCENT_BEAR, font, fsize)
		elif st == "UPCOMING":
			var msg2: String = "  ⚡ ADVANCE BRIEF [%ds]: %s %s — %s  •" % [
				int(ceil(float(b["countdown"]))),
				str(b["ticker"]),
				str(b["issue_code"]),
				str(b["strength_label"]),
			]
			_append_seg(msg2, UiThemeFactory.ACCENT_CYAN if bool(b["is_bullish"]) else UiThemeFactory.ACCENT_AMBER, font, fsize)

	# Then add all live manga tickers!
	for i in range(engine.listings.size()):
		var item: Dictionary = engine.listings[i]
		var pct: float = engine.get_listing_pct_change(i)
		var arrow: String = "▲" if pct >= 0.0 else "▼"
		var col: Color = UiThemeFactory.ACCENT_BULL if pct >= 0.0 else UiThemeFactory.ACCENT_BEAR
		var txt: String = "  %s [%s %s] %s %s%s  •" % [
			str(item["ticker"]),
			str(item["issue_code"]),
			str(item["rarity_short"]),
			NumberFormatter.cash_precise(float(item["price"])),
			arrow,
			NumberFormatter.signed_pct(pct),
		]
		_append_seg(txt, col, font, fsize)

	if _total_width < 200.0:
		_append_seg("  TOKYO MANGA EXCHANGE LIVE FLOOR — BUY THE HYPE, BEAT THE BELL!  •", UiThemeFactory.ACCENT_CYAN, font, fsize)


func set_demo_items(items: Array[Dictionary]) -> void:
	var font: Font = ThemeDB.fallback_font
	var fsize: int = 12
	_segments.clear()
	_total_width = 0.0
	for it in items:
		_append_seg(str(it["text"]), it["color"] as Color, font, fsize)


func _append_seg(txt: String, col: Color, font: Font, fsize: int) -> void:
	var sw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x + 12.0
	_segments.append({"text": txt, "color": col, "width": sw})
	_total_width += sw


func _process(delta: float) -> void:
	if _total_width > 10.0:
		_offset = fposmod(_offset + SCROLL_SPEED * delta, _total_width)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.05, 0.095, 0.96), true)
	draw_line(Vector2(0.0, 0.0), Vector2(size.x, 0.0), UiThemeFactory.BORDER_SUBTLE, 1.0)
	draw_line(Vector2(0.0, size.y - 0.5), Vector2(size.x, size.y - 0.5), UiThemeFactory.BORDER_SUBTLE, 1.0)

	if _segments.is_empty() or _total_width <= 1.0:
		return

	var font: Font = ThemeDB.fallback_font
	var fsize: int = 12
	var baseline_y: float = size.y * 0.5 + 4.5

	var start_x: float = -_offset
	while start_x < size.x:
		var x: float = start_x
		for seg in _segments:
			var sw: float = float(seg["width"])
			if x + sw >= -20.0 and x <= size.x + 20.0:
				draw_string(font, Vector2(x, baseline_y), str(seg["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, seg["color"] as Color)
			x += sw
		start_x += _total_width
