extends Panel

@onready var order_panel = $"../../../CanvasLayer/OrderPanel"
@onready var blocker = $"../../../CanvasLayer/Blocker"

func _ready():
	$NextTurnButton.pressed.connect(_on_next_turn_pressed)
	$OrderButton.pressed.connect(_on_order_pressed)

	update_display()

	print("GameStatePanel запущен")
	print("Текущий ход: ", GameState.current_turn)


func _on_next_turn_pressed():
	GameState.next_turn()
	update_display()


func _on_order_pressed():
	if GameState.available_orders <= 0:
		return

	order_panel.visible = true
	blocker.visible = true
	visible = false

func update_display():
	$TurnNumber.text = "TURN " + Roman.numeral(GameState.current_turn)
	$Date.text = Roman.date(GameState.current_day, GameState.current_month, GameState.current_year)
	$OrderButton.text = "ORDERS · " + Roman.numeral(GameState.available_orders)
	$OrderButton.disabled = GameState.available_orders <= 0
