extends ModalPanel
## Menu of the game: the first window after the start, later opened with the
## Меню key or Esc. Closing it goes back to the game. Holds the credits.

signal new_game

const CREDITS := [
	["Игра", "KarimV705, Eventurum"],
	["Шрифт", "PxPlus IBM VGA 8x16, автор VileR\nint10h.org, лицензия CC BY-SA 4.0"],
	["Портреты", "Музей Метрополитен, Нью-Йорк, CC0"],
	["Карта", "Natural Earth, общественное достояние"],
	["Движок", "Godot Engine, лицензия MIT\ngodotengine.org/license"],
]

@onready var start_page: VBoxContainer = %StartPage
@onready var credits_page: VBoxContainer = %CreditsPage
@onready var play_button: Button = %PlayButton
@onready var new_button: Button = %NewButton
@onready var quit_button: Button = %QuitButton
@onready var sound_slider: HSlider = %SoundSlider

var _playing := false


func _ready():
	super()
	play_button.pressed.connect(close)
	new_button.pressed.connect(_on_new_pressed)
	%CreditsButton.pressed.connect(_show_page.bind(credits_page))
	%BackButton.pressed.connect(_show_page.bind(start_page))
	quit_button.pressed.connect(func(): get_tree().quit())
	quit_button.visible = not OS.has_feature("web")
	sound_slider.value = Sfx.volume
	sound_slider.value_changed.connect(func(value): Sfx.volume = value)
	sound_slider.drag_ended.connect(func(_changed):
		Sfx.save_volume()
		Sfx.play("select"))
	for entry in CREDITS:
		var caption := _add_credit(entry[0], "SmallText")
		caption.custom_minimum_size.y = 24
		caption.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_add_credit(entry[1], "BodyText")
	opened.connect(_on_opened)
	closed.connect(func(): _playing = true)


func _add_credit(text: String, variation: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	%CreditsList.add_child(label)
	return label


func _on_opened():
	%Subtitle.text = GameState.with_name("{name}")
	play_button.text = "Продолжить" if _playing else "Начать игру"
	new_button.text = "Новая игра"
	new_button.visible = _playing
	_show_page(start_page)


func _show_page(page: Control):
	start_page.visible = page == start_page
	credits_page.visible = page == credits_page
	_fit()


## Asks once more: the current game is lost.
func _on_new_pressed():
	if new_button.text == "Новая игра":
		new_button.text = "Начать заново? Игра пропадёт"
		return
	GameState.new_game()
	new_game.emit()
	close()


func arrange(_tall: bool, room: Vector2):
	var height := 476 if credits_page.visible else (460 if quit_button.visible else 404)
	set_card_size(Vector2(minf(room.x, 480), height))


func _unhandled_input(event):
	if not visible and event.is_action_pressed("ui_cancel"):
		# Esc closes another window first.
		var blocker := get_parent().get_node_or_null("Blocker")
		if blocker == null or not blocker.visible:
			open()
			get_viewport().set_input_as_handled()
		return
	super(event)
