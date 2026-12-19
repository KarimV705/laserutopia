class_name DecreeSlot
extends Panel
## One of the three fields of the decree constructor. Accepts any DecreeBlock;
## blocks may go in any order. Click a filled slot to empty it.

signal changed

@export var number := 1

var block_data: Dictionary = {}

var _number_label: Label
var _block: DecreeBlock


func _ready():
	theme_type_variation = "DecreeSlot"
	custom_minimum_size = Vector2(136, 56)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP

	_number_label = Label.new()
	_number_label.text = str(number)
	_number_label.theme_type_variation = "SlotNumber"
	_number_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_number_label)


func is_empty() -> bool:
	return block_data.is_empty()


func set_block(data: Dictionary):
	clear(false)
	Sfx.play("place")
	block_data = data
	_block = DecreeBlock.create(data["kind"], data["text"])
	_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_block.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_block.offset_left = 6
	_block.offset_top = 6
	_block.offset_right = -6
	_block.offset_bottom = -6
	add_child(_block)
	_number_label.visible = false
	changed.emit()


func clear(notify := true):
	if _block:
		_block.queue_free()
		_block = null
	block_data = {}
	_number_label.visible = true
	if notify:
		changed.emit()


func _can_drop_data(_at_position, data) -> bool:
	var ok: bool = data is Dictionary and data.has("kind")
	theme_type_variation = "DecreeSlotActive" if ok else "DecreeSlot"
	return ok


func _drop_data(_at_position, data):
	theme_type_variation = "DecreeSlot"
	set_block(data)


func _notification(what):
	if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_DRAG_END:
		theme_type_variation = "DecreeSlot"


func _gui_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not is_empty():
		clear()
