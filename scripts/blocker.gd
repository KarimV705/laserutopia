extends ColorRect

func _ready():
	mouse_filter = Control.MOUSE_FILTER_STOP
	color = Color(0, 0, 0, 0)
	update_size()

	get_viewport().size_changed.connect(update_size)


func update_size():
	size = get_viewport_rect().size
	position = Vector2.ZERO
