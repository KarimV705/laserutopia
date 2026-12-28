class_name HistoryPage
extends MarginContainer
## One turn of the history, printed on a roll of fan-fold paper: the reports
## Caesar read, the audiences, the decrees he issued (DecreeSlip) and what came
## of them. See GameState.history for the entry.

const STRIP := 20
const HOLE_STEP := 22

var _box: VBoxContainer


func _init(entry: Dictionary):
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_PASS
	for side in ["left", "right"]:
		add_theme_constant_override("margin_" + side, STRIP + UiStyle.SPACE_M)
	add_theme_constant_override("margin_top", UiStyle.SPACE_S)
	add_theme_constant_override("margin_bottom", UiStyle.SPACE_L)
	_box = VBoxContainer.new()
	_box.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", UiStyle.SPACE_M)
	add_child(_box)
	resized.connect(queue_redraw)
	_print(entry)


func _print(entry: Dictionary):
	_line(_box, "Ход " + Roman.numeral(entry["turn"]), "PanelTitle")
	_line(_box, GameState.date_of_turn(entry["turn"]), "SmallText")

	var reports: Array = entry.get("reports", [])
	var orders: Array = entry.get("orders", [])
	var audits: Array = entry.get("audits", [])
	if reports.is_empty() and orders.is_empty() and audits.is_empty():
		_section("Архив")
		_line(_box, "Записи этого хода в архив не поступили.", "BodyText")
		return

	if not reports.is_empty():
		_section("Донесения")
		for report in reports:
			_report(report)
	if not audits.is_empty():
		_section("Аудит")
		for audit in audits:
			var box := VBoxContainer.new()
			box.mouse_filter = MOUSE_FILTER_IGNORE
			box.add_theme_constant_override("separation", UiStyle.SPACE_XS)
			_box.add_child(box)
			_line(box, audit["name"], "BodyText").add_theme_color_override("font_color", UiStyle.BLOCK_COLORS["action"])
			for line in audit["talk"]:
				_line(box, "Цезарь: " + line["q"], "SmallText")
				_line(box, line["a"], "BodyText")
	_section("Указы")
	if orders.is_empty():
		_line(_box, "Пока ни одного." if entry.get("now", false) else "Цезарь не издал ни одного указа.", "BodyText")
	for order in orders:
		_box.add_child(DecreeSlip.new(order))
	if entry.has("trends"):
		_section("Итоги хода")
		_trends(entry["trends"])
		if entry.has("note"):
			_line(_box, entry["note"], "SmallText")
	elif entry.get("now", false):
		_section("Итоги хода")
		_line(_box, "Ход ещё не завершён.", "SmallText")


func _section(title: String):
	var gap := Control.new()
	gap.custom_minimum_size.y = UiStyle.SPACE_XS
	gap.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_child(gap)
	var rule := HSeparator.new()
	rule.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_child(rule)
	_line(_box, title, "HeaderLabel")


func _report(report: Dictionary):
	var box := VBoxContainer.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", UiStyle.SPACE_XS)
	_box.add_child(box)
	if report.has("asked"):
		_line(box, "Цезарь: " + report["asked"], "BodyText")
	var from := _line(box, report["from"], "BodyText")
	from.add_theme_color_override("font_color", UiStyle.BLOCK_COLORS["action"])
	_line(box, GameState.with_name(report["text"]), "BodyText")
	if report.has("change"):
		box.add_child(ChangeRow.new(report["change"]))
	if report.has("article"):
		var article := _line(box, report["article"], "SmallText")
		article.visible = false
		var key := Button.new()
		key.text = "Читать статью"
		key.size_flags_horizontal = SIZE_SHRINK_BEGIN
		key.mouse_filter = MOUSE_FILTER_PASS
		key.pressed.connect(func():
			article.visible = not article.visible
			key.text = "Свернуть статью" if article.visible else "Читать статью")
		box.add_child(key)
		box.move_child(article, -1)


## Arrows for the turns before the player, whose numbers nobody kept; for his
## own turns the change itself.
func _trends(trends: Dictionary):
	var grid := HFlowContainer.new()
	grid.mouse_filter = MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", UiStyle.SPACE_XL)
	grid.add_theme_constant_override("v_separation", UiStyle.SPACE_S)
	_box.add_child(grid)
	for info in GameState.RESOURCES:
		var value := int(trends.get(info["id"], 0))
		var item := HBoxContainer.new()
		item.mouse_filter = MOUSE_FILTER_IGNORE
		item.add_theme_constant_override("separation", 6)
		var icon := TextureRect.new()
		icon.texture = PixelIcons.texture(info["id"], UiStyle.INK)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		item.add_child(icon)
		for pair in [[info["name"], "BodyText"], [_trend(value), "DeltaUp" if value > 0 else ("DeltaDown" if value < 0 else "DeltaFlat")]]:
			var label := Label.new()
			label.text = pair[0]
			label.theme_type_variation = pair[1]
			label.mouse_filter = MOUSE_FILTER_IGNORE
			item.add_child(label)
		grid.add_child(item)


func _trend(value: int) -> String:
	if value == 0:
		return "—"
	var arrow := "▲" if value > 0 else "▼"
	return arrow.repeat(absi(value)) if absi(value) <= 2 else "%s %d" % [arrow, absi(value)]


func _line(box: Container, text: String, variation: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(label)
	return label


func _draw():
	for x in [STRIP / 2.0, size.x - STRIP / 2.0]:
		var y := 14.0
		while y < size.y - 6:
			DecreeForm.draw_hole(self, Vector2(x, y).floor(), 8)
			y += HOLE_STEP
	for x in [STRIP, size.x - STRIP]:
		for y in range(0, int(size.y), 6):
			draw_rect(Rect2(x, y, 1, 3), UiStyle.LINE)
