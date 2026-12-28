extends ModalPanel
## Audit: the register of the officials with their photos; summoning one costs an
## energy. Then the audience: the official before his place (AudienceScene), what
## he says under it, and the questions Caesar may ask (Officials).

## Speed of the answers typed on the screen, characters per second.
const TYPE_SPEED := 70.0
## One tick of sound for so many characters.
const TICK_EVERY := 4

var _choose := Control.new()
var _audience := Control.new()
var _title := Label.new()
var _register := GridContainer.new()
var _hint := Label.new()
var _scene := AudienceScene.new()
var _frame := Panel.new()
var _name := Label.new()
var _post := Label.new()
var _speech := Panel.new()
var _answer := Label.new()
var _scroll := ScrollContainer.new()
var _topics := VBoxContainer.new()
var _back := Button.new()

var _official := {}
var _typing: Tween


func _ready():
	super()
	for page in [_choose, _audience]:
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.add_child(page)
	card.move_child(card.get_node("CloseButton"), -1)

	_label(_title, _choose, "Кого вызвать на аудит?", "BodyText")
	_register.add_theme_constant_override("h_separation", UiStyle.SPACE_M)
	_register.add_theme_constant_override("v_separation", UiStyle.SPACE_M)
	_choose.add_child(_register)
	for official in Officials.LIST:
		_register.add_child(_entry(official))
	_label(_hint, _choose, "", "StatusText")

	_frame.theme_type_variation = "Parchment"
	_audience.add_child(_frame)
	_frame.add_child(_scene)
	ScreenLayout.put(_scene, [0, 2], [0, 2], [1, -2], [1, -2])
	_label(_name, _audience, "", "PanelTitle")
	_label(_post, _audience, "", "SmallText")
	_post.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.theme_type_variation = "DecreeSlot"
	_audience.add_child(_speech)
	_label(_answer, _speech, "", "BodyText")
	_answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ScreenLayout.put(_answer, [0, 14], [0, 7], [1, -14], [1, -7])
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_audience.add_child(_scroll)
	_topics.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_topics.add_theme_constant_override("separation", UiStyle.SPACE_S)
	_scroll.add_child(_topics)
	_back.text = "◄ К списку"
	_back.pressed.connect(_show_register)
	_audience.add_child(_back)

	opened.connect(_show_register)
	GameState.energy_changed.connect(_update_register)


func _label(label: Label, parent: Control, text: String, variation: String):
	label.text = text
	label.theme_type_variation = variation
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)


## A card of the register: the photo, the name and what he answers for.
func _entry(official: Dictionary) -> Button:
	var button := Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.tooltip_text = official["post"]
	button.pressed.connect(_summon.bind(official))
	var photo := TextureRect.new()
	photo.texture = Officials.photo(official["id"])
	photo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	photo.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(photo)
	ScreenLayout.put(photo, [0, 0], [0, 12], [1, 0], [0, 96])
	var name_label := Label.new()
	_label(name_label, button, official["name"], "BodyText")
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ScreenLayout.put(name_label, [0, 0], [0, 104], [1, 0], [0, 122])
	var post := Label.new()
	_label(post, button, official["post"], "SmallText")
	post.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	post.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ScreenLayout.put(post, [0, 8], [0, 124], [1, -8], [1, -6])
	return button


func arrange(tall: bool, room: Vector2):
	set_card_size(Vector2(minf(room.x, 560), minf(room.y, 780)) if tall else Vector2(860, minf(room.y, 576)))
	ScreenLayout.put(_title, [0, 20], [0, 44], [1, -20], [0, 62])
	_register.columns = 2 if tall else 4
	ScreenLayout.put(_register, [0, 16], [0, 72], [1, -16], [1, -52])
	ScreenLayout.put(_hint, [0, 3], [1, -41], [1, -3], [1, -3])
	# A tall window gives the post up for the whole picture.
	_post.visible = not tall
	if tall:
		ScreenLayout.put(_frame, [0, 16], [0, 42], [1, -16], [0, 430])
		ScreenLayout.put(_name, [0, 18], [0, 434], [1, -150], [0, 468])
		ScreenLayout.put(_speech, [0, 16], [0, 474], [1, -16], [0, 598])
		ScreenLayout.put(_scroll, [0, 16], [0, 606], [1, -16], [1, -12])
		ScreenLayout.put(_back, [1, -136], [0, 436], [1, -16], [0, 468])
	else:
		ScreenLayout.put(_frame, [0, 16], [0, 42], [0, 532], [0, 430])
		ScreenLayout.put(_speech, [0, 16], [0, 438], [0, 532], [1, -16])
		ScreenLayout.put(_name, [0, 546], [0, 42], [1, -16], [0, 78])
		ScreenLayout.put(_post, [0, 546], [0, 80], [1, -16], [0, 120])
		ScreenLayout.put(_scroll, [0, 546], [0, 128], [1, -16], [1, -62])
		ScreenLayout.put(_back, [0, 546], [1, -54], [1, -16], [1, -16])


func _show_register():
	if _typing:
		_typing.kill()
	_choose.visible = true
	_audience.visible = false
	_update_register()


func _update_register():
	var has_energy := GameState.energy > 0
	for button in _register.get_children():
		button.disabled = not has_energy
		button.get_child(0).modulate.a = 1.0 if has_energy else 0.5
	_hint.text = "> Вызов на аудит стоит 1 энергию ■" if has_energy else "> Энергия на этот ход исчерпана"


func _summon(official: Dictionary):
	if not GameState.spend_energy():
		return
	GameState.log_audit(official["name"])
	_official = official
	_name.text = official["name"]
	_post.text = official["post"]
	for child in _topics.get_children():
		_topics.remove_child(child)
		child.queue_free()
	for topic in Officials.topics(official["id"], GameState):
		var button := Button.new()
		button.text = topic["q"]
		button.theme_type_variation = "InkButton"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.pressed.connect(_ask.bind(topic, button))
		_topics.add_child(button)
	_scroll.scroll_vertical = 0
	_choose.visible = false
	_audience.visible = true
	_scene.show_face(official["id"], official["scene"])
	_say(official["hello"])


## The answer may come with another face and in another place.
func _ask(topic: Dictionary, button: Button):
	GameState.log_question(topic["q"], topic["a"])
	button.add_theme_color_override("font_color", UiStyle.MUTED)
	_scene.show_face(_official["id"] if topic["face"] == "*" else topic["face"],
			_official["scene"] if topic["scene"] == "" else topic["scene"])
	_say(topic["a"])


## Types the line out, character by character.
func _say(line: String):
	if _typing:
		_typing.kill()
	_answer.text = line
	_answer.visible_characters = 0
	_typing = create_tween()
	_typing.tween_method(_type, 0, line.length(), line.length() / TYPE_SPEED)
	_typing.tween_callback(func(): _scene.nod = false)


func _type(count: int):
	if count / TICK_EVERY > _answer.visible_characters / TICK_EVERY:
		Sfx.play("type")
		_scene.nod = not _scene.nod
	_answer.visible_characters = count
