class_name ScreenLayout
## Fits the interface to the window. There are two layouts, wide and tall (a
## phone held upright, a narrow window), and one scale for everything.
##
## The scale goes in steps, because the DOS font is made of whole pixels: 1, 1.5,
## 2, 3… on a computer, by quarters on a touch screen, whose pixels are too
## small to see the difference. Panels place themselves on `size_changed` of
## the viewport and ask is_tall() which layout to take.

## The least room each layout needs, in interface pixels.
const WIDE_ROOM := Vector2(1080, 600)
const TALL_ROOM := Vector2(480, 800)
const LEAST_SCALE := 0.4
const LEAST_WINDOW := Vector2i(360, 360)

## Height of the console at the bottom in each layout.
const CONSOLE_WIDE := 120.0
const CONSOLE_TALL := 236.0


static func is_tall(size: Vector2) -> bool:
	return size.y > size.x


static func scale_for(window: Vector2, touch: bool) -> float:
	var room := TALL_ROOM if is_tall(window) else WIDE_ROOM
	var fit := minf(window.x / room.x, window.y / room.y)
	if fit < 1.0:
		return maxf(fit, LEAST_SCALE)
	var step := 0.25 if touch else (0.5 if fit < 2.0 else 1.0)
	return floorf(fit / step + 0.001) * step


## Keeps the scale of `window` right from now on.
static func follow(window: Window):
	window.content_scale_size = Vector2i.ZERO
	window.min_size = LEAST_WINDOW
	var font: FontFile = load(UiStyle.FONT_PATH)
	var update := func():
		var scale := scale_for(window.size, DisplayServer.is_touchscreen_available())
		# Hard pixels, as on a DOS screen: smoothing turns the letters to soap.
		# Only a window too small for whole letters has to be smoothed.
		var smooth := scale < 1.0
		font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY if smooth else TextServer.FONT_ANTIALIASING_NONE
		window.canvas_item_default_texture_filter = (Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR if smooth
				else Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST)
		window.content_scale_factor = scale
	window.size_changed.connect(update)
	update.call()


## Anchors a control to its parent: each side is [anchor, offset].
static func put(control: Control, left: Array, top: Array, right: Array, bottom: Array):
	var sides := [left, top, right, bottom]
	# Twice: an anchor cannot pass the opposite one, which may still be in its
	# old place the first time.
	for i in 8:
		control.set_anchor_and_offset(i % 4, sides[i % 4][0], sides[i % 4][1])
