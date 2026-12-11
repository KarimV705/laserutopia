extends Panel

var selected_subject := ""
var selected_action := ""
var selected_target := ""

@onready var order_label = $OrderLabel
@onready var game_state_panel = get_tree().current_scene.get_node("WorldMap/UI/GameStatePanel")
@onready var blocker = get_tree().current_scene.get_node("CanvasLayer/Blocker")


func _ready():
	for button in $SubjectButtons.get_children():
		button.pressed.connect(_on_subject_selected.bind(button))

	for button in $ActionButtons.get_children():
		button.pressed.connect(_on_action_selected.bind(button))

	for button in $TargetButtons.get_children():
		button.pressed.connect(_on_target_selected.bind(button))

	$ConfirmButton.pressed.connect(_on_confirm_pressed)
	$CancelButton.pressed.connect(_on_cancel_pressed)

	update_order_display()


func _on_cancel_pressed():
	get_parent().visible = false
	blocker.visible = false
	game_state_panel.visible = true


func _on_subject_selected(button):
	selected_subject = button.text
	update_order_display()


func _on_action_selected(button):
	selected_action = button.text
	update_order_display()


func _on_target_selected(button):
	selected_target = button.text
	update_order_display()


func update_order_display():
	order_label.text = "[ " + selected_subject + " ] [ " + selected_action + " ] [ " + selected_target + " ]"
	$ConfirmButton.disabled = not is_order_complete()


func is_order_complete() -> bool:
	return selected_subject != "" and selected_action != "" and selected_target != ""


func _on_confirm_pressed():
	if not is_order_complete():
		return

	if not GameState.add_order(selected_subject, selected_action, selected_target):
		return

	selected_subject = ""
	selected_action = ""
	selected_target = ""
	update_order_display()
	game_state_panel.update_display()

	get_parent().visible = false
	blocker.visible = false
	game_state_panel.visible = true
