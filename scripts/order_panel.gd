extends Panel

const ACTION_VERBS := {
	"Attack": "shall attack",
	"Defend": "shall defend",
	"Retreat": "shall retreat from",
}

var selected_subject := ""
var selected_action := ""
var selected_target := ""

@onready var order_label = %OrderLabel
@onready var confirm_button = %ConfirmButton
@onready var game_state_panel = get_tree().current_scene.get_node("WorldMap/UI/GameStatePanel")
@onready var blocker = get_tree().current_scene.get_node("CanvasLayer/Blocker")


func _ready():
	_setup_choice_row(%SubjectButtons, _on_subject_selected)
	_setup_choice_row(%ActionButtons, _on_action_selected)
	_setup_choice_row(%TargetButtons, _on_target_selected)

	confirm_button.pressed.connect(_on_confirm_pressed)
	%CancelButton.pressed.connect(_on_cancel_pressed)

	update_order_display()


# One choice per row: the buttons of a row share a ButtonGroup, so the
# chosen one stays highlighted. Pressing it again clears the choice.
func _setup_choice_row(row: Container, on_selected: Callable):
	var group := ButtonGroup.new()
	group.allow_unpress = true

	for button in row.get_children():
		button.toggle_mode = true
		button.button_group = group
		button.toggled.connect(func(pressed): on_selected.call(button.text if pressed else ""))


func _clear_choices():
	for row in [%SubjectButtons, %ActionButtons, %TargetButtons]:
		for button in row.get_children():
			button.set_pressed_no_signal(false)

	selected_subject = ""
	selected_action = ""
	selected_target = ""


func _on_cancel_pressed():
	get_parent().visible = false
	blocker.visible = false
	game_state_panel.visible = true


func _on_subject_selected(value: String):
	selected_subject = value
	update_order_display()


func _on_action_selected(value: String):
	selected_action = value
	update_order_display()


func _on_target_selected(value: String):
	selected_target = value
	update_order_display()


func update_order_display():
	order_label.text = compose_order_text()
	confirm_button.disabled = not is_order_complete()


func compose_order_text() -> String:
	if selected_subject == "" and selected_action == "" and selected_target == "":
		return "Choose who, what and where."

	var subject = selected_subject if selected_subject != "" else "…"
	var verb = ACTION_VERBS.get(selected_action, "shall …")
	var target = selected_target if selected_target != "" else "…"
	return "%s %s %s." % [subject, verb, target]


func is_order_complete() -> bool:
	return selected_subject != "" and selected_action != "" and selected_target != ""


func _on_confirm_pressed():
	if not is_order_complete():
		return

	if not GameState.add_order(selected_subject, selected_action, selected_target):
		return

	_clear_choices()
	update_order_display()
	game_state_panel.update_display()

	get_parent().visible = false
	blocker.visible = false
	game_state_panel.visible = true
