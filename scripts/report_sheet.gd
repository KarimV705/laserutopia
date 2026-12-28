class_name ReportSheet
extends Control
## A report on fan-fold paper: tractor holes down both sides, pale bars behind
## the lines, the official's photo, a signature and a rubber stamp. Everything
## stands on whole pixels, as if a dot-matrix printer had put it there.
##
## A report may have questions for Caesar to ask. The answer is printed on the
## same sheet in place of the text; «К донесению» goes back.

const STRIP := 24.0
const PAD := 14.0
const LINE := 22.0
const HOLE := 8.0
const BAR := Color("e4ebf7")
const HOLE_COLOR := Color("8f86ad")
const PHOTO := Vector2(57, 66)
## Room for the signature and the stamp.
const FOOT := 66.0
## Speed of the printed answer, characters per second, and its sound.
const PRINT_SPEED := 90.0
const TICK_EVERY := 4

## Shows the blank other side of the paper while the sheet is folded over.
var blank := false:
	set(value):
		blank = value
		for child in get_children():
			child.visible = not value
		queue_redraw()
var front := true

var _report: Dictionary
var _index := 0
var _page: VBoxContainer
var _printing: Tween
var _caption := ""
var _photo: Texture2D


func _init(report: Dictionary, index: int, total: int):
	_report = report
	_index = index
	_caption = "Донесение %d из %d" % [index + 1, total]
	for official in GameState.OFFICIALS:
		if String(report["from"]).begins_with(official["name"]):
			_photo = load(official["portrait"])


func _ready():
	clip_contents = false
	var left := STRIP + PAD
	_text(_caption, "SmallText", [0, left], 12)
	_text(GameState.get_date_string(), "SmallText", [0, left], 12 + LINE)
	var head := _text("От кого: " + report_name(), "BodyText", [0, left], 12 + LINE * 2)
	head.offset_right = -left - (PHOTO.x + PAD if _photo else 0.0)
	var post := String(_report["from"]).get_slice(", ", 1) if ", " in _report["from"] else ""
	if not post.is_empty():
		_text("Должность: " + post, "SmallText", [0, left], 12 + LINE * 3)
	_page = VBoxContainer.new()
	_page.mouse_filter = MOUSE_FILTER_IGNORE
	_page.add_theme_constant_override("separation", UiStyle.SPACE_S)
	add_child(_page)
	# Below the photo, if there is one.
	var top := 12 + LINE * (5 if post.is_empty() and _photo == null else 6)
	ScreenLayout.put(_page, [0, left], [0, top], [1, -left], [1, -FOOT])
	_show_report()


func _show_report():
	_clear_page()
	var text := GameState.with_name(_report["text"])
	if not String(_report.get("effect", "")).is_empty():
		text += "\n\nИтог ваших указов: " + _report["effect"]
	_line(text, "BodyText")
	for question in _report.get("questions", []):
		var asked: bool = question in _report.get("talk", [])
		var key := _key(("√ " if asked else "? ") + question["q"], _ask.bind(question))
		if asked:
			key.add_theme_color_override("font_color", UiStyle.MUTED)


func _ask(question: Dictionary):
	var again: bool = question in _report.get("talk", [])
	GameState.log_question(_index, question)
	_clear_page()
	_line("Цезарь: " + question["q"], "SmallText")
	var answer := _line(question["a"], "BodyText")
	_key("◄ К донесению", _show_report)
	if again:
		return
	answer.visible_characters = 0
	_printing = create_tween()
	var length := answer.text.length()
	_printing.tween_method(func(count: int):
		if count / TICK_EVERY > answer.visible_characters / TICK_EVERY:
			Sfx.play("type")
		answer.visible_characters = count, 0, length, length / PRINT_SPEED)


func _clear_page():
	if _printing:
		_printing.kill()
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()


func _line(text: String, variation: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = MOUSE_FILTER_IGNORE
	_page.add_child(label)
	return label


func _key(text: String, action: Callable) -> Button:
	var key := Button.new()
	key.text = text
	key.theme_type_variation = "InkButton"
	key.alignment = HORIZONTAL_ALIGNMENT_LEFT
	key.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	key.focus_mode = FOCUS_NONE
	key.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	# Only the sheet on top answers.
	key.disabled = not front
	key.pressed.connect(action)
	_page.add_child(key)
	return key


func report_name() -> String:
	return String(_report["from"]).get_slice(", ", 0)


func _text(text: String, variation: String, left: Array, top: float) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(label)
	ScreenLayout.put(label, left, [0, top], [1, -left[1]], [0, top + UiStyle.TEXT])
	return label


func _draw():
	var paper := Rect2(Vector2.ZERO, size)
	if front and not blank:
		draw_rect(Rect2(UiStyle.WINDOW_SHADOW, size), UiStyle.WINDOW_SHADOW_COLOR)
	draw_rect(paper, UiStyle.PAPER)
	# Bars two lines high, between the strips.
	var y := 12 + LINE * 2 - 3
	while y < size.y - LINE * 2:
		draw_rect(Rect2(STRIP, y, size.x - STRIP * 2, LINE * 2), BAR)
		y += LINE * 4
	for x in [STRIP / 2, size.x - STRIP / 2]:
		y = 14
		while y < size.y - HOLE:
			_dot(Vector2(x, y).floor(), HOLE)
			y += LINE
	# Perforation: the strips and the neighbouring sheets tear off along it.
	for x in [STRIP, size.x - STRIP]:
		_dashes(Vector2(x, 0), Vector2(0, 1), size.y)
	_dashes(Vector2(0, 2), Vector2(1, 0), size.x)
	_dashes(Vector2(0, size.y - 3), Vector2(1, 0), size.x)
	draw_rect(paper.grow(-0.5), UiStyle.SHADOW, false, 1.0)
	if blank:
		return
	if _photo:
		var at := Vector2(size.x - STRIP - PAD - PHOTO.x, 12 + LINE * 2)
		draw_rect(Rect2(at, PHOTO).grow(2), UiStyle.INK)
		draw_texture_rect(_photo, Rect2(at, PHOTO), false)
	_sign(Vector2(STRIP + PAD, size.y - 62))
	if _report.has("stamp"):
		_stamp(String(_report["stamp"]).to_upper())


## A square with its corners off: a round hole in big pixels.
func _dot(centre: Vector2, width: float):
	var half := width / 2
	draw_rect(Rect2(centre - Vector2(half - 2, half), Vector2(width - 4, width)), HOLE_COLOR)
	draw_rect(Rect2(centre - Vector2(half, half - 2), Vector2(width, width - 4)), HOLE_COLOR)


func _dashes(from: Vector2, along: Vector2, length: float):
	var way := 0.0
	while way < length:
		draw_rect(Rect2(from + along * way, along * 3 + Vector2(along.y, along.x)), UiStyle.LINE)
		way += 6


## A signature: a pen line through random points, the same for the same person.
func _sign(at: Vector2):
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(report_name())
	var curve := Curve2D.new()
	var x := 0.0
	for i in 9:
		var rise := rng.randf_range(4, 34) if i % 2 else rng.randf_range(18, 40)
		var pull := Vector2(rng.randf_range(4, 12), rng.randf_range(-8, 8))
		curve.add_point(Vector2(x, rise), -pull, pull)
		x += rng.randf_range(4, 18)
	curve.add_point(Vector2(x + 26, 24), Vector2(-14, 6))
	for p in curve.tessellate_even_length(5, 2.0):
		draw_rect(Rect2((at + p).snapped(Vector2(2, 2)), Vector2(2, 2)), UiStyle.INK_HOVER)
	draw_rect(Rect2(at + Vector2(0, 44), Vector2(150, 1)), UiStyle.MUTED)


## Rubber stamp: a double frame with the ink worn off in places.
func _stamp(text: String):
	var font: Font = load(UiStyle.FONT_PATH)
	var box := Vector2(text.length() * 8 + 28, 40)
	var at := Vector2(size.x - STRIP - PAD - box.x, size.y - 62)
	var ink := UiStyle.ROSE_DEEP
	draw_rect(Rect2(at + Vector2(1, 1), box - Vector2(2, 2)), ink, false, 2.0)
	draw_rect(Rect2(at + Vector2(4.5, 4.5), box - Vector2(9, 9)), ink, false, 1.0)
	draw_string(font, at + Vector2(14, 12 + font.get_ascent(UiStyle.TEXT)), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.TEXT, ink)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_report["text"])
	for i in int(box.x * 0.45):
		var speck := at + Vector2(rng.randi_range(0, int(box.x) - 2), rng.randi_range(0, 38))
		draw_rect(Rect2(speck, Vector2(rng.randi_range(1, 2), 1)), UiStyle.PAPER)
