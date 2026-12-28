extends ModalPanel
## History of the reign: the turns in a list, the chosen one on paper beside it
## (HistoryPage). A tall window has no room for the list and leafs with the
## arrows. The first turns happened before the player (Chronicle).

@onready var list: VBoxContainer = %List
@onready var list_scroll: ScrollContainer = $Card/Turns/Scroll
@onready var page_scroll: ScrollContainer = $Card/Page/Scroll
@onready var counter: Label = %Counter

## The entries shown: the finished turns and the one going on.
var _entries: Array[Dictionary] = []
var _at := 0


func _ready():
	super()
	%PrevButton.pressed.connect(leaf.bind(-1))
	%NextButton.pressed.connect(leaf.bind(1))
	opened.connect(_on_opened)
	GameState.orders_changed.connect(_reload)
	GameState.reports_changed.connect(_reload)
	GameState.turn_advanced.connect(_reload)


func arrange(tall: bool, room: Vector2):
	set_card_size(Vector2(minf(room.x, 560), minf(room.y, 780)) if tall else Vector2(860, minf(room.y, 576)))
	$Card/Turns.visible = not tall
	$Card/Nav.visible = tall
	ScreenLayout.put($Card/Turns, [0, 16], [0, 44], [0, 196], [1, -16])
	ScreenLayout.put($Card/Nav, [0, 16], [0, 44], [1, -16], [0, 84])
	ScreenLayout.put($Card/Page, [0, 16 if tall else 208], [0, 92 if tall else 44], [1, -16], [1, -16])


## The first look begins with the beginning of the war, later ones with the
## turn just finished.
func _on_opened():
	_collect()
	_fill_list()
	show_turn(0 if GameState.history.size() < Chronicle.FIRST_TURN else GameState.history.size() - 1)
	GameState.mark_history_read()


func _reload():
	if not visible:
		return
	_collect()
	_fill_list()
	show_turn(mini(_at, _entries.size() - 1))


func _collect():
	_entries = GameState.history.duplicate()
	_entries.append(GameState.this_turn())


func _fill_list():
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var group := ButtonGroup.new()
	for i in _entries.size():
		var row := Button.new()
		row.text = "Ход " + Roman.numeral(_entries[i]["turn"]) + ("  сейчас" if _entries[i].get("now", false) else "")
		row.theme_type_variation = "ListRow"
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.toggle_mode = true
		row.button_group = group
		row.focus_mode = Control.FOCUS_NONE
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.custom_minimum_size.y = 32
		row.pressed.connect(show_turn.bind(i))
		list.add_child(row)


func show_turn(index: int):
	_at = clampi(index, 0, _entries.size() - 1)
	for child in page_scroll.get_children(false):
		page_scroll.remove_child(child)
		child.queue_free()
	page_scroll.add_child(HistoryPage.new(_entries[_at]))
	page_scroll.scroll_vertical = 0
	counter.text = "Ход %s из %s" % [Roman.numeral(_entries[_at]["turn"]), Roman.numeral(_entries[-1]["turn"])]
	%PrevButton.disabled = _at == 0
	%NextButton.disabled = _at == _entries.size() - 1
	var row: Button = list.get_child(_at)
	row.button_pressed = true
	_reveal.call_deferred(row)


func _reveal(row: Control):
	if is_instance_valid(row) and row.is_inside_tree():
		list_scroll.ensure_control_visible(row)


func leaf(direction: int):
	var next := _at + direction
	if next >= 0 and next < _entries.size():
		Sfx.play("paper")
		show_turn(next)


func _unhandled_key_input(event: InputEvent):
	if visible and card.visible:
		for pair in [["ui_right", 1], ["ui_down", 1], ["ui_left", -1], ["ui_up", -1]]:
			if event.is_action_pressed(pair[0]):
				leaf(pair[1])
				get_viewport().set_input_as_handled()
				return
