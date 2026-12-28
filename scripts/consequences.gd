class_name Consequences
## What the decrees of a turn lead to. GameState calls carry_out() when the turn
## ends: it changes the resources and returns the reports about it. Every number
## of the balance stands here, most of them in the constants; all are drafts.
##
## Absurd decrees of the glitch change nothing.

const LIGHT := "Энергия света"
const FOOD := "Продовольствие"
const LEGIONS := "Легионы"
const INDUSTRY := "Промышленность"
const ROME := "Рим"

## Decrees count food and metal by the hundred measures.
const MEASURE := 100
const DENARII_PER_LIGHT := 50
## The province of the power station. The station stops when the province is
## isolated: no materials come through.
const STATION := "Африка"
## Food the legions eat every turn.
const RATIONS := 3

const LOSSES_WITH_LIGHT := 120
const LOSSES_IN_THE_DARK := 450
## Defence of a province (MapObjects) broken by one legion in one attack.
const BLOW_WITH_LIGHT := 2
const BLOW_IN_THE_DARK := 1
const LOYALTY_OF_THE_TAKEN := 15
const RESOURCE_OF := {LIGHT: "power", FOOD: "food", "Металл": "production"}

var _state: Node
var _reports: Array[Dictionary] = []
## Light given out this turn, by receiver.
var _light := {}
var _attacks := 0


static func carry_out(orders: Array, state: Node) -> Array[Dictionary]:
	var turn := Consequences.new()
	turn._state = state
	# The outposts hear first: they decide what passes this very turn. Then come
	# the stores, and the legions march with what they have got.
	for wave in 3:
		for order in orders:
			if _wave(order["action"]) == wave:
				turn._carry_out(order)
	turn._income()
	turn._station()
	if state.current_turn == Chronicle.FIRST_TURN:
		turn._first_day()
	return turn._reports


static func _wave(action: String) -> int:
	if action in ["Изолировать", "Снять изоляцию"]:
		return 0
	return 2 if action == "Атаковать" else 1


## «Энергия света −8, Производство +8», or "".
static func describe(change: Dictionary) -> String:
	var parts := PackedStringArray()
	for info in Engine.get_main_loop().root.get_node("GameState").RESOURCES:
		var value: int = change.get(info["id"], 0)
		if value != 0:
			var name: String = LIGHT if info["id"] == "power" else info["name"]
			parts.append("%s %s%d" % [name, "+" if value > 0 else "−", absi(value)])
	return ", ".join(parts)


func _carry_out(order: Dictionary):
	if order.get("glitch", false):
		_reports.append(DecreeBook.answer(order))
		_reports[-1]["order"] = order
		return
	# What TurnPlayback needs to act it out: how things stood before.
	var act := {"lit": _light.has(LEGIONS), "home": "", "before": 0}
	for region in _state.regions:
		if region.garrison == order.get("target", ""):
			act["home"] = region.region_name
		if region.region_name == order.get("place", ""):
			act["before"] = region.defence
	var result := _result(order)
	_report(DecreeBook.reporter(order), "Указ № %s: %s" % [Roman.numeral(order["number"]), result[0]],
			result[1], result[2] if result.size() > 2 else "Исполнено")
	var place = _region(String(order.get("place", "")))
	act["after"] = place.defence if place else 0
	_reports[-1]["order"] = order
	_reports[-1]["act"] = act


## Applies the change, as far as the stores allow, and reports it.
func _report(from: String, text: String, change: Dictionary, stamp: String):
	var real := {}
	for id in change:
		var before: int = _state.resources[id]
		var after := maxi(0, before + change[id])
		if id == "support":
			after = mini(after, 100)
		_state.resources[id] = after
		if after != before:
			real[id] = after - before
	var report := {"from": from, "text": text, "stamp": stamp}
	if not real.is_empty():
		report["change"] = real
	_reports.append(report)


## [what the executor writes, change of the resources, stamp].
func _result(order: Dictionary) -> Array:
	var target := String(order.get("target", ""))
	var place := String(order.get("place", ""))
	var volume := int(order.get("vol", "0"))
	var goods := volume if target == LIGHT else volume / MEASURE
	match order["action"]:
		"Изолировать":
			_state.isolated.append(target)
			return ["%s: заставы выставлены. Никто не входит, никто не выходит, жалоб не поступает." % target,
					{"support": -2, "food": -1}]
		"Снять изоляцию":
			_state.isolated.erase(target)
			return ["%s: заставы сняты. Обозы пошли, вместе с ними пошли и жалобы за прошлые недели." % target,
					{"support": 1}]
		"Атаковать":
			return _attack(target, place)
		"Оборонять":
			return ["%s окопался: %s. Противник не нападал и, видимо, не собирался." % [target, place], {"food": -1}]
		"Отступить":
			return ["%s выровнял линию фронта в обратную сторону: %s." % [target, place], {"support": -2}]
		"Перераспределить":
			return _redistribute(target, place, String(order["place2"]), goods)
		"Финансировать":
			if _state.resources["treasury"] < volume:
				return _no_money()
			var gain: Dictionary = {"Завод": {"production": goods}, "Электростанция": {"power": goods}, "Транспорт": {"food": goods}}[target]
			return ["деньги освоены: %s, %s. Отчёт о расходах готовится." % [target.to_lower(), place],
					{"treasury": -volume}.merged(gain)]
		"Реквизировать":
			if place in _state.isolated:
				return _held_up(place)
			return ["%s, излишки изъяты. Население не знало, что это излишки." % place,
					{RESOURCE_OF[target]: goods, "support": -1 - goods / 5}]
		"Закупить":
			var price := volume * DENARII_PER_LIGHT if target == LIGHT else volume
			if _state.resources["treasury"] < price:
				return _no_money()
			return ["закупка проведена. Поставщик благодарит за щедрость.", {"treasury": -price, RESOURCE_OF[target]: goods}]
		"Инспектировать":
			return [_inspect(target), {}, "Проверено"]
		"Засекретить":
			return ["сведения изъяты: %s. О чём указ, исполнители уже не помнят." % target.to_lower(), {"support": 1}, "Секретно"]
		"Обнародовать":
			if target == "Военные потери":
				return ["списки вывешены на форуме. Форум пришлось закрыть.", {"support": -5}, "В печать"]
			return ["сведения вывешены на форуме: %s. Читают мало, верят ещё меньше." % target.to_lower(), {"support": 1}, "В печать"]
		"Субсидировать":
			if _state.resources["treasury"] < volume:
				return _no_money()
			var gain := {"support": goods} if target == "Население" else {"production": ceili(goods / 2.0), "support": 1}
			return ["%s, деньги розданы. Очередь ещё стоит." % place, {"treasury": -volume}.merged(gain)]
	return ["получен, исполнение уточняется.", {}]


## A legion breaks the defence of a province; broken, the province is Rome's.
func _attack(legion: String, place: String) -> Array:
	_attacks += 1
	var region = _region(place)
	if region == null or region.is_roman():
		return ["%s прибыл, когда всё уже кончилось: %s. Просит отметить участие." % [legion, place], {}]
	var lit: bool = _light.has(LEGIONS)
	region.defence = maxi(0, region.defence - (BLOW_WITH_LIGHT if lit else BLOW_IN_THE_DARK))
	var change := {"legions": -(LOSSES_WITH_LIGHT if lit else LOSSES_IN_THE_DARK), "support": 2 if lit else -3}
	if region.defence == 0:
		change["support"] += 4
		_take(region, legion)
		if _state.frontier().is_empty():
			return ["%s занял регион: %s. Больше занимать нечего. Африка освобождена. Встречающих не было." % [legion, place], change, "Взято"]
		return ["%s освободил регион: %s. Взят объект «%s». Граница Рима передвинута." % [legion, place, MapObjects.of(region.name)["name"]],
				change, "Взято"]
	var left := "Оборона противника: ещё %d." % region.defence
	if lit:
		return ["%s продвинулся вглубь: %s. Лазеры заряжены, противник отходит. %s" % [legion, place, left], change]
	return ["%s вышел на рубеж: %s. Света для лазеров нет, наступали с мечами. %s" % [legion, place, left], change, "Срочно"]


## The province joins Rome, the legion stays in it.
func _take(region, legion: String):
	region.owner_name = region.ROME
	region.loyalty = LOYALTY_OF_THE_TAKEN
	for other in _state.regions:
		if other.garrison == legion:
			other.garrison = ""
	region.garrison = legion


func _region(region_name: String):
	for region in _state.regions:
		if region.region_name == region_name:
			return region
	return null


func _redistribute(what: String, from: String, to: String, goods: int) -> Array:
	var id: String = RESOURCE_OF[what]
	if what != LIGHT:
		for place in [from, to]:
			if place in _state.isolated:
				return _held_up(place)
	if _state.resources[id] < goods:
		return ["на складах столько нет: %s. Перераспределили ведомости." % what.to_lower(), {}, "Отказано"]
	if what == LIGHT:
		_light[to] = _light.get(to, 0) + goods
	match to:
		LEGIONS:
			if what == LIGHT:
				return ["аккумуляторы заряжены и сданы легионам под расписку.", {id: -goods}]
			return ["обозы дошли до легионов почти в полном составе.", {id: -goods, "legions": goods * 20}]
		INDUSTRY:
			if what == "Металл":
				return ["металл возвращён тем, кто его выпустил. Учёт сошёлся.", {}]
			return ["заводы приняли поставку и работают в две смены.", {id: -goods, "production": goods}]
		ROME:
			return ["столица получила поставку и просит ещё.", {id: -goods, "support": ceili(goods / 2.0)}]
	return ["%s → %s, поставка прибыла. В империи от этого не прибавилось и не убавилось." % [from, to], {}]


func _held_up(place: String) -> Array:
	return ["%s: обоз не пропустили заставы. Регион изолирован указом Цезаря." % place, {}, "Отказано"]


func _no_money() -> Array:
	return ["в казне столько нет. Указ подшит к делу до лучших времён.", {}, "Отказано"]


func _inspect(target: String) -> String:
	var r: Dictionary = _state.resources
	match target:
		"Казна":
			return "казна пересчитана дважды. Денариев: %d." % r["treasury"]
		"Запасы":
			return "склады вскрыты. Продовольствие: %d, энергия света: %d." % [r["food"], r["power"]]
		"Выпуск":
			return "заводы осмотрены. Производство: %d." % r["production"]
	return "легионы построены и пересчитаны. Легионеров: %d." % r["legions"]


## What the objects of Rome give, less the rations of the legions. Nothing leaves
## an isolated province; the station has materials of its own for one turn.
static func income(state: Node) -> Dictionary:
	var total := {"food": -RATIONS}
	for region in state.regions:
		if not region.is_roman():
			continue
		var runs: bool = state.station_runs if region.region_name == STATION else not state.isolated.has(region.region_name)
		var gives: Dictionary = MapObjects.of(region.name).get("gives", {})
		if runs:
			for id in gives:
				total[id] = total.get(id, 0) + gives[id]
	return total


func _income():
	_report("Казначей", "Поступления с объектов за неделю получены. Легионы за то же время ели, как обычно.", income(_state), "Проверено")
	_reports[-1]["income"] = true


## It turns out whether the station can go on.
func _station():
	var open: bool = not _state.isolated.has(STATION)
	if _state.station_runs and not open:
		_report("Инженер", "Материалы через заставы не пропустили. Электростанция израсходовала запасы и остановлена. Солнце по-прежнему светит, но без пользы.",
				{}, "Срочно")
	elif not _state.station_runs and open:
		_report("Инженер", "Материалы доставлены, электростанция запущена. Со следующей недели она снова даёт свет.", {}, "Проверено")
	_state.station_runs = open


## The engineer asked how to divide the light, Scipio asked for a plan.
func _first_day():
	var army: bool = _light.has(LEGIONS)
	var works: bool = _light.has(INDUSTRY)
	if army and works:
		_report("Инженер", "Свет поделён между промышленностью и легионами. Обе стороны получили меньше, чем просили, и подали по жалобе. Прошу считать это равновесием.",
				{"support": 1}, "Принято")
	elif army:
		_report("Инженер", "Весь свет ушёл легионам. Местные заводы стоят до особого распоряжения. Рабочие смотрят на солнце бесплатно.",
				{"production": -5}, "Принято")
	elif works:
		_report("Сципион, генеральный штаб", "Аккумуляторы в легионы не поступили. Между тем в печати сказано, что поступили. Генеральный штаб просит указать, чему верить.",
				{"support": -1}, "Срочно")
	elif _light.has(ROME):
		_report("Префект Рима", "Город освещён так, что ночь отменена. Из Африки спрашивают, где их свет. Мы ответили, что он в надёжных руках.",
				{"production": -3, "support": 2}, "Исполнено")
	else:
		_report("Инженер", "Порядок распределения не уточнён. До получения указаний свет расходуется на освещение самой электростанции.",
				{"power": -4}, "Срочно")
	if _attacks == 0:
		_report("Сципион, генеральный штаб", "План наступления не получен. Легионы ждут на рубежах. Прошу считать это ожидание наступлением.",
				{"food": -2}, "Срочно")
