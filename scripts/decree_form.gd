class_name DecreeForm
extends Control
## The decree as a typed form: holes down the left edge, ruled lines, the
## number and the date, then «Повелеваю:» and one blank per field of the decree
## (DecreeBook). Chosen words are typed into the blanks letter by letter. Press
## a blank to choose its word again. Caesar's name stands at the foot; when the
## decree is sealed, a round stamp falls on it.

signal blank_pressed(key: String)

const STRIP := 24.0
const PAD := 18.0
const LINE := 28.0
const HOLE := 8.0
const CAPTION := 136.0
const BLANK := 260.0
## What a glitch puts in place of letters, and how often.
const JUNK := "░▒▓█#%&?"
const JUNK_SHARE := 0.12
const TYPE_DELAY := 0.035
const RULE := Color("e4e0ef")
const HOLE_COLOR := Color("8f86ad")

var decree: Dictionary = {}
## The blank waiting for a word; "" when the form is full.
var current := ""
var number := 1
## 0..1 while the stamp falls; -1 without a stamp.
var stamp := -1.0:
	set(value):
		stamp = value
		queue_redraw()

var _font: Font
## Letters typed so far, by field.
var _typed := {}
var _caret_on := true
var _blanks := {}


func _ready():
	_font = load(UiStyle.FONT_PATH)
	mouse_filter = MOUSE_FILTER_STOP
	var blink := Timer.new()
	blink.wait_time = 0.5
	blink.autostart = true
	blink.timeout.connect(func(): _caret_on = not _caret_on; queue_redraw())
	add_child(blink)
	var typer := Timer.new()
	typer.wait_time = TYPE_DELAY
	typer.autostart = true
	typer.timeout.connect(_type_letter)
	add_child(typer)


func show_decree(value: Dictionary, waiting: String, decree_number: int):
	decree = value
	current = waiting
	number = decree_number
	for key in _typed.keys():
		if String(decree.get(key, "")).is_empty() or not String(decree[key]).begins_with(_typed[key]):
			_typed.erase(key)
	queue_redraw()


## Clears the sheet for the next decree.
func reset():
	_typed.clear()
	stamp = -1.0


func _type_letter():
	for key in DecreeBook.FIELD_KEYS:
		var word := String(decree.get(key, ""))
		var done := String(_typed.get(key, ""))
		if word.is_empty() or done == word:
			continue
		_typed[key] = word.left(done.length() + 1)
		Sfx.play("type")
		queue_redraw()
		return


func _gui_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		for key in _blanks:
			if _blanks[key].has_point(event.position):
				blank_pressed.emit(key)
				accept_event()
				return


func _draw():
	var paper := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(UiStyle.WINDOW_SHADOW, size), UiStyle.WINDOW_SHADOW_COLOR)
	draw_rect(paper, UiStyle.PAPER)
	var y := 14 + LINE - 1
	while y < size.y - 8:
		draw_rect(Rect2(STRIP, y, size.x - STRIP - 8, 1), RULE)
		y += LINE
	y = 16.0
	while y < size.y - HOLE:
		draw_hole(self, Vector2(STRIP / 2, y).floor(), HOLE)
		y += 22
	for i in range(0, int(size.y), 6):
		draw_rect(Rect2(STRIP, i, 1, 3), UiStyle.LINE)
	draw_rect(paper.grow(-0.5), UiStyle.SHADOW, false, 1.0)

	var left := STRIP + PAD
	var right := size.x - PAD
	_text(Vector2(left, 14), _spoil("УКАЗ № " + Roman.numeral(number)), UiStyle.MUTED)
	var date := _spoil(GameState.get_date_string())
	_text(Vector2(right - _width(date), 14), date, UiStyle.MUTED)
	_text(Vector2(left, 14 + LINE), _spoil("Повелеваю:"), UiStyle.INK)

	_blanks.clear()
	var row := 2
	var blank_width := minf(BLANK, right - left - CAPTION)
	for field in DecreeBook.fields(decree):
		var key: String = field[0]
		var top := 14 + LINE * row
		_text(Vector2(left, top), _spoil(String(field[1]).get_slice(",", 0) + ":"), UiStyle.BLOCK_COLORS[key].darkened(0.1))
		var blank := Rect2(left + CAPTION, top - 6, blank_width, LINE - 2)
		_blanks[key] = blank
		if key == current:
			draw_rect(blank, UiStyle.PAPER.lerp(UiStyle.AZURE, 0.14))
		draw_rect(Rect2(blank.position.x, blank.end.y - 2, blank.size.x, 2), UiStyle.INK)
		var shown := String(_typed.get(key, ""))
		_text(Vector2(blank.position.x + 4, top), shown, UiStyle.INK)
		var typing := shown != String(decree.get(key, ""))
		if (key == current or typing) and _caret_on:
			draw_rect(Rect2(blank.position.x + 4 + _width(shown), top + 1, 8, UiStyle.TEXT - 2), UiStyle.INK)
		row += 1

	# Signature line with Caesar's name.
	var foot := 14 + LINE * (row + 1)
	draw_rect(Rect2(left, foot - 4, 240, 1), UiStyle.INK)
	var signer := "Цезарь" if GameState.caesar_name.is_empty() else GameState.caesar_name + ", Цезарь"
	_text(Vector2(left, foot), signer, UiStyle.MUTED)

	if stamp >= 0.0:
		draw_seal(self, Vector2(left + 250, foot - 6), 44.0, stamp)


## While the terminal glitches, some printed letters turn into junk, others
## every time the form is drawn. Chosen words stay readable.
func _spoil(text: String) -> String:
	if not decree.get("glitch", false):
		return text
	var out := ""
	for letter in text:
		out += JUNK[randi() % JUNK.length()] if letter != " " and randf() < JUNK_SHARE else letter
	return out


func _text(at: Vector2, text: String, color: Color):
	draw_string(_font, (at + Vector2(0, _font.get_ascent(UiStyle.TEXT))).floor(), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.TEXT, color)


func _width(text: String) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.TEXT).x


## A tractor hole in big pixels.
static func draw_hole(on: CanvasItem, centre: Vector2, width: float):
	var half := width / 2
	on.draw_rect(Rect2(centre - Vector2(half - 2, half), Vector2(width - 4, width)), HOLE_COLOR)
	on.draw_rect(Rect2(centre - Vector2(half, half - 2), Vector2(width, width - 4)), HOLE_COLOR)


## The round seal of Caesar. While it falls (t < 1) it is bigger and paler. A
## small one has room for one word only.
static func draw_seal(on: CanvasItem, centre: Vector2, seal_radius: float, t := 1.0):
	var font: Font = load(UiStyle.FONT_PATH)
	var grow := 1.0 + (1.0 - t) * 1.2
	var ink := UiStyle.ROSE_DEEP
	ink.a = 0.35 + 0.65 * t
	var radius := seal_radius * grow
	var big := seal_radius >= 40.0
	on.draw_set_transform(centre, -0.25, Vector2.ONE)
	on.draw_arc(Vector2.ZERO, radius, 0, TAU, 48, ink, 3.0 if big else 2.0)
	if big:
		on.draw_arc(Vector2.ZERO, radius - 6 * grow, 0, TAU, 48, ink, 1.5)
	var lines := ["SPQR", "ЦЕЗАРЬ"] if big else ["SPQR"]
	var size_px := UiStyle.TEXT if grow < 1.3 else UiStyle.TEXT_BIG
	for i in lines.size():
		var w := font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
		var y := (i - (lines.size() - 1) / 2.0) * size_px * 1.1 + font.get_ascent(size_px) / 2
		on.draw_string(font, Vector2(-w / 2, y).floor(), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, ink)
	on.draw_set_transform(Vector2.ZERO)
