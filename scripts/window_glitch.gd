class_name WindowGlitch
extends ColorRect
## Breaks the picture of a window for a moment (shaders/window_glitch.gdshader).
## Add it after the window, call burst(); with `restless` on it keeps twitching
## by itself from time to time.

const FRAME := 1.0 / 12.0
## Room around the window for the trail of copies.
const MARGIN := 64.0

var window: Control
var restless := false

var _peak := 0.0
var _length := 0.0
var _left := 0.0
var _frame := 0.0
var _rest := 1.5


func _init(target: Control):
	window = target
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/window_glitch.gdshader")
	paint.set_shader_parameter("ink", UiStyle.INK)
	paint.set_shader_parameter("rose", UiStyle.ROSE)
	paint.set_shader_parameter("azure", UiStyle.AZURE)
	material = paint


func burst(peak: float, seconds: float):
	_peak = peak
	_length = seconds
	_left = seconds
	_frame = 0.0


func _process(delta: float):
	if _left <= 0.0:
		visible = false
		if restless:
			_rest -= delta
			if _rest <= 0.0:
				_rest = randf_range(1.2, 3.5)
				burst(randf_range(0.15, 0.35), randf_range(0.1, 0.25))
		return
	_left -= delta
	_frame -= delta
	if _frame > 0.0:
		return
	# A new broken picture; between them the window stands still, as if it hung.
	_frame = FRAME
	visible = true
	var box := Rect2(window.position, window.size * window.scale)
	position = box.position - Vector2(MARGIN, MARGIN)
	size = box.size + Vector2(MARGIN, MARGIN) * 2
	var paint: ShaderMaterial = material
	paint.set_shader_parameter("area", size)
	paint.set_shader_parameter("room", get_viewport_rect().size)
	paint.set_shader_parameter("window", Vector4(MARGIN, MARGIN, box.size.x, box.size.y))
	paint.set_shader_parameter("seed", randf() * 90.0)
	# Strongest in the middle of the burst.
	paint.set_shader_parameter("strength", _peak * sin(PI * clampf(_left / _length, 0.12, 0.88)))
