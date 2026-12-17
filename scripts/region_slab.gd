class_name RegionSlab
extends Node2D
## Draws a region as one whole slab of white marble: a soft shadow, a marble
## fill inset from the border (so neighbouring slabs are separated by a thin
## joint), a stone edge and a faint inner highlight. Hover shades the stone
## slightly, selection gives it a gold edge and lifts it.

const MARBLE := preload("res://ui/marble.png")

## Marble tones; each region gets one by seed so neighbours differ slightly.
## Values above 1.0 lift the warm marble texture toward white.
const TONES := [
	Color(1.16, 1.16, 1.17),
	Color(1.14, 1.14, 1.14),
	Color(1.12, 1.12, 1.13),
	Color(1.15, 1.14, 1.13),
]
const EDGE := Color("9c958a")
const EDGE_SELECTED := Color("b8893a")
const HIGHLIGHT := Color(1, 1, 1, 0.7)
const SHADOW := Color(0.2, 0.16, 0.12, 0.22)

@export var joint := 3.0
@export var marble_scale := 0.9

var hovered := false
var selected := false

var _slab := PackedVector2Array()
var _inner := PackedVector2Array()
var _uvs := PackedVector2Array()
var _tone := Color.WHITE


func _init():
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


## points: the region polygon in this node's local space.
## tone: explicit stone color; pass a transparent color to pick one of TONES by seed.
func build(points: PackedVector2Array, tone: Color, seed_value: int):
	_tone = tone if tone.a > 0.0 else TONES[posmod(seed_value, TONES.size())]
	_slab = _largest(Geometry2D.offset_polygon(points, -joint))
	_inner = _largest(Geometry2D.offset_polygon(_slab, -2.5))

	# Offset the veins per region so neighbouring slabs are not cut from the same spot.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var vein_offset := Vector2(rng.randf() * MARBLE.get_width(), rng.randf() * MARBLE.get_height())
	var texture_size := Vector2(MARBLE.get_width(), MARBLE.get_height())
	_uvs = PackedVector2Array()
	for p in _slab:
		_uvs.append((p / marble_scale + vein_offset) / texture_size)

	queue_redraw()


func set_state(is_hovered: bool, is_selected: bool):
	hovered = is_hovered
	selected = is_selected
	queue_redraw()


func _draw():
	if _slab.size() < 3:
		return

	var lift := 7.0 if selected else 4.0
	draw_colored_polygon(_offset(_slab, Vector2(lift * 0.5, lift)), SHADOW)

	var fill := _tone
	if selected:
		fill = _tone * Color(1.0, 0.98, 0.94)
	elif hovered:
		fill = _tone * Color(0.97, 0.97, 0.97)
	var colors := PackedColorArray()
	colors.resize(_slab.size())
	colors.fill(fill)
	draw_polygon(_slab, colors, _uvs, MARBLE)

	if _inner.size() >= 3:
		draw_polyline(_closed(_inner), HIGHLIGHT, 1.5, true)
	draw_polyline(_closed(_slab), EDGE_SELECTED if selected else EDGE, 4.0 if selected else 1.5, true)


func _largest(polygons: Array) -> PackedVector2Array:
	var best := PackedVector2Array()
	var best_area := 0.0
	for polygon in polygons:
		var area := absf(_area(polygon))
		if area > best_area:
			best_area = area
			best = polygon
	return best


func _area(polygon: PackedVector2Array) -> float:
	var sum := 0.0
	for i in polygon.size():
		var a := polygon[i]
		var b := polygon[(i + 1) % polygon.size()]
		sum += a.x * b.y - b.x * a.y
	return sum * 0.5


func _closed(polygon: PackedVector2Array) -> PackedVector2Array:
	var result := polygon.duplicate()
	result.append(polygon[0])
	return result


func _offset(polygon: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in polygon:
		result.append(p + by)
	return result
