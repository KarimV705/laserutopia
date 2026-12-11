extends Camera2D

@export var zoom_step: float = 0.1
@export var drag_threshold: float = 5.0
@onready var blocker = $"../../CanvasLayer/Blocker"

var dragging := false
var drag_start_position := Vector2.ZERO

func _input(event):
	if blocker.visible:
		return

	if event is InputEventMouseButton:
		# `dragging` is reset only on press, so on release regions can still
		# see that this click was a drag and skip selection.
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			drag_start_position = event.position
			dragging = false

		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom += Vector2(zoom_step, zoom_step)

		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom -= Vector2(zoom_step, zoom_step)

		zoom.x = clamp(zoom.x, 0.5, 2.0)
		zoom.y = clamp(zoom.y, 0.5, 2.0)

	if event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			var distance = event.position.distance_to(drag_start_position)

			if distance > drag_threshold:
				dragging = true

			if dragging:
				position -= event.relative / zoom.x
