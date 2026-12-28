extends SceneTree
## Generates res://ui/roman_theme.tres: the look of the "imperial terminal", a
## Windows 95/98 desktop on which Caesar watches the war and reads the reports.
##
## Every value comes from the design code, UiStyle (scripts/ui_style.gd); the
## rules are written up in md/Дизайн-код.md. Windows and keys are grey-lavender
## chrome with two-ring bevels: raised for what can be pressed, sunken for
## fields and screens, pressed keys sink. Screens are lapis. No textures, no
## gloss. One font, the 8×16 text mode of a DOS machine, in two sizes.
##
## Run from the project root (after new fonts or classes were added, import first):
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_roman_theme.gd -- theme

const THEME_PATH := "res://ui/roman_theme.tres"

const FACE := UiStyle.FACE
const FACE_LIGHT := UiStyle.FACE_LIGHT
const PAPER := UiStyle.PAPER
const PAPER_DIM := UiStyle.PAPER_DIM
const INK := UiStyle.INK
const INK_HOVER := UiStyle.INK_HOVER
const MUTED := UiStyle.MUTED
const SHADOW := UiStyle.SHADOW
const LINE := UiStyle.LINE
const MAUVE := UiStyle.MAUVE
const AZURE := UiStyle.AZURE
const ROSE := UiStyle.ROSE
const ROSE_DEEP := UiStyle.ROSE_DEEP
const GROWTH := UiStyle.GROWTH
const WHITE := UiStyle.HIGHLIGHT
const RAISED := UiStyle.RAISED
const SUNKEN := UiStyle.SUNKEN
const PRESSED := UiStyle.PRESSED


func _initialize():
	if "theme" in OS.get_cmdline_user_args():
		build_theme()
	else:
		push_error("Pass -- theme")
	quit()


func build_theme():
	var theme := Theme.new()

	var dos: Font = load(UiStyle.FONT_PATH)

	theme.default_font = dos
	theme.default_font_size = UiStyle.TEXT

	# --- panels -----------------------------------------------------------
	var window := bevel(FACE, RAISED)
	theme.set_stylebox("panel", "Panel", window)
	theme.set_stylebox("panel", "PanelContainer", window)
	# A window: raised chrome; WinFrame draws the title bar over it.
	add_panel_variation(theme, "Card", bevel(FACE, RAISED))
	add_panel_variation(theme, "GildedFrame", StyleBoxEmpty.new())
	add_panel_variation(theme, "Console", bevel(FACE, RAISED))
	# Strip of the empire's resources: the raised body of the console.
	add_panel_variation(theme, "Strip", bevel(FACE, RAISED))
	add_panel_variation(theme, "TopRule", StyleBoxEmpty.new())
	# Veil behind a modal window: the lavender of the fog, half seen through.
	add_panel_variation(theme, "Veil", flat(Color(0.33, 0.27, 0.5, 0.42)))
	# Portrait frame of an official: a lapis screen set into the chrome.
	add_panel_variation(theme, "Parchment", bevel(INK, SUNKEN))
	# Fields of the decree: white wells, ready to take the dragged word.
	add_panel_variation(theme, "DecreeSlot", bevel(PAPER, SUNKEN))
	add_panel_variation(theme, "DecreeSlotActive", bevel(PAPER.lerp(AZURE, 0.18), SUNKEN))
	# Screens: the decree as it will be sent, reports, the player display.
	add_panel_variation(theme, "PhraseBar", bevel(INK, SUNKEN))
	add_panel_variation(theme, "Terminal", bevel(INK, SUNKEN))
	# Status chip of the terminal (turn and date).
	var chip := bevel(INK, SUNKEN)
	chip.content_margin_left = UiStyle.SPACE_L
	chip.content_margin_right = UiStyle.SPACE_L
	chip.content_margin_top = 8
	chip.content_margin_bottom = 8
	add_panel_variation(theme, "Lcd", chip)
	add_panel_variation(theme, "Well", StyleBoxEmpty.new())
	add_panel_variation(theme, "Tray", StyleBoxEmpty.new())
	for kind in UiStyle.BLOCK_COLORS:
		add_panel_variation(theme, "Block_" + kind, bevel(UiStyle.BLOCK_COLORS[kind], RAISED))

	# The DOS screen of the first start: text mode, so no bevels at all.
	for kind in UiStyle.NAME_COLORS:
		var word := flat(UiStyle.NAME_COLORS[kind])
		word.set_content_margin_all(UiStyle.SPACE_XS)
		add_panel_variation(theme, "Block_" + kind, word)
	add_panel_variation(theme, "DosSlot", framed(INK, MAUVE))
	add_panel_variation(theme, "DosSlotActive", framed(INK_HOVER, WHITE))

	# --- labels -----------------------------------------------------------
	theme.set_color("font_color", "Label", INK)
	theme.set_constant("line_spacing", "Label", 2)
	# Names of provinces and people, questions: double size.
	add_label_variation(theme, "TitleLabel", dos, UiStyle.TEXT_BIG, INK)
	add_label_variation(theme, "PanelTitle", dos, UiStyle.TEXT_BIG, INK)
	add_label_variation(theme, "LogoLabel", dos, UiStyle.TEXT_LOGO, INK)
	theme.set_color("font_shadow_color", "LogoLabel", UiStyle.TITLE_ICON)
	theme.set_constant("shadow_offset_x", "LogoLabel", 4)
	theme.set_constant("shadow_offset_y", "LogoLabel", 4)
	# Prose: what officials say, explanations.
	add_label_variation(theme, "BodyText", dos, UiStyle.TEXT, INK)
	add_label_variation(theme, "OrderText", dos, UiStyle.TEXT_BIG, INK)
	# Captions next to values, column heads.
	add_label_variation(theme, "SmallText", dos, UiStyle.TEXT, MUTED)
	add_label_variation(theme, "HeaderLabel", dos, UiStyle.TEXT, MUTED)
	add_label_variation(theme, "RowNote", dos, UiStyle.TEXT, MUTED)
	# The machine: values, dates, read-outs.
	add_label_variation(theme, "StatLabel", dos, UiStyle.TEXT, INK)
	add_label_variation(theme, "ResourceValue", dos, UiStyle.TEXT, INK)
	add_label_variation(theme, "DateLabel", dos, UiStyle.TEXT, INK)
	add_label_variation(theme, "TurnLabel", dos, UiStyle.TEXT, INK)
	theme.set_constant("line_spacing", "DateLabel", 0)
	theme.set_constant("line_spacing", "TurnLabel", 0)
	add_label_variation(theme, "IconLabel", dos, UiStyle.TEXT, INK)
	add_label_variation(theme, "DeltaUp", dos, UiStyle.TEXT, GROWTH)
	add_label_variation(theme, "DeltaDown", dos, UiStyle.TEXT, ROSE_DEEP)
	add_label_variation(theme, "DeltaFlat", dos, UiStyle.TEXT, SHADOW)
	add_label_variation(theme, "EnergyToken", dos, UiStyle.TEXT, INK)
	add_label_variation(theme, "WinTitle", dos, UiStyle.TEXT, UiStyle.TITLE_TEXT)
	add_label_variation(theme, "PhraseText", dos, UiStyle.TEXT, WHITE)
	add_label_variation(theme, "BlockText", dos, UiStyle.TEXT, WHITE)
	add_label_variation(theme, "SlotNumber", dos, UiStyle.TEXT_BIG, LINE)
	add_label_variation(theme, "TerminalTitle", dos, UiStyle.TEXT, WHITE)
	add_label_variation(theme, "TerminalText", dos, UiStyle.TEXT, Color("e6e3f2"))
	add_label_variation(theme, "TerminalSmall", dos, UiStyle.TEXT, MAUVE)
	add_label_variation(theme, "TerminalAlert", dos, UiStyle.TEXT, ROSE)
	add_label_variation(theme, "LcdText", dos, UiStyle.TEXT, MAUVE)
	add_label_variation(theme, "DosText", dos, UiStyle.TEXT, MAUVE)
	add_label_variation(theme, "DosName", dos, UiStyle.TEXT_BIG, WHITE)
	# The DOS font has no line gap of its own.
	for name in ["BodyText", "TerminalText", "SmallText", "RowNote", "DosText"]:
		theme.set_constant("line_spacing", name, 6)
	var lcd := bevel(INK, SUNKEN)
	lcd.content_margin_left = 10
	lcd.content_margin_right = 10
	lcd.content_margin_top = 6
	lcd.content_margin_bottom = 6
	theme.set_stylebox("normal", "LcdText", lcd)
	# Status line at the foot of a window: a sunken field, as in Windows 95.
	add_label_variation(theme, "StatusText", dos, UiStyle.TEXT, MUTED)
	var status := bevel(FACE, SUNKEN)
	status.content_margin_left = UiStyle.SPACE_M
	status.content_margin_top = 11
	status.content_margin_bottom = 11
	theme.set_stylebox("normal", "StatusText", status)
	# Map labels in the 2D preview of the scene (the game draws its own in 3D).
	theme.set_type_variation("MapLabel", "Label")
	theme.set_font("font", "MapLabel", dos)
	theme.set_font_size("font_size", "MapLabel", UiStyle.TEXT)
	theme.set_color("font_color", "MapLabel", INK)

	# --- separators, scroll bars, sliders, meters ------------------------
	theme.set_stylebox("separator", "HSeparator", UiStyle.etched())
	theme.set_constant("separation", "HSeparator", 8)
	theme.set_stylebox("separator", "VSeparator", UiStyle.etched(true))
	theme.set_constant("separation", "VSeparator", 2)
	theme.set_type_variation("TerminalRule", "HSeparator")
	var dashes := StyleBoxLine.new()
	dashes.color = Color(MAUVE, 0.5)
	dashes.thickness = 1
	theme.set_stylebox("separator", "TerminalRule", dashes)

	# Scroll bar: a pale track with a raised thumb.
	var track := flat(FACE_LIGHT)
	track.set_content_margin_all(0)
	track.content_margin_left = 7
	track.content_margin_right = 7
	theme.set_stylebox("scroll", "VScrollBar", track)
	theme.set_stylebox("scroll_focus", "VScrollBar", track)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var thumb := bevel(FACE, RAISED)
		thumb.set_content_margin_all(6)
		theme.set_stylebox(state, "VScrollBar", thumb)

	# Slider: a sunken groove and a raised upright thumb.
	var groove := bevel(PAPER, SUNKEN)
	groove.set_content_margin_all(2)
	theme.set_stylebox("slider", "HSlider", groove)
	theme.set_stylebox("grabber_area", "HSlider", StyleBoxEmpty.new())
	theme.set_stylebox("grabber_area_highlight", "HSlider", StyleBoxEmpty.new())
	theme.set_icon("grabber", "HSlider", thumb_icon(FACE))
	theme.set_icon("grabber_highlight", "HSlider", thumb_icon(FACE_LIGHT))

	theme.set_stylebox("background", "ProgressBar", bevel(PAPER, SUNKEN))
	theme.set_stylebox("fill", "ProgressBar", UiStyle.chunked_fill(INK))
	theme.set_type_variation("Meter", "ProgressBar")
	var meter_track := bevel(PAPER, SUNKEN)
	meter_track.set_content_margin_all(0)
	theme.set_stylebox("background", "Meter", meter_track)
	theme.set_stylebox("fill", "Meter", UiStyle.chunked_fill(INK))

	# --- buttons ----------------------------------------------------------
	# Default: a raised grey key that sinks when pressed.
	theme.set_font("font", "Button", dos)
	theme.set_font_size("font_size", "Button", UiStyle.TEXT)
	theme.set_stylebox("normal", "Button", key(FACE, RAISED))
	theme.set_stylebox("hover", "Button", key(FACE_LIGHT, RAISED))
	theme.set_stylebox("pressed", "Button", key(FACE, PRESSED))
	theme.set_stylebox("hover_pressed", "Button", key(FACE_LIGHT, PRESSED))
	theme.set_stylebox("disabled", "Button", key(FACE, RAISED))
	theme.set_stylebox("focus", "Button", focus_ring())
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, "Button", INK)
	theme.set_color("font_disabled_color", "Button", SHADOW)
	theme.set_constant("h_separation", "Button", 8)

	# Primary action of a screen (issue the decree, end the turn): a lapis key
	# with the dark outline Windows gives the default button.
	theme.set_type_variation("SealButton", "Button")
	theme.set_stylebox("normal", "SealButton", key(INK, RAISED, true))
	theme.set_stylebox("hover", "SealButton", key(INK_HOVER, RAISED, true))
	theme.set_stylebox("pressed", "SealButton", key(INK, PRESSED, true))
	theme.set_stylebox("hover_pressed", "SealButton", key(INK_HOVER, PRESSED, true))
	theme.set_stylebox("disabled", "SealButton", key(FACE, RAISED, true))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(state, "SealButton", WHITE)
	theme.set_color("font_disabled_color", "SealButton", SHADOW)

	# The two big keys that bookend the console: Аудит on the left, Завершить ход
	# on the right.
	theme.set_type_variation("AuditButton", "Button")
	theme.set_font_size("font_size", "AuditButton", UiStyle.TEXT_BIG)
	theme.set_stylebox("normal", "AuditButton", key(FACE, RAISED, true))
	theme.set_stylebox("hover", "AuditButton", key(FACE_LIGHT, RAISED, true))
	theme.set_stylebox("pressed", "AuditButton", key(FACE, PRESSED, true))
	theme.set_stylebox("hover_pressed", "AuditButton", key(FACE_LIGHT, PRESSED, true))
	theme.set_stylebox("disabled", "AuditButton", key(FACE, RAISED, true))
	theme.set_type_variation("EndTurnButton", "SealButton")
	theme.set_font_size("font_size", "EndTurnButton", UiStyle.TEXT_BIG)

	# A key of the DOS screen: inverse letters on a plain bar.
	theme.set_type_variation("DosButton", "Button")
	theme.set_stylebox("normal", "DosButton", flat(MAUVE))
	theme.set_stylebox("hover", "DosButton", flat(WHITE))
	theme.set_stylebox("pressed", "DosButton", flat(UiStyle.TITLE_ICON))
	theme.set_stylebox("hover_pressed", "DosButton", flat(UiStyle.TITLE_ICON))
	theme.set_stylebox("disabled", "DosButton", framed(INK, MUTED))

	# Tabs on top of the resource strip (Указ, Донесения): open at the bottom,
	# so each tab joins the strip under it, as in a Windows 95 property sheet.
	theme.set_type_variation("TabButton", "Button")
	theme.set_font_size("font_size", "TabButton", UiStyle.TEXT)
	theme.set_stylebox("normal", "TabButton", tab(FACE, RAISED))
	theme.set_stylebox("hover", "TabButton", tab(FACE_LIGHT, RAISED))
	theme.set_stylebox("pressed", "TabButton", tab(FACE, PRESSED))
	theme.set_stylebox("hover_pressed", "TabButton", tab(FACE_LIGHT, PRESSED))
	theme.set_stylebox("disabled", "TabButton", tab(FACE, RAISED))

	# A row of a list, as in the Windows 95 Explorer: the chosen one is lapis.
	theme.set_type_variation("ListRow", "Button")
	theme.set_stylebox("normal", "ListRow", flat(UiStyle.PAPER))
	theme.set_stylebox("hover", "ListRow", flat(UiStyle.PAPER_DIM))
	for state in ["pressed", "hover_pressed"]:
		theme.set_stylebox(state, "ListRow", flat(INK))
		theme.set_color("font_%s_color" % state, "ListRow", WHITE)

	# A question on a paper report: a frame in violet ink.
	theme.set_type_variation("InkButton", "Button")
	var violet: Color = UiStyle.BLOCK_COLORS["action"]
	for pair in [["normal", UiStyle.PAPER], ["disabled", UiStyle.PAPER], ["hover", UiStyle.TOOLTIP], ["pressed", violet], ["hover_pressed", violet]]:
		var ink := framed(pair[1], violet)
		ink.content_margin_top = 5
		ink.content_margin_bottom = 5
		theme.set_stylebox(pair[0], "InkButton", ink)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_disabled_color"]:
		theme.set_color(state, "InkButton", violet)
	for state in ["font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, "InkButton", WHITE)

	# Icon key: player controls.
	theme.set_type_variation("IconButton", "Button")
	theme.set_font("font", "IconButton", dos)
	theme.set_font_size("font_size", "IconButton", UiStyle.TEXT)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var icon_key := theme.get_stylebox(state, "Button").duplicate() as StyleBox
		icon_key.set_content_margin_all(0)
		theme.set_stylebox(state, "IconButton", icon_key)

	# Close key in a title bar: a small grey key with a lapis cross.
	theme.set_type_variation("WinClose", "Button")
	theme.set_font("font", "WinClose", dos)
	theme.set_font_size("font_size", "WinClose", UiStyle.TEXT)
	for pair in [["normal", RAISED], ["hover", RAISED], ["pressed", PRESSED], ["hover_pressed", PRESSED]]:
		var close := bevel(FACE if pair[0] != "hover" else FACE_LIGHT, pair[1])
		close.set_content_margin_all(0)
		theme.set_stylebox(pair[0], "WinClose", close)
	theme.set_stylebox("focus", "WinClose", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(state, "WinClose", INK)

	# --- tooltip ----------------------------------------------------------
	var tip := flat(UiStyle.TOOLTIP)
	tip.border_color = INK
	tip.set_border_width_all(1)
	tip.content_margin_left = 8
	tip.content_margin_right = 8
	tip.content_margin_top = 4
	tip.content_margin_bottom = 4
	theme.set_stylebox("panel", "TooltipPanel", tip)
	theme.set_color("font_color", "TooltipLabel", INK)
	theme.set_font("font", "TooltipLabel", dos)
	theme.set_font_size("font_size", "TooltipLabel", UiStyle.TEXT)

	var err := ResourceSaver.save(theme, THEME_PATH)
	print("Saved ", THEME_PATH, " err=", err)


func flat(bg: Color) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.anti_aliasing = false
	b.set_content_margin_all(UiStyle.SPACE_S)
	return b


func framed(bg: Color, line: Color) -> StyleBoxFlat:
	var b := flat(bg)
	b.border_color = line
	b.set_border_width_all(1)
	return b


func bevel(face: Color, style: int, outlined := false) -> StyleBoxTexture:
	return UiStyle.bevel(face, style, outlined)


## A key: a bevel with roomy sides. A pressed key's label moves one pixel down
## and right, as on a real Windows 95 key.
func key(face: Color, style: int, outlined := false) -> StyleBoxTexture:
	var b := UiStyle.bevel(face, style, outlined)
	b.content_margin_left = 14
	b.content_margin_right = 14
	b.content_margin_top = 6
	b.content_margin_bottom = 6
	if style == PRESSED:
		b.content_margin_left += 1
		b.content_margin_right -= 1
		b.content_margin_top += 1
		b.content_margin_bottom -= 1
	return b


func tab(face: Color, style: int) -> StyleBoxTexture:
	var b := UiStyle.bevel(face, style, false, true)
	b.content_margin_top = 6
	b.content_margin_bottom = 4
	if style == PRESSED:
		b.content_margin_top += 1
		b.content_margin_bottom -= 1
	return b


## Keyboard focus: a dotted rectangle inside the key, as Windows draws it.
func focus_ring() -> StyleBoxTexture:
	var side := 8
	var img := Image.create(side, side, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	for i in side:
		var on := i % 2 == 0
		if on:
			img.set_pixel(i, 0, INK)
			img.set_pixel(i, side - 1, INK)
			img.set_pixel(0, i, INK)
			img.set_pixel(side - 1, i, INK)
	var b := StyleBoxTexture.new()
	b.texture = ImageTexture.create_from_image(img)
	b.set_texture_margin_all(2)
	b.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	b.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	b.draw_center = false
	b.set_expand_margin_all(-5)
	return b


## Slider thumb: an upright raised key.
func thumb_icon(face: Color) -> ImageTexture:
	var w := 11
	var h := 20
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(face)
	for x in w:
		img.set_pixel(x, 0, UiStyle.FACE_LIGHT)
		img.set_pixel(x, 1, UiStyle.HIGHLIGHT)
		img.set_pixel(x, h - 2, SHADOW)
		img.set_pixel(x, h - 1, INK)
	for y in h:
		img.set_pixel(0, y, UiStyle.FACE_LIGHT)
		img.set_pixel(1, y, UiStyle.HIGHLIGHT)
		img.set_pixel(w - 2, y, SHADOW)
		img.set_pixel(w - 1, y, INK)
	img.set_pixel(1, h - 1, INK)
	img.set_pixel(w - 1, 1, INK)
	return ImageTexture.create_from_image(img)


func add_panel_variation(theme: Theme, name: String, style: StyleBox):
	theme.set_type_variation(name, "Panel")
	theme.set_stylebox("panel", name, style)


func add_label_variation(theme: Theme, name: String, font: Font, size: int, color: Color):
	theme.set_type_variation(name, "Label")
	theme.set_font("font", name, font)
	theme.set_font_size("font_size", name, size)
	theme.set_color("font_color", name, color)
