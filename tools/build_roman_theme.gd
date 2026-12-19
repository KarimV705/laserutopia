extends SceneTree
## Generates res://ui/roman_theme.tres: the look of the "imperial terminal", a
## Windows 95/98 desktop on which Caesar watches the war and reads the reports.
##
## Every value comes from the design code, UiStyle (scripts/ui_style.gd); the
## rules are written up in md/Дизайн-код.md. Windows and keys are grey-lavender
## chrome with two-ring bevels: raised for what can be pressed, sunken for
## fields and screens, pressed keys sink. Screens are lapis. No textures, no
## gloss. One type family (IBM Plex: Mono for the machine, Sans for prose) and
## Forum for inscriptions: names of provinces and people.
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

	var sans := font_variation("res://ui/fonts/IBMPlexSans.ttf", 400)
	var sans_medium := font_variation("res://ui/fonts/IBMPlexSans.ttf", 500)
	var sans_bold := font_variation("res://ui/fonts/IBMPlexSans.ttf", 600)
	var mono := font_variation("res://ui/fonts/IBMPlexMono-Regular.ttf", 0)
	var mono_bold := font_variation("res://ui/fonts/IBMPlexMono-SemiBold.ttf", 0)
	var inscription := font_variation("res://ui/fonts/Forum-Regular.ttf", 0, 0.35)
	var icons := font_variation("res://ui/fonts/NotoSansSymbols2-Regular.ttf", 0)

	theme.default_font = sans
	theme.default_font_size = UiStyle.TEXT_M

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
	chip.content_margin_top = UiStyle.BEVEL
	chip.content_margin_bottom = UiStyle.BEVEL
	add_panel_variation(theme, "Lcd", chip)
	add_panel_variation(theme, "Well", StyleBoxEmpty.new())
	add_panel_variation(theme, "Tray", StyleBoxEmpty.new())
	for kind in UiStyle.BLOCK_COLORS:
		add_panel_variation(theme, "Block_" + kind, bevel(UiStyle.BLOCK_COLORS[kind], RAISED))

	# --- labels -----------------------------------------------------------
	theme.set_color("font_color", "Label", INK)
	theme.set_constant("line_spacing", "Label", 2)
	# Inscriptions: names of provinces and people, the only place for Forum.
	add_label_variation(theme, "TitleLabel", inscription, 30, INK)
	add_label_variation(theme, "PanelTitle", inscription, UiStyle.TEXT_XL, INK)
	# Prose: what officials say, explanations.
	add_label_variation(theme, "BodyText", sans, 17, INK)
	add_label_variation(theme, "OrderText", sans_bold, 22, INK)
	# Captions next to values, column heads.
	add_label_variation(theme, "SmallText", sans, UiStyle.TEXT_S, MUTED)
	add_label_variation(theme, "HeaderLabel", sans_medium, UiStyle.TEXT_S, MUTED)
	add_label_variation(theme, "RowNote", sans, UiStyle.TEXT_S, MUTED)
	# The machine: values, dates, read-outs.
	add_label_variation(theme, "StatLabel", mono_bold, UiStyle.TEXT_M, INK)
	add_label_variation(theme, "ResourceValue", mono_bold, UiStyle.TEXT_M, INK)
	add_label_variation(theme, "DateLabel", mono, 13, INK)
	add_label_variation(theme, "TurnLabel", mono_bold, 13, INK)
	theme.set_constant("line_spacing", "DateLabel", 0)
	theme.set_constant("line_spacing", "TurnLabel", 0)
	add_label_variation(theme, "IconLabel", icons, 18, INK)
	add_label_variation(theme, "DeltaUp", icons, 11, GROWTH)
	add_label_variation(theme, "DeltaDown", icons, 11, ROSE_DEEP)
	add_label_variation(theme, "DeltaFlat", mono, UiStyle.TEXT_XS, SHADOW)
	add_label_variation(theme, "EnergyToken", icons, 15, INK)
	add_label_variation(theme, "WinTitle", mono_bold, 13, UiStyle.TITLE_TEXT)
	add_label_variation(theme, "PhraseText", mono_bold, 17, WHITE)
	add_label_variation(theme, "BlockText", mono_bold, UiStyle.TEXT_S, WHITE)
	add_label_variation(theme, "SlotNumber", mono_bold, 20, LINE)
	add_label_variation(theme, "TerminalTitle", mono_bold, 17, WHITE)
	add_label_variation(theme, "TerminalText", mono, 15, Color("e6e3f2"))
	add_label_variation(theme, "TerminalSmall", mono, 13, MAUVE)
	add_label_variation(theme, "TerminalAlert", mono_bold, UiStyle.TEXT_S, ROSE)
	add_label_variation(theme, "LcdText", mono_bold, UiStyle.TEXT_S, MAUVE)
	# Plex carries generous line gaps; wrapped text sits closer, at about 1.45.
	for name in ["BodyText", "TerminalText", "SmallText", "RowNote"]:
		theme.set_constant("line_spacing", name, -8)
	var lcd := bevel(INK, SUNKEN)
	lcd.content_margin_left = 10
	lcd.content_margin_right = 10
	lcd.content_margin_top = 3
	lcd.content_margin_bottom = 3
	theme.set_stylebox("normal", "LcdText", lcd)
	# Status line at the foot of a window: a sunken field, as in Windows 95.
	add_label_variation(theme, "StatusText", mono, 13, MUTED)
	var status := bevel(FACE, SUNKEN)
	status.content_margin_left = UiStyle.SPACE_M
	status.content_margin_top = 5
	status.content_margin_bottom = 5
	theme.set_stylebox("normal", "StatusText", status)
	# Map labels in the 2D preview of the scene (the game draws its own in 3D).
	theme.set_type_variation("MapLabel", "Label")
	theme.set_font("font", "MapLabel", mono_bold)
	theme.set_font_size("font_size", "MapLabel", 20)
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
	theme.set_font("font", "Button", mono_bold)
	theme.set_font_size("font_size", "Button", UiStyle.TEXT_S)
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
	theme.set_font_size("font_size", "AuditButton", UiStyle.TEXT_L)
	theme.set_stylebox("normal", "AuditButton", key(FACE, RAISED, true))
	theme.set_stylebox("hover", "AuditButton", key(FACE_LIGHT, RAISED, true))
	theme.set_stylebox("pressed", "AuditButton", key(FACE, PRESSED, true))
	theme.set_stylebox("hover_pressed", "AuditButton", key(FACE_LIGHT, PRESSED, true))
	theme.set_stylebox("disabled", "AuditButton", key(FACE, RAISED, true))
	theme.set_type_variation("EndTurnButton", "SealButton")
	theme.set_font_size("font_size", "EndTurnButton", 18)

	# Tabs on top of the resource strip (Указ, Донесения): open at the bottom,
	# so each tab joins the strip under it, as in a Windows 95 property sheet.
	theme.set_type_variation("TabButton", "Button")
	theme.set_font_size("font_size", "TabButton", UiStyle.TEXT_M)
	theme.set_stylebox("normal", "TabButton", tab(FACE, RAISED))
	theme.set_stylebox("hover", "TabButton", tab(FACE_LIGHT, RAISED))
	theme.set_stylebox("pressed", "TabButton", tab(FACE, PRESSED))
	theme.set_stylebox("hover_pressed", "TabButton", tab(FACE_LIGHT, PRESSED))
	theme.set_stylebox("disabled", "TabButton", tab(FACE, RAISED))

	# Icon key: player controls.
	theme.set_type_variation("IconButton", "Button")
	theme.set_font("font", "IconButton", icons)
	theme.set_font_size("font_size", "IconButton", 15)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var icon_key := theme.get_stylebox(state, "Button").duplicate() as StyleBox
		icon_key.set_content_margin_all(0)
		theme.set_stylebox(state, "IconButton", icon_key)

	# Close key in a title bar: a small grey key with a lapis cross.
	theme.set_type_variation("WinClose", "Button")
	theme.set_font("font", "WinClose", mono_bold)
	theme.set_font_size("font_size", "WinClose", 14)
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
	theme.set_font("font", "TooltipLabel", sans)
	theme.set_font_size("font_size", "TooltipLabel", UiStyle.TEXT_S)

	var err := ResourceSaver.save(theme, THEME_PATH)
	print("Saved ", THEME_PATH, " err=", err)


func flat(bg: Color) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.anti_aliasing = false
	b.set_content_margin_all(UiStyle.SPACE_S)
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


## weight: value of the variable "wght" axis, or 0 for static fonts.
## Symbols fonts are attached as fallbacks so icons render without relying on system fonts.
func font_variation(path: String, weight: int, embolden := 0.0) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = load(path)
	if weight > 0:
		var wght := TextServerManager.get_primary_interface().name_to_tag("wght")
		font.variation_opentype = {wght: weight}
	font.variation_embolden = embolden
	font.fallbacks = [load("res://ui/fonts/NotoSansSymbols2-Regular.ttf"), load("res://ui/fonts/NotoSansSymbols.ttf")]
	return font


func add_panel_variation(theme: Theme, name: String, style: StyleBox):
	theme.set_type_variation(name, "Panel")
	theme.set_stylebox("panel", name, style)


func add_label_variation(theme: Theme, name: String, font: Font, size: int, color: Color):
	theme.set_type_variation(name, "Label")
	theme.set_font("font", name, font)
	theme.set_font_size("font_size", name, size)
	theme.set_color("font_color", name, color)
