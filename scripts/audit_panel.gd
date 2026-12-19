extends ModalPanel
## Audit: pick an official to summon (costs one energy), the window turns
## to the audience: portrait, name, post and topics to talk about.

## Speed of the answers typed on the screen, characters per second.
const TYPE_SPEED := 70.0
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
		post.offset_right = -14
		button.add_child(post)
		button.pressed.connect(_summon.bind(official))
		officials_list.add_child(button)
		_official_buttons.append(button)

	portrait_image.material = ShaderMaterial.new()
	portrait_image.material.shader = PORTRAIT_SHADER
	portrait_image.material.set_shader_parameter("screen_color", UiStyle.INK)

	opened.connect(_show_choose_page)
	GameState.energy_changed.connect(_update_choose_state)


func _show_choose_page():
	choose_page.visible = true
	audience_page.visible = false
	card.scale = Vector2.ONE * fit_scale()
	_update_choose_state()


func _update_choose_state():
	var has_energy := GameState.energy > 0
	for button in _official_buttons:
		button.disabled = not has_energy
	choose_hint.text = "> Вызов на аудит стоит 1 энергию ■" if has_energy else "> Энергия на этот ход исчерпана"


func _summon(official: Dictionary):
	if not GameState.spend_energy():
		return

	portrait_image.texture = load(official["portrait"])
	portrait_image.material.set_shader_parameter("gathered", 0.0)
	official_name.text = official["name"]
	official_post.text = official["post"]
	_say("%s входит и почтительно склоняет голову." % official["name"].get_slice(" ", 0))

	for child in topics_list.get_children():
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
	_typing.tween_property(answer_label, "visible_characters", line.length(), line.length() / TYPE_SPEED)
