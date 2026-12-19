extends ModalPanel
## Reports as a cascade of windows. Drag the front one aside (or use the arrows)
## and it goes to the back: the reports loop. As in Windows 95, only a frame
## follows the pointer while a window is dragged.

const VISIBLE_CARDS := 3
const SWIPE_DISTANCE := 110.0
## Each window behind shows its title bar above the one in front.
const CASCADE := Vector2(-18, -25)
const FRONT := Vector2(58, 50)
const FRONT_TALL := Vector2(40, 50)

@onready var stack: Control = %Stack
@onready var counter: Label = %Counter

var _card_size := Vector2(440, 360)
var _front := FRONT
var _order: Array[int] = []
var _cards: Array[Panel] = []
var _dragging := false
var _drag_start := Vector2.ZERO
var _flying := false
var _frame: WinZoom


func _ready():
	super()
	%PrevButton.pressed.connect(swipe.bind(-1))
	%NextButton.pressed.connect(swipe.bind(1))
	%AcceptButton.pressed.connect(close)
	GameState.reports_changed.connect(_reset_order)
	_reset_order()


func arrange(tall: bool, room: Vector2):
	var width := minf(room.x, 520.0)
	set_card_size(Vector2(width, 540))
	_front = FRONT_TALL if tall else FRONT
	_card_size = Vector2(minf(440, width - _front.x - UiStyle.WINDOW_SHADOW.x), 360)
	stack.size = Vector2(width, 410)
	ScreenLayout.put($Card/Nav, [0.5, -150], [0, 426], [0.5, 150], [0, 466])
	ScreenLayout.put(%AcceptButton, [0.5, -110], [0, 482], [0.5, 110], [0, 530])
	_rebuild()


func _reset_order():
	_order.clear()
	for i in GameState.reports.size():
		_order.append(i)
	if visible:
		_rebuild()


func _rebuild():
	for c in _cards:
		c.queue_free()
	_cards.clear()

	var shown := mini(VISIBLE_CARDS, _order.size())
	# Build bottom-up so the top card is drawn last.
	for depth in range(shown - 1, -1, -1):
		var card_node := _make_card(_order[depth], depth == 0)
		_place(card_node, depth)
		stack.add_child(card_node)
		_cards.push_front(card_node)

	if not _cards.is_empty():
		_cards[0].gui_input.connect(_on_top_card_input)
		_cards[0].mouse_default_cursor_shape = Control.CURSOR_DRAG

	counter.text = "0 / 0"
	if _order.size() > 0:
		counter.text = "%d / %d" % [_order[0] + 1, _order.size()]


func _place(card_node: Control, depth: int):
	card_node.size = _card_size
	card_node.position = _front + CASCADE * depth


func _make_card(index: int, front: bool) -> Panel:
	var report: Dictionary = GameState.reports[index]
	var card_node := Panel.new()
	card_node.theme_type_variation = "Card"
	card_node.mouse_filter = Control.MOUSE_FILTER_STOP

	# A report is a little OS window with a blue terminal screen inside.
	var frame := WinFrame.new()
	frame.title = "Донесение %d из %d" % [index + 1, GameState.reports.size()]
	frame.icon = "►"
	if not front:
		frame.shadow_length = Vector2.ZERO
	card_node.add_child(frame)

	var screen := Panel.new()
	screen.theme_type_variation = "Terminal"
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.offset_left = 12
	screen.offset_top = 40
	screen.offset_right = -12
	screen.offset_bottom = -12
	card_node.add_child(screen)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 18
	box.offset_top = 14
	box.offset_right = -18
	box.offset_bottom = -14
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(box)

	_add_label(box, "> входящее от: " + report["from"], "TerminalAlert", false)
	var body := _add_label(box, report["text"], "TerminalText", false)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL

	if not String(report.get("effect", "")).is_empty():
		var rule := HSeparator.new()
		rule.theme_type_variation = "TerminalRule"
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(rule)
		_add_label(box, "Ваши прошлые действия привели к:", "TerminalSmall", false)
		_add_label(box, report["effect"], "TerminalTitle", false)

	return card_node


func _add_label(parent: Container, text: String, variation: String, centered: bool) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _on_top_card_input(event: InputEvent):
	if _flying or _cards.is_empty():
		return
	var top := _cards[0]

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = true
			_drag_start = event.global_position
		elif _dragging:
			_dragging = false
			var moved: bool = is_instance_valid(_frame) and absf(event.global_position.x - _drag_start.x) > SWIPE_DISTANCE
			if moved:
				_send_back(_frame.frame)
			_drop_frame()

	elif event is InputEventMouseMotion and _dragging:
		var at := WinZoom.rect_of(top)
		at.position += event.global_position - _drag_start
		if is_instance_valid(_frame):
			_frame.frame = at
		else:
			_frame = WinZoom.outline(self, at)


func _drop_frame():
	if is_instance_valid(_frame):
		_frame.queue_free()
	_frame = null


## The front window goes to the back of the cascade.
func swipe(_direction: float):
	if not _cards.is_empty():
		_send_back(WinZoom.rect_of(_cards[0]))


func _send_back(from: Rect2):
	if _flying or _cards.size() < 2:
		return
	_flying = true
	_dragging = false
	_cards[0].visible = false
	WinZoom.play(self, from, WinZoom.rect_of(_cards[-1]), func():
		_order.push_back(_order.pop_front())
		_flying = false
		_rebuild())
