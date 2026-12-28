class_name MapNames
extends Control
## Names on the map, printed the way a terminal prints: level, in the two sizes
## of the DOS font, pixel for pixel. They keep to their place on the map but not
## to its tilt. A name that has no room at this zoom, or would run into a more
## important one, is left out until the player comes closer.

const FONT := preload(UiStyle.FONT_PATH)
## At night names switch to light letters, the way a terminal inverts.
const NIGHT_INK := Color(0.88, 0.92, 1.0)
## A name may be this much wider than the room it has.
const SQUEEZE := 2.2
## Pixels in a world unit from which the names are big: one size for the whole
## map at a distance, double size up close.
const CLOSE := 70.0
## Free pixels around a name.
const GAP := Vector2(6, 1)

var camera: Camera3D

## How far the night has come, 0..1, and whether it is leaving.
var _night := 0.0
var _dawn := false

var _names: Array[Dictionary] = []
var _west := 0.0
var _east := 1.0


func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(queue_redraw)


## at: world position of its middle; room: free width there, world units;
## rank: the smaller, the more important.
## small: never in the big letters. Returns the entry; its color may be changed.
func add(text: String, at: Vector3, room: float, color: Color, rank: int, small := false) -> Dictionary:
	var entry := {"text": text.to_upper(), "at": at, "room": room, "color": color, "rank": rank, "small": small}
	_names.append(entry)
	return entry


## The names do not change color all at once: the change runs over the map from
## the east, where the night and the sun come from.
func set_night(value: float, dawn: bool):
	if not is_equal_approx(value, _night) or dawn != _dawn:
		_night = value
		_dawn = dawn
		queue_redraw()


func _night_at(x: float) -> float:
	const FADE := 0.25
	var east := clampf(inverse_lerp(_west, _east, x), 0.0, 1.0)
	var turn := east if _dawn else 1.0 - east
	return clampf((_night * (1.0 + FADE) - turn) / FADE, 0.0, 1.0)


## Call once after the last add().
func arrange():
	var across := _names.map(func(entry): return entry.at.x)
	_west = across.min()
	_east = across.max()
	_names.sort_custom(func(a, b):
		return a.room > b.room if a.rank == b.rank else a.rank < b.rank)
	queue_redraw()


func _draw():
	if camera == null:
		return
	var screen := Rect2(Vector2.ZERO, size)
	var pixel := get_viewport().get_screen_transform().get_scale().x
	var taken: Array[Rect2] = []
	for entry in _names:
		if camera.is_position_behind(entry.at):
			continue
		var at := camera.unproject_position(entry.at)
		var room := camera.unproject_position(entry.at + Vector3(entry.room, 0, 0)).x - at.x
		var width: float = entry.text.length() * UiStyle.TEXT / 2.0
		var font_size := UiStyle.TEXT
		if not entry.small and room >= width * 2.4 and room >= entry.room * CLOSE:
			font_size = UiStyle.TEXT_BIG
			width *= 2.0
		elif room * SQUEEZE < width:
			continue
		var box := Rect2(at - Vector2(width, font_size) / 2.0, Vector2(width, font_size))
		# On whole pixels of the screen, or the letters blur.
		box.position = (box.position * pixel).round() / pixel
		if not screen.intersects(box):
			continue
		var padded := box.grow_individual(GAP.x, GAP.y, GAP.x, GAP.y)
		if taken.any(func(other): return other.intersects(padded)):
			continue
		taken.append(padded)
		var color: Color = entry.color.lerp(Color(NIGHT_INK, entry.color.a), _night_at(entry.at.x))
		draw_string(FONT, box.position + Vector2(0, FONT.get_ascent(font_size)), entry.text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
