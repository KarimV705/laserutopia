class_name DecreeBlock
extends PanelContainer
## A word of a decree or of a Roman name. Drag it into a DecreeSlot, or click
## it to drop it into the first free slot.

signal picked(block_data: Dictionary)

## A field of a decree (see DecreeBook.FIELD_KEYS); "given", "family" or "nickname".
var kind := ""
var text := ""
## False: the word is only clicked, never dragged.
var draggable := true


static func create(block_kind: String, block_text: String) -> DecreeBlock:
	var block := DecreeBlock.new()
	block.kind = block_kind
	block.text = block_text
	return block


func _ready():
	theme_type_variation = "Block_" + kind
	custom_minimum_size = Vector2(130, UiStyle.KEY_HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_DRAG if draggable else Control.CURSOR_POINTING_HAND
	tooltip_text = "Перетащите в поле или нажмите" if draggable else ""

	var label := Label.new()
	label.text = text
	label.theme_type_variation = "BlockText"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)


func data() -> Dictionary:
	return {"kind": kind, "text": text}


func _get_drag_data(_at_position):
	if not draggable:
		return null
	var preview := DecreeBlock.create(kind, text)
	preview.modulate.a = 0.85
	preview.size = size
	var holder := Control.new()
	holder.add_child(preview)
	preview.position = -size / 2
	set_drag_preview(holder)
	return data()


func _gui_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		# A press-release without dragging counts as a click.
		if not get_viewport().gui_is_dragging():
			picked.emit(data())
