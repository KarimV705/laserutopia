extends CanvasLayer
## Temporary window «Отладка» with keys for trying things out. Any script adds
## its own key with one line, usually in _ready():
##
##     DebugMenu.add("Указ", "Сбой окна", toggle_glitch)
##
## Keys with the same first word stand under one heading; the heading added last
## is on top. Opens with the «~» key
## (Ё) or the small key at the left edge of the screen. The game under it goes
## on: this is not a modal window. ENABLED = false takes it out of the game.

const ENABLED := true
const WIDTH := 200.0

## False while the terminal boots or asks for a name: those screens take every
## key themselves. Set by WorldMap.
var available := false:
	set(value):
		available = value
		_show()

var _open := false
var _tall := false
var _key: Button
var _card: Panel
var _list: VBoxContainer
## Heading -> the box with its keys.
var _sections := {}


func _init():
	# Above the windows of the game and the boot screens.
	layer = 60
	_build()


func _ready():
	_show()
	get_viewport().size_changed.connect(_arrange)
	_arrange()


## Adds a key. The same heading and text again replace the old key, so a
## reloaded scene does not double them; a key goes with the object it calls.
func add(section: String, text: String, action: Callable):
	if not ENABLED:
		return
	if not _sections.has(section):
		_sections[section] = _add_section(section)
	var box: HFlowContainer = _sections[section]
	for old in box.get_children():
		if old is Button and old.text == text:
			box.remove_child(old)
			old.queue_free()
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.theme_type_variation = &"DosButton"
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.pressed.connect(func():
		if not action.is_valid():
			button.queue_free()
			return
		# On a narrow screen the window would cover what the key has done.
		if _tall:
			toggle()
		action.call())
	box.add_child(button)


func toggle():
	_open = not _open
	_show()


func _input(event):
	if not ENABLED or not available:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_QUOTELEFT:
		toggle()
		get_viewport().set_input_as_handled()


func _show():
	visible = ENABLED and available
	_card.visible = _open
	_key.visible = not _open


func _build():
	var theme: Theme = load("res://ui/roman_theme.tres")
	_key = Button.new()
	_key.text = "~"
	_key.tooltip_text = "Отладка (клавиша ~)"
	_key.focus_mode = Control.FOCUS_NONE
	_key.theme = theme
	_key.theme_type_variation = &"IconButton"
	_key.pressed.connect(toggle)
	add_child(_key)

	_card = Panel.new()
	_card.theme = theme
	_card.theme_type_variation = &"Card"
	add_child(_card)
	var frame := WinFrame.new()
	frame.title = "Отладка"
	frame.icon = "~"
	var close := Button.new()
	close.name = "CloseButton"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(toggle)
	_card.add_child(close)
	_card.add_child(frame)
	_card.move_child(frame, 0)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card.add_child(scroll)
	ScreenLayout.put(scroll, [0, 10], [0, 38], [1, -10], [1, -10])
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", UiStyle.SPACE_M)
	scroll.add_child(_list)


## Short keys share a line, long ones take a whole one.
func _add_section(title: String) -> HFlowContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", UiStyle.SPACE_XS)
	var label := Label.new()
	label.text = title
	label.theme_type_variation = &"SmallText"
	box.add_child(label)
	var keys := HFlowContainer.new()
	keys.add_theme_constant_override("h_separation", UiStyle.SPACE_XS)
	keys.add_theme_constant_override("v_separation", UiStyle.SPACE_XS)
	box.add_child(keys)
	_list.add_child(box)
	_list.move_child(box, 0)
	return keys


## Along the left edge, above the console. Tall: below the line with the date.
## The key sticks to the edge, where windows and panels leave a margin.
func _arrange():
	_tall = ScreenLayout.is_tall(get_viewport().get_visible_rect().size)
	var top := 56.0 if _tall else 16.0
	var console := ScreenLayout.CONSOLE_TALL if _tall else ScreenLayout.CONSOLE_WIDE
	ScreenLayout.put(_key, [0, 0], [1, -console - 60], [0, 22], [1, -console - 12])
	ScreenLayout.put(_card, [0, 4], [0, top], [0, 4 + WIDTH], [1, -console - 8])
