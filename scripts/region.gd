extends Area2D

@export var region_name: String = "Unnamed Region"
@export var population: int = 1000000
@export var military_strength: int = 50
@export var loyalty: int = 50
## Marble tone of the slab; leave transparent to pick one automatically.
@export var stone_color := Color(0, 0, 0, 0)

signal selected(region)

const HOVER_LIGHTEN := 0.25
const HOVER_ALPHA_BOOST := 0.15
const SELECTED_COLOR := Color(0.9, 0.75, 0.25, 0.75)

@onready var polygon = $Polygon2D
@onready var label = $Label

var is_hovered := false
var is_selected := false

# Color set for this region in the scene; hover and selection are derived from it.
var base_color: Color
var slab: RegionSlab

func _ready():
	base_color = polygon.color
	_build_slab()

	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

	label.text = region_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	await get_tree().process_frame

	label.pivot_offset = label.size / 2
	label.position = polygon.position + polygon_center() - label.size / 2

	update_visual()

# The Polygon2D stays as the source of the shape; the marble slab replaces its flat fill.
func _build_slab():
	slab = RegionSlab.new()
	slab.position = polygon.position
	add_child(slab)
	move_child(slab, polygon.get_index() + 1)
	slab.build(polygon.polygon, stone_color, hash(String(name)))
	polygon.visible = false

func polygon_center() -> Vector2:
	var points = polygon.polygon

	var center := Vector2.ZERO

	for point in points:
		center += point

	return center / points.size()

func _input_event(_viewport, event, _shape_idx):
	if event is InputEventMouseButton:
		# Select on release: by then the camera knows whether this click was a drag.
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			var camera = get_viewport().get_camera_2d()
			if camera and camera.get("dragging"):
				return

			selected.emit(self)

func _on_mouse_entered():
	is_hovered = true
	update_visual()

func _on_mouse_exited():
	is_hovered = false
	update_visual()

func update_visual():
	if slab:
		slab.set_state(is_hovered, is_selected)

	if is_selected:
		polygon.color = SELECTED_COLOR
	elif is_hovered:
		var hover_color = base_color.lightened(HOVER_LIGHTEN)
		hover_color.a = minf(base_color.a + HOVER_ALPHA_BOOST, 1.0)
		polygon.color = hover_color
	else:
		polygon.color = base_color
