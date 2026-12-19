extends Node

signal turn_advanced
signal energy_changed
signal reports_changed

const MONTHS_GENITIVE := [
	"января", "февраля", "марта", "апреля", "мая", "июня",
	"июля", "августа", "сентября", "октября", "ноября", "декабря",
]

## Empire-wide resources shown in the bottom bar (aggregated over all provinces).
const RESOURCES := [
	{"id": "treasury", "name": "Казна", "icon": "⛁"},
	{"id": "legions", "name": "Легионеры", "icon": "⚔"},
	{"id": "food", "name": "Продовольствие", "icon": "⚱"},
	{"id": "production", "name": "Производство", "icon": "⚒"},
	{"id": "power", "name": "Энергия", "icon": "⚡"},
	{"id": "support", "name": "Поддержка населения", "icon": "☺"},
]

## Officials Caesar can summon for an audit.
const OFFICIALS := [
	{
		"name": "Луций Валерий",
		"portrait": "res://ui/portraits/valerius.png",
		"post": "Префект анноны, ведает снабжением",
		"topics": [
			{"q": "Доложи о запасах зерна.", "a": "Амбары полны, Цезарь. Ну, почти полны. По ведомостям — полны."},
			{"q": "Почему легионы жалуются на голод?", "a": "Клевета завистников. Обозы ушли вовремя, я лично подписал бумаги."},
			{"q": "Кто ведёт твои счета?", "a": "Мой племянник. Человек кристальной честности."},
		],
	},
	{
		"name": "Публий Корнелий",
		"portrait": "res://ui/portraits/cornelius.png",
		"post": "Легат, командует легионами",
		"topics": [
			{"q": "Как идёт кампания в Африке?", "a": "Согласно плану. Противник отступает, наши потери умеренные."},
			{"q": "Сколько у тебя людей на самом деле?", "a": "Ровно столько, сколько в списках. Даже немного больше."},
			{"q": "Готов ли ты к наступлению?", "a": "Легионы рвутся в бой, Цезарь. Дайте приказ — и Нумидия наша."},
		],
	},
	{
		"name": "Гай Туллий",
		"portrait": "res://ui/portraits/tullius.png",
		"post": "Квестор, хранит казну",
		"topics": [
			{"q": "Сколько денег в казне?", "a": "Достаточно, чтобы не беспокоить вас цифрами, Цезарь."},
			{"q": "Куда ушли подати с Нумидии?", "a": "На нужды армии. И на мост. Мост очень важен."},
			{"q": "Покажи мне книги.", "a": "Разумеется. Сразу после ремонта архива — там случился пожар."},
		],
	},
]

const ENERGY_PER_TURN: int = 3

var current_turn: int = 1

var current_day: int = 15
var current_month: int = 3
var current_year: int = 112

## Reported values of the empire's resources and their values a turn ago.
var resources := {
	"treasury": 1000,
	"legions": 5000,
	"food": 80,
	"production": 60,
	"power": 50,
	"support": 70,
}
var previous_resources := resources.duplicate()

## Caesar's energy: every audit and every decree costs one.
var energy: int = ENERGY_PER_TURN
## Region nodes of the map, set by WorldMap.
var regions: Array = []
var pending_orders: Array[Dictionary] = []

## Reports produced by the last turn: {"from", "text", "effect"}.
var reports: Array[Dictionary] = [
	{
		"from": "Канцелярия",
		"text": "Цезарь вступил в должность. Сенат приветствует его и ждёт первых указов.",
		"effect": "",
	},
]


func spend_energy() -> bool:
	if energy <= 0:
		return false
	energy -= 1
	energy_changed.emit()
	return true


func add_order(subject: String, action: String, target: String) -> bool:
	if subject.is_empty() or action.is_empty() or target.is_empty():
		return false

	if not spend_energy():
		return false

	pending_orders.append({
		"subject": subject,
		"action": action,
		"target": target
	})
	return true


func process_pending_orders():
	reports.clear()
	for order in pending_orders:
		print("ОБРАБОТКА ПРИКАЗА: ", order["subject"], " / ", order["action"], " / ", order["target"])
		reports.append({
			"from": "Легат, " + order["subject"],
			"text": "Указ получен: «%s — %s — %s». Приступаем к исполнению." % [order["subject"], order["action"], order["target"]],
			"effect": "",
		})

	if reports.is_empty():
		reports.append({
			"from": "Канцелярия",
			"text": "За неделю указов не поступало. В империи спокойно — по крайней мере, на бумаге.",
			"effect": "",
		})

	pending_orders.clear()
	reports_changed.emit()


func next_turn():
	previous_resources = resources.duplicate()
	process_pending_orders()
	energy = ENERGY_PER_TURN
	energy_changed.emit()

	current_turn += 1
	current_day += 7

	if current_day > 30:
		current_day -= 30
		current_month += 1

	if current_month > 12:
		current_month = 1
		current_year += 1

	turn_advanced.emit()


func resource_delta(id: String) -> int:
	return int(resources.get(id, 0)) - int(previous_resources.get(id, 0))


func get_date_string() -> String:
	return "%d %s %d г. н. э." % [current_day, MONTHS_GENITIVE[current_month - 1], current_year]
