class_name ModalPanel
extends Control
## Full-screen modal window: a dark veil and a card that slides up and fades in.
## While it is open the Blocker is shown, so the map ignores input.
## Closes with the card's CloseButton or Esc.

signal opened
signal closed

const SLIDE := 48.0
const DURATION := 0.28

@export var card_path: NodePath = ^"Card"

var card: Control
var _tween: Tween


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
	visible = true
	card.pivot_offset = card.size / 2
	card.scale = Vector2.ONE * fit_scale()
	_set_blocker(true)
	_animate(true)
	opened.emit()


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
	_set_blocker(false)
	_animate(false)
	closed.emit()


func _animate(showing: bool):
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# The card is anchored to the screen centre; slide it through its vertical offsets.
	var rest_top := card.get_meta("rest_top", card.offset_top) as float
	var rest_bottom := card.get_meta("rest_bottom", card.offset_bottom) as float
	card.set_meta("rest_top", rest_top)
	card.set_meta("rest_bottom", rest_bottom)

	if showing:
		modulate.a = 0.0
		card.offset_top = rest_top + SLIDE
		card.offset_bottom = rest_bottom + SLIDE
		_tween.tween_property(self, "modulate:a", 1.0, DURATION)
		_tween.tween_property(card, "offset_top", rest_top, DURATION)
		_tween.tween_property(card, "offset_bottom", rest_bottom, DURATION)
	else:
		_tween.set_ease(Tween.EASE_IN)
		_tween.tween_property(self, "modulate:a", 0.0, DURATION * 0.7)
		_tween.tween_property(card, "offset_top", rest_top + SLIDE, DURATION * 0.7)
		_tween.tween_property(card, "offset_bottom", rest_bottom + SLIDE, DURATION * 0.7)
		_tween.chain().tween_callback(func():
			visible = false
			card.offset_top = rest_top
			card.offset_bottom = rest_bottom)


func _set_blocker(value: bool):
	var scene := get_tree().current_scene
	var blocker := scene.get_node_or_null("CanvasLayer/Blocker") if scene else null
	if blocker:
		blocker.visible = value
