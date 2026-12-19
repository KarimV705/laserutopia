class_name BootScreen
extends ColorRect
## The machine starts: a DOS self-test types itself out, then waits for a key.
## The first tap is also what lets a browser play sound.

signal finished

const LINE_TIME := 0.16
const WIDTH := 44

var _text: Label
var _lines: PackedStringArray
var _shown := 0
var _cursor := true
var _clock := 0.0


func _init(provinces := 0):
	var known := not GameState.caesar_name.is_empty()
	_lines = PackedStringArray([
		"ИМПЕРСКИЙ ТЕРМИНАЛ",
		"Рим, 112 г. н. э.",
		"",
		_row("Память", "640 К"),
		_row("Связь с Капитолием", "есть"),
		_row("Провинций на карте", str(provinces)),
		_row("Сановников на службе", str(GameState.OFFICIALS.size())),
		_row("Донесений не прочитано", str(GameState.reports.size())),
		_row("Честность донесений", "не проверена"),
		_row("Пользователь", "опознан" if known else "не опознан"),
		"",
		"Приветствуем, %s." % (GameState.caesar_name if known else "незнакомец"),
		"",
		"> Нажмите, чтобы войти" if known else "> Нажмите, чтобы представиться",
	])


static func _row(caption: String, value: String) -> String:
	return caption + " " + ".".repeat(WIDTH - caption.length() - value.length() - 2) + " " + value


func _ready():
	color = UiStyle.INK
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_text = Label.new()
	_text.add_theme_font_override("font", load(UiStyle.FONT_PATH))
	_text.add_theme_font_size_override("font_size", UiStyle.TEXT)
	_text.add_theme_color_override("font_color", UiStyle.MAUVE)
	_text.add_theme_constant_override("line_spacing", 6)
	_text.position = Vector2(UiStyle.SPACE_XL, UiStyle.SPACE_XL)
	add_child(_text)


func _process(delta: float):
	_clock += delta
	if _shown < _lines.size():
		if _clock >= LINE_TIME:
			_clock = 0.0
			_shown += 1
			_print()
	elif _clock >= 0.5:
		_clock = 0.0
		_cursor = not _cursor
		_print()


func _print():
	_text.text = "\n".join(_lines.slice(0, _shown)) + ("█" if _cursor else "")


func _input(event: InputEvent):
	var pressed: bool = (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	# A touch comes twice, as a touch and as a click: go on with the click.
	if event is InputEventScreenTouch:
		return
	if _shown < _lines.size():
		_shown = _lines.size()
		_print()
		return
	set_process_input(false)
	Sfx.play("beep")
	Sfx.start_hum()
	finished.emit()
