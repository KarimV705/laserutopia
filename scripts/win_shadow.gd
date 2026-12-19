class_name WinShadow
extends Control
## Hard square shadow of a window, offset down and to the right like the
## noon shadows of a metaphysical piazza. Drawn behind its parent panel;
## created by WinFrame.

const COLOR := UiStyle.WINDOW_SHADOW_COLOR

var length := UiStyle.WINDOW_SHADOW


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _draw():
	draw_rect(Rect2(length, size), COLOR)
