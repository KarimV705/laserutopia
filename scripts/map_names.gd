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
var night := false:
	set(value):
		if night != value:
			night = value
			queue_redraw()

var _names: Array[Dictionary] = []


func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(queue_redraw)


## at: world position of its middle; room: free width there, world units;
## rank: the smaller, the more important.
func add(text: String, at: Vector3, room: float, color: Color, rank: int):
	_names.append({"text": text.to_upper(), "at": at, "room": room, "color": color, "rank": rank})


## Call once after the last add().
func arrange():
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
		if room >= width * 2.4 and room >= entry.room * CLOSE:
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
		var color: Color = entry.color
		if night:
			color = Color(NIGHT_INK, color.a)
		draw_string(FONT, box.position + Vector2(0, FONT.get_ascent(font_size)), entry.text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
