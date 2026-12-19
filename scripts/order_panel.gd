extends ModalPanel
## Decree constructor: drag coloured blocks (who / what / where) into three
## fields in any order, then issue the decree for one energy. Targets are the
## Roman provinces of Africa and the African lands bordering them.

const BLOCKS := {
	"subject": ["Легион I", "Легион II", "Легион III", "Легион IV", "Легион V"],
	"action": ["Атаковать", "Оборонять", "Отступить"],
}
const KINDS := ["subject", "action", "target"]

@onready var slots: Array[DecreeSlot] = [%Slot1, %Slot2, %Slot3]
@onready var phrase_label: Label = %PhraseLabel
@onready var confirm_button: Button = %ConfirmButton
@onready var hint_label: Label = %HintLabel


func _ready():
	super()
	for kind in BLOCKS:
		for text in BLOCKS[kind]:
			_add_block(kind, text)
	_build_targets()

	for slot in slots:
		slot.changed.connect(_on_slot_changed)

	confirm_button.pressed.connect(_on_confirm_pressed)
	GameState.energy_changed.connect(update_order_display)
	opened.connect(_build_targets)
	opened.connect(update_order_display)
	update_order_display()


func arrange(tall: bool, room: Vector2):
	set_card_size(Vector2(minf(room.x, 560), minf(room.y, 740)) if tall else Vector2(860, 570))
	var side := 16.0 if tall else 110.0
	ScreenLayout.put($Card/Title, [0, 16], [0, 40], [1, -16], [0, 80 if tall else 68])
	$Card/Title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if tall else TextServer.AUTOWRAP_OFF
	ScreenLayout.put($Card/Slots, [0, side], [0, 88 if tall else 82], [1, -side], [0, 144 if tall else 138])
	$Card/Slots.add_theme_constant_override("separation", 8 if tall else 20)
	ScreenLayout.put($Card/PhraseBar, [0, 16 if tall else 80], [0, 152], [1, -16 if tall else -80], [0, 194])
	# Wide: three columns side by side. Tall: who, what and where in rows.
	$Card/Columns.vertical = tall
	$Card/Columns.alignment = BoxContainer.ALIGNMENT_BEGIN if tall else BoxContainer.ALIGNMENT_CENTER
	$Card/Columns.add_theme_constant_override("separation", 12 if tall else 24)
	ScreenLayout.put($Card/Columns, [0, 16 if tall else 48], [0, 206], [1, -16 if tall else -48], [1, -106])
	%SubjectBlocks.columns = 3 if tall else 1
	%ActionBlocks.columns = 3 if tall else 1
	$Card/Columns/Subject.custom_minimum_size.x = 0 if tall else 138
	$Card/Columns/Action.custom_minimum_size.x = 0 if tall else 138
	$Card/Columns/Target.size_flags_vertical = SIZE_EXPAND_FILL
	$Card/Columns/Target/TargetScroll.custom_minimum_size = Vector2(0, 86) if tall else Vector2(440, 86)
	$Card/Columns/Target/TargetScroll.size_flags_vertical = SIZE_EXPAND_FILL
	ScreenLayout.put(confirm_button, [0.5, -100], [1, -98], [0.5, 100], [1, -58])
	ScreenLayout.put(hint_label, [0, 3], [1, -41], [1, -3], [1, -3])


func _add_block(kind: String, text: String):
	var column: Container = get_node("%" + kind.capitalize() + "Blocks")
	var block := DecreeBlock.create(kind, text)
	block.picked.connect(_on_block_picked)
	column.add_child(block)


func _build_targets():
	var column: Container = %TargetBlocks
	if column.get_child_count() > 0 or GameState.regions.is_empty():
		return
	var roman: Array[String] = []
	var frontier: Array[String] = []
	var by_node := {}
	for region in GameState.regions:
		by_node[String(region.name)] = region
	for region in GameState.regions:
		if region.is_roman() and region.playable:
			roman.append(region.region_name)
			for neighbour in region.neighbours:
				var other = by_node.get(neighbour)
				if other and other.playable and not other.is_roman() and not frontier.has(other.region_name):
					frontier.append(other.region_name)
	frontier.sort()
	for text in roman + frontier:
		_add_block("target", text)


func _on_block_picked(data: Dictionary):
	for slot in slots:
		if slot.is_empty():
			slot.set_block(data)
			return
	# All fields are taken: replace the last one.
	slots[-1].set_block(data)


func _on_slot_changed():
	update_order_display()


func placed() -> Dictionary:
	var by_kind := {}
	for slot in slots:
		if not slot.is_empty():
			by_kind[slot.block_data["kind"]] = slot.block_data["text"]
	return by_kind


func is_order_complete() -> bool:
	var by_kind := placed()
	for kind in KINDS:
		if not by_kind.has(kind):
			return false
	return true


func compose_order_text() -> String:
	var words: Array[String] = []
	for slot in slots:
		words.append(slot.block_data["text"] if not slot.is_empty() else "…")
	if words.all(func(w): return w == "…"):
		return "Перетащите блоки в поля указа"
	return " — ".join(words)


func update_order_display():
	phrase_label.text = compose_order_text()
	var complete := is_order_complete()
	var has_energy := GameState.energy > 0
	confirm_button.disabled = not (complete and has_energy)

	if not has_energy:
		hint_label.text = "> Энергия на этот ход исчерпана"
	elif not complete and placed().size() == 3:
		hint_label.text = "> Нужен один блок каждого цвета: кто, что и где"
	else:
		hint_label.text = "> Издание указа стоит 1 энергию ■"


func _on_confirm_pressed():
	if not is_order_complete():
		return

	var by_kind := placed()
	if not GameState.add_order(by_kind["subject"], by_kind["action"], by_kind["target"]):
		return

	Sfx.play("stamp")
	for slot in slots:
		slot.clear(false)
	update_order_display()
	close()
