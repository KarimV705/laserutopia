extends ModalPanel
## Audit: pick an official to summon (costs one energy), the window turns
## to the audience: portrait, name, post and topics to talk about.

## Speed of the answers typed on the screen, characters per second.
const TYPE_SPEED := 70.0
## One tick of sound for so many characters.
const TICK_EVERY := 4
## How long the bust takes to gather on the screen.
const GATHER_TIME := 0.9
const PORTRAIT_SHADER := preload("res://shaders/portrait.gdshader")

@onready var choose_page: Control = %ChoosePage
@onready var audience_page: Control = %AudiencePage
@onready var officials_list: VBoxContainer = %OfficialsList
@onready var choose_hint: Label = %ChooseHint
@onready var portrait_image: TextureRect = %PortraitImage
@onready var official_name: Label = %OfficialName
@onready var official_post: Label = %OfficialPost
@onready var topics_list: VBoxContainer = %TopicsList
@onready var answer_label: Label = %AnswerLabel

var _official_buttons: Array[Button] = []
var _posts: Array[Label] = []
var _typing: Tween


func _ready():
	super()
	for official in GameState.OFFICIALS:
		# A row of the staff register: the bust and the name on the left, the post
		# on the right.
		var button := Button.new()
		button.text = official["name"]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(0, 100)
		button.icon = load(official["portrait"])
		button.add_theme_constant_override("h_separation", UiStyle.SPACE_L)
		var post := Label.new()
		post.text = official["post"]
		post.theme_type_variation = "RowNote"
		post.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		post.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		post.mouse_filter = Control.MOUSE_FILTER_IGNORE
		post.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		button.add_child(post)
		_posts.append(post)
		button.pressed.connect(_summon.bind(official))
		officials_list.add_child(button)
		_official_buttons.append(button)

	portrait_image.material = ShaderMaterial.new()
	portrait_image.material.shader = PORTRAIT_SHADER
	portrait_image.material.set_shader_parameter("screen_color", UiStyle.INK)

	opened.connect(_show_choose_page)
	GameState.energy_changed.connect(_update_choose_state)


func arrange(tall: bool, room: Vector2):
	set_card_size(Vector2(minf(room.x, 560), 540) if tall else Vector2(680, 500))
	ScreenLayout.put($Card/ChoosePage/Subtitle, [0, 24], [0, 44], [1, -24], [0, 72])
	ScreenLayout.put(officials_list, [0, 24], [0, 92], [1, -24], [0, 420])
	ScreenLayout.put(choose_hint, [0, 3], [1, -41], [1, -3], [1, -3])
	for i in _posts.size():
		# The post stands at the right end of the row, or under the name.
		var official: Dictionary = GameState.OFFICIALS[i]
		var button := _official_buttons[i]
		button.text = official["name"] + ("\n " if tall else "")
		var left := 14.0 + button.icon.get_width() + UiStyle.SPACE_L
		_posts[i].horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if tall else HORIZONTAL_ALIGNMENT_RIGHT
		ScreenLayout.put(_posts[i], [0, left if tall else 0.0], [0.5, 2] if tall else [0, 0], [1, -14], [0.5, 22] if tall else [1, 0])

	# In a tall window the name takes two lines and the answer goes under the bust.
	ScreenLayout.put(official_name, [0, 194], [0, 46], [1, -24], [0, 118 if tall else 86])
	official_name.autowrap_mode = TextServer.AUTOWRAP_WORD if tall else TextServer.AUTOWRAP_OFF
	ScreenLayout.put(official_post, [0, 194], [0, 124 if tall else 92], [1, -20], [0, 168 if tall else 114])
	official_post.autowrap_mode = TextServer.AUTOWRAP_WORD if tall else TextServer.AUTOWRAP_OFF
	ScreenLayout.put(answer_label, [0, 24 if tall else 194], [0, 232 if tall else 130], [1, -24], [0, 328 if tall else 226])
	ScreenLayout.put($Card/AudiencePage/TopicsCaption, [0, 24], [0, 344 if tall else 244], [1, -24], [0, 366 if tall else 266])
	ScreenLayout.put(topics_list, [0, 24], [0, 372 if tall else 274], [1, -24], [1, -20])


func _show_choose_page():
	choose_page.visible = true
	audience_page.visible = false
	_update_choose_state()


func _update_choose_state():
	var has_energy := GameState.energy > 0
	for button in _official_buttons:
		button.disabled = not has_energy
	choose_hint.text = "> Вызов на аудит стоит 1 энергию ■" if has_energy else "> Энергия на этот ход исчерпана"


func _summon(official: Dictionary):
	if not GameState.spend_energy():
		return
	GameState.log_audit(official["name"])

	portrait_image.texture = load(official["portrait"])
	portrait_image.material.set_shader_parameter("gathered", 0.0)
	official_name.text = official["name"]
	official_post.text = official["post"]
	_say("%s входит и почтительно склоняет голову." % official["name"].get_slice(" ", 0))

	for child in topics_list.get_children():
		topics_list.remove_child(child)
		child.queue_free()
	for topic in official["topics"]:
		var button := Button.new()
		button.text = topic["q"]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(0, 40)
		button.pressed.connect(func(): _say("— " + topic["a"]))
		topics_list.add_child(button)

	choose_page.visible = false
	audience_page.visible = true
	create_tween().tween_property(portrait_image.material, "shader_parameter/gathered", 1.0, GATHER_TIME)


## Types the line out, character by character.
func _say(line: String):
	if _typing:
		_typing.kill()
	answer_label.text = line
	answer_label.visible_characters = 0
	_typing = create_tween()
	_typing.tween_method(_type, 0, line.length(), line.length() / TYPE_SPEED)


func _type(count: int):
	if count / TICK_EVERY > answer_label.visible_characters / TICK_EVERY:
		Sfx.play("type")
	answer_label.visible_characters = count
