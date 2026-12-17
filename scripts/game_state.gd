extends Node

signal turn_advanced

var current_turn: int = 1

var current_day: int = 15
var current_month: int = 3
var current_year: int = 112

var treasury: int = 1000
var political_support: int = 70

const ORDERS_PER_TURN: int = 5

var available_orders: int = ORDERS_PER_TURN
var pending_orders: Array[Dictionary] = []

func add_order(subject: String, action: String, target: String) -> bool:
	if available_orders <= 0:
		return false

	if subject.is_empty() or action.is_empty() or target.is_empty():
		return false

	pending_orders.append({
		"subject": subject,
		"action": action,
		"target": target
	})
	available_orders -= 1
	return true

func process_pending_orders():
	for order in pending_orders:
		print("ОБРАБОТКА ПРИКАЗА: ", order["subject"], " / ", order["action"], " / ", order["target"])

	pending_orders.clear()

func next_turn():
	process_pending_orders()
	available_orders = ORDERS_PER_TURN

	current_turn += 1
	current_day += 7

	if current_day > 30:
		current_day -= 30
		current_month += 1

	if current_month > 12:
		current_month = 1
		current_year += 1

	turn_advanced.emit()


func get_date_string() -> String:
	return "%02d.%02d.%d" % [current_day, current_month, current_year]
