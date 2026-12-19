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
	card.pivot_offset = card.size / 2
	card.scale = Vector2.ONE * fit_scale()
	card.visible = false
	_set_blocker(true)
	opened.emit()
	_zoom = WinZoom.play(self, _origin, WinZoom.rect_of(card), func(): card.visible = true)


## Scale that fits the card on small screens (phones); 1 when it fits.
func fit_scale() -> float:
	var room := get_viewport_rect().size - Vector2(24, 24)
	var size := card.size
	if size.x <= 0.0 or size.y <= 0.0:
		return 1.0
	return minf(1.0, minf(room.x / size.x, room.y / size.y))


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
