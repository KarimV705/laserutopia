extends SceneTree
## Generates the Roman UI look: a seamless marble texture and res://ui/roman_theme.tres.
##
## Run from the project root in two steps (the texture must be imported before the theme can use it):
##   godot --headless --path . -s res://tools/build_roman_theme.gd -- marble
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_roman_theme.gd -- theme

const MARBLE_PATH := "res://ui/marble.png"
const THEME_PATH := "res://ui/roman_theme.tres"
const MARBLE_SIZE := 512

# Palette
const IVORY := Color("ece6d8")
const IVORY_LIGHT := Color("f5f0e6")
const STONE := Color("d6ccb6")
const VEIN := Color("8f887c")
const INK := Color("2b2118")
const BRONZE := Color("8a6a3b")
const GOLD := Color("c9a35a")
const IMPERIAL_RED := Color("7a1f1f")
const IMPERIAL_RED_LIGHT := Color("962a26")
const PARCHMENT := Color("f2e8d2")


func _initialize():
	var args := OS.get_cmdline_user_args()
	if "marble" in args:
		await build_marble()
	elif "theme" in args:
		build_theme()
	else:
		push_error("Pass -- marble or -- theme")
	quit()


func build_marble():
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.004
	noise.fractal_octaves = 6
	noise.seed = 112

	var tex := NoiseTexture2D.new()
	tex.width = MARBLE_SIZE
	tex.height = MARBLE_SIZE
	tex.seamless = true
	tex.noise = noise
	await tex.changed
	var turbulence := tex.get_image()

	var img := Image.create(MARBLE_SIZE, MARBLE_SIZE, false, Image.FORMAT_RGB8)
	for y in MARBLE_SIZE:
		for x in MARBLE_SIZE:
			var t := turbulence.get_pixel(x, y).r
			var u := float(x) / MARBLE_SIZE
			var v := float(y) / MARBLE_SIZE
			# Integer frequencies keep the veins seamless across tile edges.
			var main_vein := 1.0 - absf(sin(TAU * (1.0 * u + 1.0 * v) + t * 4.5))
			var fine_vein := 1.0 - absf(sin(TAU * (3.0 * u + 2.0 * v) + t * 7.0))
			var vein := pow(main_vein, 18.0) * 0.5 + pow(fine_vein, 40.0) * 0.3
			var base := STONE.lerp(IVORY_LIGHT, clampf(0.35 + t * 0.9, 0.0, 1.0))
			img.set_pixel(x, y, base.lerp(VEIN, vein))

	img.save_png(MARBLE_PATH)
	print("Saved ", MARBLE_PATH)


func build_theme():
	var theme := Theme.new()

	var serif := font_variation("res://ui/fonts/CormorantGaramond.ttf", 500)
	var serif_bold := font_variation("res://ui/fonts/CormorantGaramond.ttf", 700)
	var capitals := font_variation("res://ui/fonts/Cinzel.ttf", 600)
	var capitals_bold := font_variation("res://ui/fonts/Cinzel.ttf", 800)

	theme.default_font = serif
	theme.default_font_size = 20

	# Panels: marble slab by default.
	var marble := StyleBoxTexture.new()
	marble.texture = load(MARBLE_PATH)
	marble.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	marble.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	marble.set_content_margin_all(12)
	theme.set_stylebox("panel", "Panel", marble)

	# Gilded frame drawn over a marble panel (no fill).
	add_panel_variation(theme, "GildedFrame", frame_box(GOLD, 3, 2))
	# Thin bronze rule along the top edge of the bottom bar.
	var top_rule := StyleBoxFlat.new()
	top_rule.draw_center = false
	top_rule.border_width_top = 3
	top_rule.border_color = GOLD
	add_panel_variation(theme, "TopRule", top_rule)
	# Dark veil behind modal windows.
	var veil := StyleBoxFlat.new()
	veil.bg_color = Color(0.08, 0.05, 0.03, 0.72)
	add_panel_variation(theme, "Veil", veil)
	# Parchment strip for the order text.
	var parchment := flat_box(PARCHMENT, BRONZE, 1, 2)
	parchment.shadow_color = Color(0, 0, 0, 0.18)
	parchment.shadow_size = 4
	add_panel_variation(theme, "Parchment", parchment)

	# Labels
	theme.set_color("font_color", "Label", INK)
	add_label_variation(theme, "TitleLabel", capitals_bold, 34, IMPERIAL_RED)
	add_label_variation(theme, "PanelTitle", capitals_bold, 20, IMPERIAL_RED)
	add_label_variation(theme, "HeaderLabel", capitals, 15, BRONZE)
	add_label_variation(theme, "OrderText", serif_bold, 28, INK)
	add_label_variation(theme, "StatLabel", serif_bold, 21, INK)
	add_label_variation(theme, "DateLabel", serif_bold, 22, INK)
	add_label_variation(theme, "TurnLabel", capitals_bold, 18, IMPERIAL_RED)
	theme.set_type_variation("MapLabel", "Label")
	theme.set_font("font", "MapLabel", capitals_bold)
	theme.set_font_size("font_size", "MapLabel", 26)
	# Carved inscription: dark ink with a pale halo so it reads on marble.
	theme.set_color("font_color", "MapLabel", INK)
	theme.set_color("font_outline_color", "MapLabel", Color(1, 1, 1, 0.85))
	theme.set_constant("outline_size", "MapLabel", 6)

	# Separator
	var rule := StyleBoxLine.new()
	rule.color = GOLD
	rule.thickness = 2
	theme.set_stylebox("separator", "HSeparator", rule)
	theme.set_constant("separation", "HSeparator", 6)

	# Buttons: stone tiles with a bronze edge; the selected choice turns imperial red.
	theme.set_font("font", "Button", capitals)
	theme.set_font_size("font_size", "Button", 16)
	theme.set_stylebox("normal", "Button", flat_box(Color("e3dac6"), BRONZE, 2, 3))
	theme.set_stylebox("hover", "Button", flat_box(IVORY_LIGHT, GOLD, 2, 3))
	theme.set_stylebox("pressed", "Button", flat_box(IMPERIAL_RED, GOLD, 2, 3))
	theme.set_stylebox("hover_pressed", "Button", flat_box(IMPERIAL_RED_LIGHT, GOLD, 2, 3))
	theme.set_stylebox("disabled", "Button", flat_box(Color(0.83, 0.8, 0.74, 0.6), Color(0.54, 0.42, 0.23, 0.4), 2, 3))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", INK)
	theme.set_color("font_focus_color", "Button", INK)
	theme.set_color("font_pressed_color", "Button", IVORY_LIGHT)
	theme.set_color("font_hover_pressed_color", "Button", IVORY_LIGHT)
	theme.set_color("font_disabled_color", "Button", Color(0.17, 0.13, 0.09, 0.45))

	# Wax-seal button for decisive actions (sign order, end turn).
	theme.set_type_variation("SealButton", "Button")
	theme.set_font("font", "SealButton", capitals_bold)
	theme.set_font_size("font_size", "SealButton", 18)
	theme.set_stylebox("normal", "SealButton", flat_box(IMPERIAL_RED, GOLD, 3, 4))
	theme.set_stylebox("hover", "SealButton", flat_box(IMPERIAL_RED_LIGHT, GOLD, 3, 4))
	theme.set_stylebox("pressed", "SealButton", flat_box(Color("5c1616"), GOLD, 3, 4))
	theme.set_stylebox("disabled", "SealButton", flat_box(Color(0.48, 0.12, 0.12, 0.35), Color(0.79, 0.64, 0.35, 0.4), 3, 4))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(state, "SealButton", IVORY_LIGHT)
	theme.set_color("font_disabled_color", "SealButton", Color(0.96, 0.94, 0.9, 0.5))

	# Tooltip
	theme.set_stylebox("panel", "TooltipPanel", flat_box(PARCHMENT, BRONZE, 1, 2))
	theme.set_color("font_color", "TooltipLabel", INK)

	var err := ResourceSaver.save(theme, THEME_PATH)
	print("Saved ", THEME_PATH, " err=", err)


func font_variation(path: String, weight: int) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = load(path)
	var wght := TextServerManager.get_primary_interface().name_to_tag("wght")
	font.variation_opentype = {wght: weight}
	return font


func flat_box(bg: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box


func frame_box(border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	return box


func add_panel_variation(theme: Theme, name: String, box: StyleBox):
	theme.set_type_variation(name, "Panel")
	theme.set_stylebox("panel", name, box)


func add_label_variation(theme: Theme, name: String, font: Font, size: int, color: Color):
	theme.set_type_variation(name, "Label")
	theme.set_font("font", name, font)
	theme.set_font_size("font_size", name, size)
	theme.set_color("font_color", name, color)
