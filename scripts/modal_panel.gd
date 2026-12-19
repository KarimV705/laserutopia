class_name ModalPanel
extends Control
## Full-screen modal window: a veil and a card that opens the way Windows 95
## opened windows, with a frame jumping out of the pressed key (WinZoom).
## While it is open the Blocker is shown, so the map ignores input.
## Closes with the card's CloseButton or Esc.

signal opened
signal closed

@export var card_path: NodePath = ^"Card"

var card: Control
var _zoom: WinZoom
var _origin := Rect2()


func _ready():
	visible = false
	card = get_node(card_path)
	var close_button := card.get_node_or_null("%CloseButton")
	if close_button:
		close_button.pressed.connect(close)
	get_viewport().size_changed.connect(func():
		if visible:
			_fit())


func _unhandled_input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return visible


func open():
	if visible:
		return
	_stop_zoom()
	_origin = WinZoom.origin_for(self)
	visible = true
	_fit()
	card.visible = false
	_set_blocker(true)
	opened.emit()
	_zoom = WinZoom.play(self, _origin, WinZoom.rect_of(card), func(): card.visible = true)


## Places the contents of the card for a wide or a tall window; `room` is the
## largest card that fits. Panels override it and call set_card_size().
func arrange(_tall: bool, _room: Vector2):
	pass


func set_card_size(value: Vector2):
	var half := (value / 2).floor()
	ScreenLayout.put(card, [0.5, -half.x], [0.5, -half.y], [0.5, half.x], [0.5, half.y])


func _fit():
	var screen := get_viewport_rect().size
	var room := screen - Vector2(24, 24)
	arrange(ScreenLayout.is_tall(screen), room)
	# Only windows below the least size of the layout come to this.
	card.pivot_offset = card.size / 2
	card.scale = Vector2.ONE * minf(1.0, minf(room.x / card.size.x, room.y / card.size.y))


func close():
	if not visible:
		return
	_stop_zoom()
	visible = false
	_set_blocker(false)
	# This panel is hidden now, so the frame is drawn by its parent.
	_zoom = WinZoom.play(get_parent(), WinZoom.rect_of(card), _origin)
	closed.emit()


func _stop_zoom():
	if is_instance_valid(_zoom):
		_zoom.queue_free()
	_zoom = null


func _set_blocker(value: bool):
	var scene := get_tree().current_scene
	var blocker := scene.get_node_or_null("CanvasLayer/Blocker") if scene else null
	if blocker:
		blocker.visible = value
