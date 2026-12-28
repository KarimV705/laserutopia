class_name DecreeBook
## The grammar of decrees, after LaserUtopia_Documentation «Система приказов»:
## action → target → place (and a second place) → executor → volume. The action
## decides which fields the decree has and what goes into each.
##
## A decree is a Dictionary with the keys of FIELD_KEYS; a field the action does
## not use stays absent.

const FIELD_KEYS := ["action", "target", "place", "place2", "exec", "vol"]

const LEGIONS := ["Легион I", "Легион II", "Легион III", "Легион IV", "Легион V"]
const SUPPLIES := ["Продовольствие", "Металл", "Энергия света"]
const SECRETS := ["Военные потери", "Запасы", "Производство"]
const MEASURES := {"unit": "мер", "options": ["100", "500", "1000", "5000"]}
## Light is counted by the piece: the station gives eight a turn.
const LIGHT := {"unit": "ед.", "options": ["2", "4", "8", "16"]}
const DENARII := {"unit": "денариев", "options": ["100", "500", "1000", "5000"]}

## Lists of provinces are named, not given: "own" are the Roman provinces of
## Africa, "foreign" the African lands bordering them, "any" both; "isolated" are
## those behind outposts, "free" the rest. "sources" and "receivers" are where
## supplies come from and go to.
const ACTIONS := {
	"Атаковать": {"target": ["Легион", LEGIONS], "place": ["Где", "foreign"], "exec": ["Генерал"]},
	"Оборонять": {"target": ["Легион", LEGIONS], "place": ["Где", "own"], "exec": ["Генерал"]},
	"Отступить": {"target": ["Легион", LEGIONS], "place": ["Куда", "own"], "exec": ["Генерал", "Транспорт"]},
	"Перераспределить": {"target": ["Ресурс", SUPPLIES], "place": ["Откуда", "sources"], "place2": ["Куда", "receivers"],
			"exec": ["Снабженец"], "vol": MEASURES},
	"Финансировать": {"target": ["Объект", ["Завод", "Электростанция", "Транспорт"]], "place": ["Где", "own"],
			"exec": ["Казначей", "Технолог"], "vol": DENARII},
	"Реквизировать": {"target": ["Ресурс", ["Продовольствие", "Металл"]], "place": ["Где", "own"],
			"exec": ["Снабженец", "Префект"], "vol": MEASURES},
	"Закупить": {"target": ["Ресурс", SUPPLIES], "exec": ["Казначей"], "vol": MEASURES},
	"Инспектировать": {"target": ["Отчёт", ["Казна", "Запасы", "Выпуск", "Армия"]],
			"exec": ["Казначей", "Снабженец", "Генерал", "Цензор"]},
	"Засекретить": {"target": ["Сведения", SECRETS], "exec": ["Цензор"]},
	"Обнародовать": {"target": ["Сведения", SECRETS], "exec": ["Цензор"]},
	"Изолировать": {"target": ["Регион", "free"], "exec": ["Генерал", "Префект"]},
	"Снять изоляцию": {"target": ["Регион", "isolated"], "exec": ["Генерал", "Префект"]},
	"Субсидировать": {"target": ["Кому", ["Население", "Хозяйство"]], "place": ["Где", "own"],
			"exec": ["Казначей", "Префект"], "vol": DENARII},
}

## What can be ordered while the terminal glitches: it stops checking decrees for
## sense. Such a decree carries "glitch": true and follows these rules.
const ABSURD := {
	"Атаковать": {"target": ["Легион", LEGIONS], "exec": ["Генерал", "Конь Инцитат"],
			"place": ["Кого", LEGIONS + ["Нептуна", "Сенат", "Луну", "Понедельник"]]},
	"Назначить": {"target": ["Кого", ["Коня Инцитата", "Статую Марса", "Легион V", "Козу", "Себя"]],
			"place": ["Кем", ["Консулом", "Богом", "Префектом", "Погодой", "Вдовой"]], "exec": ["Сенат", "Цензор"]},
	"Заменить": {"target": ["Что", ["Прощание", "Приветствие", "Налоги", "Понедельник", "Слово «нет»", "Ночь"]],
			"place": ["На что", ["«Ave, лазер»", "Поклон коню", "Молчание", "Аплодисменты", "Ракушки", "Доклад"]],
			"exec": ["Все", "Цензор"]},
	"Обязать": {"target": ["Кого", ["Всех", "Сенат", "Легион I", "Рыб", "Варваров"]],
			"place": ["Что делать", ["Петь", "Ходить задом", "Кланяться коню", "Не моргать", "Любить указы"]],
			"exec": ["Цензор", "Префект"]},
	"Запретить": {"target": ["Что", ["Закат", "Смех", "Дождь", "Букву «Ы»", "Поражения", "Завтра"]],
			"place": ["Где", "own"], "exec": ["Цензор", "Префект"]},
	"Собрать": {"target": ["Что", ["Ракушки", "Эхо", "Тени", "Комплименты"]], "place": ["Где", "own"],
			"exec": ["Генерал", "Конь Инцитат"], "vol": MEASURES},
}

## Who reports back on a decree, by executor; others sign with the executor's title.
const REPORTERS := {
	"Генерал": "Публий Корнелий, легат",
	"Транспорт": "Публий Корнелий, легат",
	"Снабженец": "Луций Валерий, префект",
	"Префект": "Луций Валерий, префект",
	"Казначей": "Гай Туллий, квестор",
	"Конь Инцитат": "Инцитат, конь",
	"Все": "Народ Рима",
}


## The rules the decree follows: the usual ones, or those of the glitch.
static func book(decree: Dictionary) -> Dictionary:
	return ABSURD if decree.get("glitch", false) else ACTIONS


## Moves a half-written decree to the rules of the glitch or back. The action
## and the target stay if the other rules know them.
static func switch_rules(decree: Dictionary, glitch: bool) -> Dictionary:
	var next := {"glitch": true} if glitch else {}
	if not book(next).has(decree.get("action", "")):
		return next
	next = put(next, "action", decree["action"])
	if decree.get("target", "") in fields(next)[1][2]:
		next["target"] = decree["target"]
	return next


## The fields of a decree as [key, caption, options], in the order of the form.
## Without an action only the action is offered.
static func fields(decree: Dictionary) -> Array:
	# Nothing isolated: nothing to open.
	var actions: Array = book(decree).keys().filter(func(action):
		return action != "Снять изоляцию" or not _options("isolated").is_empty())
	var list := [["action", "Действие", actions]]
	var rule: Dictionary = book(decree).get(decree.get("action", ""), {})
	if rule.is_empty():
		return list
	list.append(["target", rule["target"][0], _options(rule["target"][1])])
	if rule.has("place"):
		list.append(["place", rule["place"][0], _options(rule["place"][1])])
	if rule.has("place2"):
		var where: Array = _options(rule["place2"][1]).filter(func(p): return p != decree.get("place", ""))
		list.append(["place2", rule["place2"][0], where])
	list.append(["exec", "Исполнитель", rule["exec"]])
	if rule.has("vol"):
		var measure := _measure(decree)
		list.append(["vol", "Объём, " + measure["unit"], measure["options"]])
	return list


## Puts a word into a field. A new action clears the rest; an executor that is
## the only one possible is filled in at once.
static func put(decree: Dictionary, key: String, word: String) -> Dictionary:
	var next := decree.duplicate()
	if key == "action":
		if decree.get("action", "") == word:
			return next
		next = {"action": word}
		if decree.get("glitch", false):
			next["glitch"] = true
		var execs: Array = book(decree)[word]["exec"]
		if execs.size() == 1:
			next["exec"] = execs[0]
	else:
		next[key] = word
	if key == "place" and next.get("place2", "") == word:
		next.erase("place2")
	if next.has("vol") and not next["vol"] in _measure(next)["options"]:
		next.erase("vol")
	return next


static func missing(decree: Dictionary) -> Array:
	return fields(decree).filter(func(f): return String(decree.get(f[0], "")).is_empty()).map(func(f): return f[1])


static func is_complete(decree: Dictionary) -> bool:
	return decree.has("action") and missing(decree).is_empty()


## A decree of random words, for tests.
static func random(glitch := false) -> Dictionary:
	var decree := {"glitch": true} if glitch else {}
	while not is_complete(decree):
		var before := decree.size()
		for field in fields(decree):
			if String(decree.get(field[0], "")).is_empty() and not field[2].is_empty():
				decree = put(decree, field[0], field[2].pick_random())
				break
		if decree.size() == before:
			break
	return decree


## Why this decree cannot stand beside those already issued this turn, or "".
static func conflict(decree: Dictionary, issued: Array) -> String:
	var target := String(decree.get("target", ""))
	for other in issued:
		if target.is_empty() or other.get("target", "") != target:
			continue
		if is_complete(decree) and _same(decree, other):
			return "Такой указ уже издан в этот ход."
		if decree.get("glitch", false) or other.get("glitch", false):
			continue
		var pair := [String(other["action"]), String(decree.get("action", ""))]
		pair.sort()
		if pair == ["Атаковать", "Отступить"]:
			return "%s уже получил приказ «%s»." % [target, other["action"]]
		if pair == ["Засекретить", "Обнародовать"]:
			return "«%s» уже %s в этот ход." % [target, "засекречены" if other["action"] == "Засекретить" else "обнародованы"]
	return ""


## One line: «Атаковать · Легион III · Гетулия (генерал)».
static func describe(decree: Dictionary) -> String:
	var parts := [decree["action"], decree["target"]]
	if decree.has("place2"):
		parts.append("%s → %s" % [decree["place"], decree["place2"]])
	elif decree.has("place"):
		parts.append(decree["place"])
	if decree.has("vol"):
		parts.append(volume(decree))
	return " · ".join(parts) + " (%s)" % String(decree["exec"]).to_lower()


## «500 мер».
static func volume(decree: Dictionary) -> String:
	return "%s %s" % [decree["vol"], _measure(decree)["unit"]]


static func _measure(decree: Dictionary) -> Dictionary:
	return LIGHT if decree.get("target", "") == "Энергия света" else book(decree)[decree["action"]]["vol"]


## The report on an absurd decree; Consequences reports on the others.
static func answer(decree: Dictionary) -> Dictionary:
	var number := Roman.numeral(decree["number"])
	return {"from": reporter(decree), "text": "Указ № %s исполнен. %s" % [number, _absurd_result(decree)], "stamp": "Исполнено"}


static func _absurd_result(decree: Dictionary) -> String:
	var target := String(decree["target"])
	var place := String(decree["place"])
	match decree["action"]:
		"Атаковать":
			if place == target:
				return "%s атаковал сам себя. Победа полная, потери тоже." % target
			if place in LEGIONS:
				return "%s напал на %s. О победе доложили оба." % [target, place]
			if place == "Нептуна":
				return "%s атаковал море. Море отступило, затем вернулось. Трофеи: ракушки." % target
			return "%s выступил на %s. Противник на поле боя не явился, засчитана победа." % [target, _small(place)]
		"Назначить":
			return "Назначить %s %s решено единогласно. Воздержавшихся записали в легион." % [_small(target), _small(place)]
		"Заменить":
			return "Заменено: %s → %s. Население исполняет и озирается." % [_small(target), _small(place)]
		"Обязать":
			return "Обязать %s %s удалось с первого раза. Уклонившихся нет: считать некому." % [_small(target), _small(place)]
		"Запретить":
			return "%s, %s: запрет действует. Нарушений не видели, потому что никто не смотрел." % [place, _small(target)]
		"Собрать":
			return "Собрано: %s, %s. Просим указать, где это хранить." % [_small(target), volume(decree)]
	return "Последствия уточняются."


static func _small(word: String) -> String:
	return word if word in LEGIONS or word.begins_with("«") else word.left(1).to_lower() + word.substr(1)


static func reporter(decree: Dictionary) -> String:
	return REPORTERS.get(decree.get("exec", ""), String(decree.get("exec", "Канцелярия")))


static func _same(a: Dictionary, b: Dictionary) -> bool:
	for key in FIELD_KEYS:
		if a.get(key, "") != b.get(key, ""):
			return false
	return true


static func _options(list) -> Array:
	if list is Array:
		return list
	var own: Array = []
	var foreign: Array = []
	var by_node := {}
	# Looked up at run time, so that the class also loads where the autoload is not compiled yet.
	var state: Node = Engine.get_main_loop().root.get_node("GameState")
	if list == "isolated":
		return state.isolated.duplicate()
	var regions: Array = state.regions
	for region in regions:
		by_node[String(region.name)] = region
	for region in regions:
		if region.is_roman() and region.playable:
			own.append(region.region_name)
			for neighbour in region.neighbours:
				var other = by_node.get(neighbour)
				if other and other.playable and not other.is_roman() and not foreign.has(other.region_name):
					foreign.append(other.region_name)
	foreign.sort()
	match list:
		"own":
			return own
		"foreign":
			return foreign
		"free":
			return (own + foreign).filter(func(region): return not state.isolated.has(region))
		"sources":
			return own + ["Рим"]
		"receivers":
			return own + ["Легионы", "Промышленность", "Рим"]
	return own + foreign
