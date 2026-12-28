class_name ChangeRow
extends HFlowContainer
## What has become of the resources, to be read at a glance: a tile for each,
## with its icon twice as large as in the console and the change in big figures,
## green for a gain and rose for a loss.

const ICON := 24.0


func _init(change: Dictionary):
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_constant_override("h_separation", UiStyle.SPACE_S)
	add_theme_constant_override("v_separation", UiStyle.SPACE_S)
	for info in GameState.RESOURCES:
		var value := int(change.get(info["id"], 0))
		if value != 0:
			add_child(_tile(info["id"], value))


func _tile(id: String, value: int) -> Control:
	var ink := UiStyle.GROWTH if value > 0 else UiStyle.ROSE_DEEP
	var tile := PanelContainer.new()
	tile.mouse_filter = MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = UiStyle.PAPER.lerp(ink, 0.12)
	box.border_color = ink
	box.set_border_width_all(2)
	box.anti_aliasing = false
	box.content_margin_left = UiStyle.SPACE_S
	box.content_margin_right = UiStyle.SPACE_S
	tile.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiStyle.SPACE_S)
	tile.add_child(row)
	var icon := TextureRect.new()
	icon.texture = PixelIcons.texture(id, UiStyle.INK)
	icon.texture_filter = TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(ICON, ICON)
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var label := Label.new()
	label.text = ("+" if value > 0 else "−") + str(absi(value))
	label.theme_type_variation = "PanelTitle"
	label.add_theme_color_override("font_color", ink)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(label)
	return tile
