@tool
class_name WinFrame
extends Control
## Window chrome of the imperial terminal, after Windows 98: a title bar that
## runs from lapis to azure, set three pixels inside the raised frame of the
## parent panel, a grey close key at its right end, and a hard square shadow
## behind the window. Put it as the first child of a window panel; it fills the
## panel and moves the sibling CloseButton into the bar. Sizes and colors come
## from the design code, UiStyle.

## The bar sits inside the bevel and one pixel of face, as in Windows 95.
const INSET := UiStyle.BEVEL + 1
const BAR_HEIGHT := UiStyle.TITLE_BAR
const CLOSE_SIZE := Vector2(22, 20)

@export var title := "Окно":
	set(value):
		title = value
		queue_redraw()
## Glyph at the left end of the title bar.
@export var icon := "■":
	set(value):
		icon = value
		queue_redraw()
## How far the shadow falls, in pixels; zero for no shadow.
@export var shadow_length := UiStyle.WINDOW_SHADOW


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_place_close_button()
	resized.connect(_place_close_button)
	if shadow_length != Vector2.ZERO and not Engine.is_editor_hint():
		var shadow := WinShadow.new()
		shadow.length = shadow_length
		get_parent().add_child.call_deferred(shadow, false, Node.INTERNAL_MODE_FRONT)


func _place_close_button():
	var close_button := get_parent().get_node_or_null("CloseButton") as Control
	if close_button == null:
		return
	var gap := (BAR_HEIGHT - CLOSE_SIZE.y) / 2.0
	close_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close_button.offset_right = -INSET - gap
	close_button.offset_left = close_button.offset_right - CLOSE_SIZE.x
	close_button.offset_top = INSET + gap
	close_button.offset_bottom = close_button.offset_top + CLOSE_SIZE.y
	close_button.theme_type_variation = &"WinClose"
	if close_button is Button and not Engine.is_editor_hint():
		var key := close_button as Button
		key.text = ""
		key.icon = UiStyle.cross_icon()
		key.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.size = CLOSE_SIZE


func _draw():
	var bar := Rect2(INSET, INSET, size.x - INSET * 2, BAR_HEIGHT)
	var a := UiStyle.TITLE_FROM
	var b := UiStyle.TITLE_TO
	draw_polygon(
		PackedVector2Array([bar.position, Vector2(bar.end.x, bar.position.y), bar.end, Vector2(bar.position.x, bar.end.y)]),
		PackedColorArray([a, b, b, a]))
	var font := get_theme_font("font", &"WinTitle")
	var font_size := get_theme_font_size("font_size", &"WinTitle")
	var baseline := INSET + (BAR_HEIGHT + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	var x := INSET + 8.0
	if not icon.is_empty():
		draw_string(font, Vector2(x, baseline), icon, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UiStyle.TITLE_ICON)
		x += font.get_string_size(icon, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 8.0
	draw_string(font, Vector2(x, baseline), title, HORIZONTAL_ALIGNMENT_LEFT, bar.end.x - x - CLOSE_SIZE.x - 8.0, font_size, UiStyle.TITLE_TEXT)
