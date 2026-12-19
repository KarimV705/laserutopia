class_name WinZoom
extends Control
## The way Windows 95 opened a window: an empty frame with a caption jumps in a
## few steps from what was clicked to where the window will be, then the window
## is simply there. No easing, no fading. The same frame marks a window while
## it is dragged.

const STEPS := 8
const STEP_TIME := 0.024

## Where the frame is now, in screen pixels.
var frame := Rect2():
	set(value):
		frame = value
		queue_redraw()


## Plays the jump over everything else and calls `done` at the end. Freeing the
## returned node cancels it.
static func play(host: Node, from: Rect2, to: Rect2, done := Callable()) -> WinZoom:
	Sfx.play("open" if to.get_area() > from.get_area() else "close")
	var zoom := outline(host, from)
	var tween := zoom.create_tween()
	for i in range(1, STEPS + 1):
		var part := float(i) / STEPS
		tween.tween_interval(STEP_TIME)
		tween.tween_callback(func():
			zoom.frame = Rect2(from.position.lerp(to.position, part).round(), from.size.lerp(to.size, part).round()))
	tween.tween_callback(func():
		zoom.queue_free()
		if done.is_valid():
			done.call())
	return zoom


## A frame that stays until it is freed.
static func outline(host: Node, at: Rect2) -> WinZoom:
	var zoom := WinZoom.new()
	zoom.frame = at
	zoom.top_level = true
	zoom.z_index = 100
	zoom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(zoom)
	return zoom


## Screen rectangle of a control, scale included.
static func rect_of(control: Control) -> Rect2:
	return control.get_global_transform() * Rect2(Vector2.ZERO, control.size)


## The key that was just pressed, or a small frame in the middle of the screen.
static func origin_for(control: Control) -> Rect2:
	var focus := control.get_viewport().gui_get_focus_owner()
	if focus is Button and focus.is_visible_in_tree():
		return rect_of(focus)
	return Rect2(control.get_viewport_rect().get_center() - Vector2(40, 20), Vector2(80, 40))


func _draw():
	var bar := minf(UiStyle.TITLE_BAR, frame.size.y)
	var a := UiStyle.TITLE_FROM
	var b := UiStyle.TITLE_TO
	var end := frame.position.x + frame.size.x
	draw_polygon(PackedVector2Array([frame.position, Vector2(end, frame.position.y),
			Vector2(end, frame.position.y + bar), Vector2(frame.position.x, frame.position.y + bar)]),
			PackedColorArray([a, b, b, a]))
	draw_rect(frame.grow(-1), UiStyle.FACE, false, 2.0)
	draw_rect(frame, UiStyle.INK, false, 1.0)
