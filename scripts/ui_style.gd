class_name UiStyle
## Design code of LaserUtopia: the imperial terminal, a Windows 95/98 desktop
## on which Caesar runs the empire. The one place for colors, sizes, spacing and
## the bevels every key and window is built from. The theme builder
## (tools/build_roman_theme.gd), the window chrome (WinFrame) and the map read
## these values; change them here, then rebuild the theme. The rules for using
## them are written up in md/Дизайн-код.md.

# --- surfaces -------------------------------------------------------------
## System face: the grey of Windows 95, tinted with the lavender of the fog.
const FACE := Color("dcd8e6")
## Lit side of a bevel.
const FACE_LIGHT := Color("eeecf4")
const HIGHLIGHT := Color("ffffff")
## Shaded side of a bevel.
const SHADOW := Color("8c87a6")
## Content fields: text boxes, slots, lists (white, as in Windows edit boxes).
const PAPER := Color("fbfaff")
const PAPER_DIM := Color("ebe8f2")

# --- ink --------------------------------------------------------------------
## Lapis ink: text, outlines, the darkest edge of a bevel, screens.
const INK := Color("18226b")
const INK_HOVER := Color("2a3a9e")
const MUTED := Color("5e5a7c")
const LINE := Color("b9b3cc")

# --- title bars (the Windows 98 gradient) -----------------------------------
const TITLE_FROM := Color("18226b")
const TITLE_TO := Color("3f86c8")
const TITLE_TEXT := Color("ffffff")
const TITLE_ICON := Color("ff8fbe")

# --- accents ----------------------------------------------------------------
const AZURE := Color("3f86c8")
const MAUVE := Color("d9cbe6")
## Neon rose: the frontier of Rome, the Capitol, anything that needs attention.
const ROSE := Color("ff4f9a")
const ROSE_DEEP := Color("d6307a")
const GROWTH := Color("1f8f5f")
const TOOLTIP := Color("ffffe1")
## Words of a decree, by field (DecreeBook): what, whom, where, by whom, how much.
const BLOCK_COLORS := {
	"action": Color("5b4bb0"),
	"target": Color("c2416f"),
	"place": Color("2f7fc1"),
	"place2": Color("2f7fc1"),
	"exec": Color("1d7a73"),
	"vol": Color("8a5a12"),
}
## Words of a Roman name, on the DOS screen of the first start.
const NAME_COLORS := {
	"given": Color("c2416f"),
	"family": Color("5b4bb0"),
	"nickname": Color("2f7fc1"),
}

# --- map --------------------------------------------------------------------
## *_TONE values multiply the material of a slab, so they may exceed 1.
const MAP_OUTER_TONE := Color(0.88, 0.86, 0.93)
const MAP_OUTER_INK := Color(0.09, 0.13, 0.42, 0.35)
const MAP_WATER := Color(0.27, 0.64, 1.0)
## Brighter than it looks: the warm light takes some of the blue away.
const MAP_SEA := Color(0.37, 0.78, 1.0)
const MAP_LAND := Color(0.84, 0.82, 0.9)
const MAP_SEAM := Color(0.42, 0.62, 1.0)
const MAP_LIMES := Color(1.0, 0.31, 0.6)
const MAP_ROME_TONE := Color(1.17, 1.17, 1.2)
const MAP_CAPITAL_TONE := Color(1.24, 1.14, 0.9)
const MAP_SELECTED_TONE := Color(0.5, 0.86, 1.5)
const MAP_FOREIGN_TONE := Color(1.06, 1.0, 1.16)
const MAP_SEA_SHADOW := Color(0.28, 0.62, 0.9)
## Lamps of the landmarks by day and by night; the sun itself is in DayCycle.
const MAP_LAMP_OFF := Color(0.36, 0.55, 0.85)
const MAP_LAMP := Color(1.0, 0.8, 0.45)
## Roads and cities: the copper of a circuit board.
const MAP_ROAD := Color(0.8, 0.58, 0.44)
## Temple roof of the Capitol.
const MAP_ROOF := Color(0.95, 0.6, 0.52)

# --- metrics (px at 1280×720) -----------------------------------------------
## Spacing steps: every gap and margin is one of these.
const SPACE_XS := 4
const SPACE_S := 8
const SPACE_M := 12
const SPACE_L := 16
const SPACE_XL := 24
## Bevel: two rings of one pixel.
const BEVEL := 2
const TITLE_BAR := 26
const KEY_HEIGHT := 40
const TAB_HEIGHT := 40
const BIG_KEY_HEIGHT := 96
const WINDOW_SHADOW := Vector2(6, 6)
const WINDOW_SHADOW_COLOR := Color(0.09, 0.13, 0.42, 0.22)

# --- type ---------------------------------------------------------------------
## One font: the 8×16 text mode of a VGA card. Its pixels are whole only at
## multiples of 16, so there are two sizes and no others; the logo alone is
## larger.
const FONT_PATH := "res://ui/fonts/PxPlus_IBM_VGA_8x16.ttf"
const TEXT := 16
const TEXT_BIG := 32
const TEXT_LOGO := 64

enum { RAISED, SUNKEN, PRESSED }


## A Windows 95 bevel as a nine-patch: two rings of light and shade around a
## flat face. RAISED for keys and frames, SUNKEN for fields and screens,
## PRESSED for a key held down. outlined adds the dark ring of a default
## button; open_bottom leaves the bottom edge out (a tab that joins what lies
## under it). Raised rings are derived from the face, so a lapis key is as
## solid as a grey one; sunken rings belong to the grey chrome around a field.
## The margins take two texels of face as well, so the stretched centre holds
## only face texels and filtering never smears the rings.
static func bevel(face: Color, style: int, outlined := false, open_bottom := false) -> StyleBoxTexture:
	var light := FACE_LIGHT if face == FACE else face.lightened(0.5)
	var high := HIGHLIGHT if face == FACE else face.lightened(0.28)
	var shade := SHADOW if face == FACE else face.darkened(0.35)
	var dark := INK if face == FACE else face.darkened(0.6)
	var rings: Array = []
	if outlined:
		rings.append([INK, INK])
	match style:
		RAISED:
			rings.append([light, dark])
			rings.append([high, shade])
		SUNKEN:
			rings.append([SHADOW, HIGHLIGHT])
			rings.append([INK, FACE_LIGHT])
		PRESSED:
			rings.append([dark, high])
			rings.append([shade, face])
	var n := rings.size()
	var margin := n + 2
	var side := margin * 2 + 2
	var img := Image.create(side, side, false, Image.FORMAT_RGBA8)
	for y in side:
		for x in side:
			var ring := mini(mini(x, y), side - 1 - x)
			if not open_bottom:
				ring = mini(ring, side - 1 - y)
			if ring >= n:
				img.set_pixel(x, y, face)
				continue
			var far := x == side - 1 - ring or (not open_bottom and y == side - 1 - ring)
			img.set_pixel(x, y, rings[ring][1] if far else rings[ring][0])
	var box := StyleBoxTexture.new()
	box.texture = ImageTexture.create_from_image(img)
	box.set_texture_margin_all(margin)
	if open_bottom:
		box.expand_margin_bottom = BEVEL
	box.content_margin_left = SPACE_M + n
	box.content_margin_right = SPACE_M + n
	box.content_margin_top = SPACE_XS + n
	box.content_margin_bottom = SPACE_XS + n
	return box


## The cross of a close key, drawn in pixels: a glyph would stretch the key to
## the line height of the font.
static func cross_icon() -> ImageTexture:
	var img := Image.create(10, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	for i in 8:
		for x in [i, i + 1]:
			img.set_pixel(x, i, INK)
			img.set_pixel(9 - x, i, INK)
	return ImageTexture.create_from_image(img)


## A Windows 95 rule: a shadow line over a highlight line.
static func etched(vertical := false) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = SHADOW
	b.border_color = HIGHLIGHT
	b.anti_aliasing = false
	b.set_content_margin_all(0)
	if vertical:
		b.border_width_right = 1
		b.content_margin_left = 1
	else:
		b.border_width_bottom = 1
		b.content_margin_top = 1
	return b


## Progress fill in blocks, as Windows 95 drew it. A transparent border of the
## bevel's width keeps the sunken track around it visible.
static func chunked_fill(color: Color) -> StyleBoxTexture:
	var chunk := 8
	var gap := 2
	var img := Image.create(chunk + BEVEL * 2, chunk + BEVEL * 2, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	for y in range(BEVEL + 1, BEVEL + chunk - 1):
		for x in range(BEVEL, BEVEL + chunk - gap):
			img.set_pixel(x, y, color)
	var box := StyleBoxTexture.new()
	box.texture = ImageTexture.create_from_image(img)
	box.set_texture_margin_all(BEVEL)
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.set_content_margin_all(0)
	return box
