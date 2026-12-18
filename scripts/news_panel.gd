extends ModalPanel
## Reports as a stack of news cards. Swipe the top card left or right (or use
## the arrows) and it goes to the bottom of the stack: the reports loop.

const CARD_SIZE := Vector2(440, 360)
const VISIBLE_CARDS := 3
const SWIPE_DISTANCE := 110.0
const FLY_TIME := 0.25

@onready var stack: Control = %Stack
@onready var counter: Label = %Counter

var _order: Array[int] = []
var _cards: Array[Panel] = []
var _dragging := false
var _drag_start := Vector2.ZERO
var _flying := false


func _ready():
	super()
	%PrevButton.pressed.connect(swipe.bind(-1))
	%NextButton.pressed.connect(swipe.bind(1))
	%AcceptButton.pressed.connect(close)
	GameState.reports_changed.connect(_reset_order)
	opened.connect(_rebuild)
	_reset_order()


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
		var card_node := _make_card(_order[depth])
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
	card_node.size = CARD_SIZE
	card_node.pivot_offset = CARD_SIZE / 2
	card_node.position = (stack.size - CARD_SIZE) / 2 + Vector2(depth * 6, depth * 8)
	card_node.rotation_degrees = [0.0, 2.5, -2.0][depth]
	card_node.modulate = Color(1, 1, 1, 1.0 - depth * 0.08)


func _make_card(index: int) -> Panel:
	var report: Dictionary = GameState.reports[index]
	var card_node := Panel.new()
	card_node.theme_type_variation = "Card"
	card_node.mouse_filter = Control.MOUSE_FILTER_STOP

	# A report is a little OS window with a blue terminal screen inside.
	var frame := WinFrame.new()
	frame.title = "Донесение %d из %d" % [index + 1, GameState.reports.size()]
	frame.icon = "✉"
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
			var dx: float = event.global_position.x - _drag_start.x
			if absf(dx) > SWIPE_DISTANCE:
				swipe(signf(dx))
			else:
				var tween := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tween.tween_property(top, "position", (stack.size - CARD_SIZE) / 2, 0.2)
				tween.tween_property(top, "rotation_degrees", 0.0, 0.2)

	elif event is InputEventMouseMotion and _dragging:
		var dx: float = event.global_position.x - _drag_start.x
		top.position = (stack.size - CARD_SIZE) / 2 + Vector2(dx, absf(dx) * 0.08)
		top.rotation_degrees = dx * 0.05


## direction: -1 to the left, 1 to the right. The top card flies off and goes to the back.
func swipe(direction: float):
	if _flying or _cards.is_empty():
		return
	_flying = true
	_dragging = false
	var top := _cards[0]
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(top, "position:x", top.position.x + direction * 700.0, FLY_TIME)
	tween.tween_property(top, "rotation_degrees", direction * 25.0, FLY_TIME)
	tween.tween_property(top, "modulate:a", 0.0, FLY_TIME)
	tween.chain().tween_callback(func():
		_order.push_back(_order.pop_front())
		_flying = false
		_rebuild())
