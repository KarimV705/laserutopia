class_name DecreeSlip
extends Control
## An issued decree in the «Исходящие» tray: a small copy of DecreeForm with
## the number, the words of the decree and the seal. A wide slip sets the words
## in two columns. The history shows its decrees the same way; those from before
## the player have no number.

const STRIP := 18.0
const PAD := 10.0
const LINE := 20.0
const TWO_COLUMNS_FROM := 320.0
const SEAL := 21.0

var _decree: Dictionary
var _words: Array = []
var _font: Font


func _init(decree: Dictionary):
	_decree = decree
	for key in DecreeBook.FIELD_KEYS:
		if not decree.has(key):
			continue
		var word := String(decree[key])
		match key:
			"place2":
				word = "→ " + word
			"exec":
				word = "Исп. " + word.left(1).to_lower() + word.substr(1)
			"vol":
				word = DecreeBook.volume(decree)
		_words.append([key, word])


func _ready():
	_font = load(UiStyle.FONT_PATH)
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_PASS
	resized.connect(_fit)
	_fit()


## Where the second column starts, from the first; 0 for one column. The columns
## are equal, or the first is as narrow as its words, to keep clear of the seal.
func _step() -> float:
	if size.x < TWO_COLUMNS_FROM:
		return 0.0
	var widths := [0.0, 0.0]
	for i in _words.size():
		widths[i % 2] = maxf(widths[i % 2], _font.get_string_size(_words[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.TEXT).x)
	var room: float = size.x - 4 - STRIP - PAD - (SEAL * 2 + 10) - widths[1]
	var narrow: float = widths[0] + PAD * 2
	if narrow > room:
		return 0.0
	return floorf(clampf((size.x - 4 - STRIP - PAD) / 2, narrow, room))


func _columns() -> int:
	return 2 if _step() > 0 else 1


func _fit():
	custom_minimum_size.y = PAD * 2 + LINE * (1 + ceili(_words.size() / float(_columns())))
	queue_redraw()


func _draw():
	# The right and bottom edges leave room for the shadow.
	var paper := Rect2(Vector2.ZERO, size - Vector2(4, 4))
	draw_rect(Rect2(Vector2(4, 4), paper.size), UiStyle.WINDOW_SHADOW_COLOR)
	draw_rect(paper, UiStyle.PAPER)
	var y := 12.0
	while y < paper.size.y - 6:
		DecreeForm.draw_hole(self, Vector2(STRIP / 2, y), 6)
		y += 16
	for i in range(0, int(paper.size.y), 6):
		draw_rect(Rect2(STRIP, i, 1, 3), UiStyle.LINE)
	draw_rect(paper.grow(-0.5), UiStyle.SHADOW, false, 1.0)

	var left := STRIP + PAD
	_text(Vector2(left, PAD - 2), "УКАЗ" + (" № " + Roman.numeral(_decree["number"]) if _decree.has("number") else "") + (" ░▒▓" if _decree.get("glitch", false) else ""), UiStyle.MUTED)
	draw_rect(Rect2(left, PAD + LINE - 4, paper.size.x - left - PAD, 1), UiStyle.LINE)
	var columns := _columns()
	var step := _step()
	for i in _words.size():
		var at := Vector2(left + step * (i % columns), PAD + LINE * (1 + floori(i / float(columns))))
		_text(at, _words[i][1], UiStyle.BLOCK_COLORS[_words[i][0]].darkened(0.1))
	DecreeForm.draw_seal(self, paper.size - Vector2(SEAL + 7, SEAL + 7), SEAL)


func _text(at: Vector2, text: String, color: Color):
	draw_string(_font, (at + Vector2(0, _font.get_ascent(UiStyle.TEXT))).floor(), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.TEXT, color)
