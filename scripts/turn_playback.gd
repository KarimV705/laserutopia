class_name TurnPlayback
extends Control
## The end of a turn, shown on the map: one after another the decrees are carried
## out (OrderAnimation), each with its form under it and what it has changed,
## then the income of the week. A click or a key goes on to the next decree, Esc
## to the morning.

## A decree has changed the resources: the console counts along.
signal changed(change: Dictionary)

const SCENE_TIME := 2.6
const INCOME_TIME := 1.8
const LOOK_TIME := 0.45
const HOLD_TIME := 0.7
## When the tiles with the changes come up, in parts of the scene.
const RESULT_AT := 0.8

var map: Map3D
var playing := false

var _caption := PanelContainer.new()
var _lines := VBoxContainer.new()
var _skip := false
var _skip_all := false


func _init(the_map: Map3D):
	map = the_map
	theme = load("res://ui/roman_theme.tres")
	visible = false
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_caption.theme_type_variation = "Card"
	_caption.mouse_filter = MOUSE_FILTER_IGNORE
	_caption.z_index = 1
	add_child(_caption)
	var card := UiStyle.bevel(UiStyle.FACE, UiStyle.RAISED)
	card.set_content_margin_all(UiStyle.SPACE_M)
	_caption.add_theme_stylebox_override("panel", card)
	_lines.add_theme_constant_override("separation", UiStyle.SPACE_S)
	_lines.mouse_filter = MOUSE_FILTER_IGNORE
	_caption.add_child(_lines)


func _input(event):
	if not playing:
		return
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if key or click:
		_skip = true
		_skip_all = _skip_all or event.is_action_pressed("ui_cancel")
		get_viewport().set_input_as_handled()


## Shows the reports that have something to show. Returns when all is over.
func play(reports: Array):
	playing = true
	visible = true
	map.locked = true
	_skip_all = false
	for report in reports:
		if _skip_all:
			break
		if report.has("order") or report.get("income", false):
			await _scene(report)
	visible = false
	map.locked = false
	playing = false


func _scene(report: Dictionary):
	_skip = false
	var income: bool = report.get("income", false)
	_write_caption(report)
	var animation := OrderAnimation.new(map, report)
	add_child(animation)
	move_child(animation, 0)
	map.frame(animation.points(), _free())
	animation.visible = false
	await _wait(LOOK_TIME)
	animation.visible = true
	var length := INCOME_TIME if income else SCENE_TIME
	var tween := create_tween()
	tween.tween_property(animation, "t", 1.0, length).from(0.0)
	await _wait(length * RESULT_AT)
	var change: Dictionary = report.get("change", {})
	if not change.is_empty():
		var row := ChangeRow.new(change)
		_lines.add_child(row)
		_lines.move_child(row, 1)
		changed.emit(change)
	_place_caption.call_deferred()
	Sfx.play("stamp")
	await _wait(length * (1.0 - RESULT_AT) + HOLD_TIME)
	tween.kill()
	# Skipped: what the scene does to the map still has to be done.
	animation.t = 1.0
	animation.visible = true
	await get_tree().process_frame
	animation.queue_free()


func _wait(seconds: float):
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end and not _skip:
		await get_tree().process_frame


func _write_caption(report: Dictionary):
	for child in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
	if report.has("order"):
		var slip := DecreeSlip.new(report["order"])
		slip.custom_minimum_size.x = _width() - UiStyle.SPACE_M * 2
		_lines.add_child(slip)
	else:
		var title := Label.new()
		title.text = "Поступления за неделю"
		title.theme_type_variation = "BodyText"
		_lines.add_child(title)
	var hint := Label.new()
	hint.text = "Нажмите, чтобы пропустить"
	hint.theme_type_variation = "SmallText"
	_lines.add_child(hint)
	_place_caption()
	_place_caption.call_deferred()


func _width() -> float:
	return minf(get_viewport_rect().size.x - 24, 440)


func _console() -> float:
	return ScreenLayout.CONSOLE_TALL if ScreenLayout.is_tall(get_viewport_rect().size) else ScreenLayout.CONSOLE_WIDE


## Above the console, as high as it needs.
func _place_caption():
	var width := _width()
	var height := _caption.get_combined_minimum_size().y
	var bottom := -_console() - 14
	ScreenLayout.put(_caption, [0.5, -width / 2], [1, bottom - height], [0.5, width / 2], [1, bottom])


## The part of the map that nothing covers.
func _free() -> Rect2:
	var screen := get_viewport_rect().size
	var top := 140.0 if ScreenLayout.is_tall(screen) else 56.0
	return Rect2(20, top, screen.x - 40, screen.y - top - _console() - 170)
