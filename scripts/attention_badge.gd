class_name AttentionBadge
extends Control
## «Обрати внимание сюда»: a small rose plate on the corner of a key, with a
## number or «!». It blinks when it appears and then stays still.

const HEIGHT := 20.0
## Above and inside the right top corner of the key.
const OFFSET := Vector2(-4, -8)
const BLINKS := 3
const BLINK_TIME := 0.14

## Empty: no badge.
var text := "":
	set(value):
		if value == text:
			return
		var appears := text.is_empty()
		text = value
		_place()
		if appears:
			_blink()

var _tween: Tween


## Puts a badge on a key; the caller sets its text.
static func on(key: Control) -> AttentionBadge:
	var badge := AttentionBadge.new()
	badge.mouse_filter = MOUSE_FILTER_IGNORE
	badge.visible = false
	key.add_child(badge)
	badge._place()
	return badge


func _place():
	visible = not text.is_empty()
	var width := maxf(HEIGHT, text.length() * 8 + 12)
	ScreenLayout.put(self, [1, OFFSET.x - width], [0, OFFSET.y], [1, OFFSET.x], [0, OFFSET.y + HEIGHT])
	queue_redraw()


func _blink():
	if _tween:
		_tween.kill()
	modulate.a = 1.0
	if not is_inside_tree():
		return
	_tween = create_tween()
	for i in BLINKS:
		for alpha in [0.0, 1.0]:
			_tween.tween_callback(set_modulate.bind(Color(1, 1, 1, alpha)))
			_tween.tween_interval(BLINK_TIME)


func _draw():
	var plate := Rect2(Vector2.ZERO, size)
	draw_rect(plate, UiStyle.INK)
	draw_rect(plate.grow(-1), UiStyle.ROSE_DEEP)
	draw_rect(Rect2(1, 1, size.x - 2, 1), UiStyle.TITLE_ICON)
	draw_rect(Rect2(1, 1, 1, size.y - 2), UiStyle.TITLE_ICON)
	var font: Font = load(UiStyle.FONT_PATH)
	draw_string(font, Vector2((size.x - text.length() * 8) / 2, 2 + font.get_ascent(UiStyle.TEXT)).floor(), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.TEXT, UiStyle.TITLE_TEXT)
