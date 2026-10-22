extends Area2D

@export var region_name: String = "Unnamed Region"
@export var population: int = 1000000
@export var military_strength: int = 50
@export var loyalty: int = 50

signal selected(region)

@onready var polygon = $Polygon2D
@onready var label = $Label

var is_hovered := false
var is_selected := false

func _ready():
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

	label.text = region_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	await get_tree().process_frame

	label.pivot_offset = label.size / 2
	label.position = polygon_center()

	update_visual()

func polygon_center() -> Vector2:
	var points = polygon.polygon

	var center := Vector2.ZERO

	for point in points:
		center += point

	return center / points.size()

func _input_event(_viewport, event, _shape_idx):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if get_viewport().get_camera_2d().dragging:
				return

			selected.emit(self)

func _on_mouse_entered():
	is_hovered = true
	update_visual()

func _on_mouse_exited():
	is_hovered = false
	update_visual()

func update_visual():
	if is_selected:
		polygon.color = Color(0.9, 0.75, 0.25)
	elif is_hovered:
		polygon.color = Color(0.7, 0.65, 0.35)
	else:
		polygon.color = Color(0.35, 0.4, 0.45)
