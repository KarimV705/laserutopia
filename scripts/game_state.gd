extends Node

signal turn_advanced
signal energy_changed
signal reports_changed
signal orders_changed
## Something was read or became unread: the badges of the console follow it.
signal notices_changed
## Provinces have changed hands.
signal borders_changed

const MONTHS_GENITIVE := [
	"января", "февраля", "марта", "апреля", "мая", "июня",
	"июля", "августа", "сентября", "октября", "ноября", "декабря",
]

## Empire-wide resources shown in the bottom bar (aggregated over all provinces).
const RESOURCES := [
	{"id": "treasury", "name": "Казна"},
	{"id": "legions", "name": "Легионеры"},
	{"id": "food", "name": "Продовольствие"},
	{"id": "production", "name": "Производство"},
	{"id": "power", "name": "Энергия"},
	{"id": "support", "name": "Поддержка населения"},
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

const SETTINGS := "user://settings.cfg"

## The Roman name the player chose; empty before the first start.
var caesar_name := ""

const DAYS_PER_TURN := 7
const FIRST_DATE := {"day": 15, "month": 3, "year": 112}

var current_turn: int = Chronicle.FIRST_TURN

const FIRST_RESOURCES := {
	"treasury": 1000,
	"legions": 5000,
	"food": 80,
	"production": 60,
	"power": 50,
	"support": 70,
}
## Reported values of the empire's resources and their values a turn ago.
var resources := FIRST_RESOURCES.duplicate()
var previous_resources := resources.duplicate()
## The resources when this turn began.
var _turn_start := resources.duplicate()

## Caesar's energy: every audit and every decree costs one.
var energy: int = ENERGY_PER_TURN
## Region nodes of the map, set by WorldMap.
var regions: Array = []
## Decrees issued this turn; they are carried out when the turn ends.
var pending_orders: Array[Dictionary] = []
## Every decree gets the next number, for the whole game.
var decrees_issued := 0

## Routine papers, one of them with every turn. Placeholder texts: they change
## nothing in the game until reports get their own generator.
const ROUTINE_REPORTS: Array[Dictionary] = [
	{"from": "Гай Туллий, квестор", "text": "Мост почти достроен. Просим ещё столько же, чтобы достроить его окончательно.", "stamp": "Срочно"},
	{"from": "Публий Корнелий, легат", "text": "Учения прошли успешно. Условный противник сдался, настоящий на учения не явился."},
	{"from": "Луций Валерий, префект", "text": "Мыши в амбарах побеждены. Просим закупить зерно взамен израсходованного в ходе победы.", "stamp": "Проверено"},
	{"from": "Станция в Гарамантиде", "text": "Сигнал стал громче. Верблюды отказываются подходить к антенне.", "stamp": "Секретно"},
	{"from": "Гай Туллий, квестор", "text": "Проверка казны завершена. Проверяющий повышен в должности и переведён в другую провинцию.", "stamp": "Проверено"},
	{"from": "Публий Корнелий, легат", "text": "Легион просит сандалии. Прошлая партия оказалась на одну ногу."},
]

## Reports waiting for Caesar: {"from", "text"} and, if needed, "effect" (what
## past orders led to), "stamp" and "questions" ([{"q", "a"}], free to ask).
## What Caesar has asked is kept in "talk". The first ones are in Chronicle.
var reports: Array[Dictionary] = Chronicle.FIRST_REPORTS.duplicate(true)
## Indexes of the reports already seen.
var _read_reports := {}

## Finished turns, the oldest first: {"turn", "reports", "audits", "orders",
## "trends"}. The turns before the player come from Chronicle.
var history: Array[Dictionary] = Chronicle.entries()
## The history has something Caesar has not looked at.
var history_unread := true
## Provinces closed off by decree. The one before the player isolated the
## province of the power station.
const FIRST_ISOLATED: Array[String] = [Consequences.STATION]
var isolated: Array[String] = FIRST_ISOLATED.duplicate()
var station_runs := true
## Officials summoned this turn.
var audits: Array[String] = []


func _enter_tree():
	var config := ConfigFile.new()
	config.load(SETTINGS)
	caesar_name = config.get_value("player", "name", "")


func set_caesar_name(value: String):
	caesar_name = value
	var config := ConfigFile.new()
	config.load(SETTINGS)
	config.set_value("player", "name", value)
	config.save(SETTINGS)
	reports_changed.emit()


## Puts the player's name into a text where it says {name}.
func with_name(text: String) -> String:
	return text.replace("{name}", caesar_name if not caesar_name.is_empty() else "Цезарь")


func spend_energy() -> bool:
	if energy <= 0:
		return false
	energy -= 1
	energy_changed.emit()
	return true


## Issues a decree (see DecreeBook) for one energy.
func add_order(decree: Dictionary) -> bool:
	if not DecreeBook.is_complete(decree) or not DecreeBook.conflict(decree, pending_orders).is_empty():
		return false

	if not spend_energy():
		return false

	decrees_issued += 1
	var issued := decree.duplicate()
	issued["number"] = decrees_issued
	pending_orders.append(issued)
	orders_changed.emit()
	return true


func _bring_reports(answers: Array[Dictionary]):
	reports = answers
	_read_reports.clear()

	if reports.is_empty():
		reports.append({
			"from": "Канцелярия",
			"text": "За неделю указов не поступало. В империи спокойно — по крайней мере, на бумаге.",
		})

	reports.append(ROUTINE_REPORTS[current_turn % ROUTINE_REPORTS.size()])

	pending_orders.clear()
	orders_changed.emit()
	reports_changed.emit()


func next_turn():
	var land := regions.filter(func(region): return region.is_roman()).size()
	var answers := Consequences.carry_out(pending_orders, self)
	if regions.filter(func(region): return region.is_roman()).size() != land:
		borders_changed.emit()
	_file_turn()
	previous_resources = _turn_start
	_turn_start = resources.duplicate()
	_bring_reports(answers)
	energy = ENERGY_PER_TURN
	energy_changed.emit()

	current_turn += 1
	turn_advanced.emit()


## Parts of the Great Laser in Roman hands.
func laser_parts() -> int:
	return regions.filter(func(region):
		return region.is_roman() and MapObjects.of(region.name).get("part", false)).size()


## Puts the turn into the history, with what changed since it began.
func _file_turn():
	var entry := this_turn()
	entry.erase("now")
	entry["trends"] = {}
	for info in RESOURCES:
		entry["trends"][info["id"]] = resources[info["id"]] - _turn_start[info["id"]]
	history.append(entry)
	audits.clear()
	# A turn Caesar slept through is nothing to look at.
	if not entry["orders"].is_empty() or not entry["audits"].is_empty():
		history_unread = true
		notices_changed.emit()


## The turn going on, as an entry of the history.
func this_turn() -> Dictionary:
	return {
		"turn": current_turn,
		"now": true,
		"reports": reports.duplicate(true),
		"audits": audits.duplicate(),
		"orders": pending_orders.duplicate(true),
	}


func log_audit(official: String):
	audits.append(official)


func mark_report_read(index: int):
	if index < reports.size() and not _read_reports.has(index):
		_read_reports[index] = true
		notices_changed.emit()


## Caesar asks about a report: the talk goes into the history with it.
func log_question(index: int, question: Dictionary):
	var talk: Array = reports[index].get_or_add("talk", [])
	if not talk.has(question):
		talk.append(question)


func unread_reports() -> int:
	return reports.size() - _read_reports.size()


func mark_history_read():
	if history_unread:
		history_unread = false
		notices_changed.emit()


## Back to the first day.
func new_game():
	current_turn = Chronicle.FIRST_TURN
	history = Chronicle.entries()
	history_unread = true
	audits.clear()
	isolated = FIRST_ISOLATED.duplicate()
	station_runs = true
	for region in regions:
		region.reset()
	borders_changed.emit()
	_read_reports.clear()
	resources = FIRST_RESOURCES.duplicate()
	previous_resources = resources.duplicate()
	_turn_start = resources.duplicate()
	pending_orders.clear()
	decrees_issued = 0
	orders_changed.emit()
	reports = Chronicle.FIRST_REPORTS.duplicate(true)
	energy = ENERGY_PER_TURN
	energy_changed.emit()
	reports_changed.emit()


func resource_delta(id: String) -> int:
	return int(resources.get(id, 0)) - int(previous_resources.get(id, 0))


func get_date_string() -> String:
	return date_of_turn(current_turn)


## Every month has thirty days here, for the turns before the player as well.
func date_of_turn(turn: int) -> String:
	var days: int = (FIRST_DATE["year"] * 12 + FIRST_DATE["month"] - 1) * 30 + FIRST_DATE["day"] - 1
	days += (turn - Chronicle.FIRST_TURN) * DAYS_PER_TURN
	var months := floori(days / 30.0)
	return "%d %s %d г. новой эры" % [days % 30 + 1, MONTHS_GENITIVE[months % 12], floori(months / 12.0)]
