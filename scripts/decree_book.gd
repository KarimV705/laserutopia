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
const DENARII := {"unit": "денариев", "options": ["100", "500", "1000", "5000"]}

## Lists of provinces are named, not given: "own" are the Roman provinces of
## Africa, "foreign" the African lands bordering them, "any" both.
const ACTIONS := {
	"Атаковать": {"target": ["Легион", LEGIONS], "place": ["Где", "foreign"], "exec": ["Генерал"]},
	"Оборонять": {"target": ["Легион", LEGIONS], "place": ["Где", "own"], "exec": ["Генерал"]},
	"Отступить": {"target": ["Легион", LEGIONS], "place": ["Куда", "own"], "exec": ["Генерал", "Транспорт"]},
	"Перераспределить": {"target": ["Ресурс", SUPPLIES], "place": ["Откуда", "own"], "place2": ["Куда", "own"],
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
	"Изолировать": {"target": ["Регион", "any"], "exec": ["Генерал", "Префект"]},
	"Субсидировать": {"target": ["Кому", ["Население", "Хозяйство"]], "place": ["Где", "own"],
			"exec": ["Казначей", "Префект"], "vol": DENARII},
}

## Who reports back on a decree, by executor; others sign with the executor's title.
const REPORTERS := {
	"Генерал": "Публий Корнелий, легат",
	"Транспорт": "Публий Корнелий, легат",
	"Снабженец": "Луций Валерий, префект",
	"Префект": "Луций Валерий, префект",
	"Казначей": "Гай Туллий, квестор",
}


## The fields of a decree as [key, caption, options], in the order of the form.
## Without an action only the action is offered.
static func fields(decree: Dictionary) -> Array:
	var list := [["action", "Действие", ACTIONS.keys()]]
	var rule: Dictionary = ACTIONS.get(decree.get("action", ""), {})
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
		list.append(["vol", "Объём, " + rule["vol"]["unit"], rule["vol"]["options"]])
	return list


## Puts a word into a field. A new action clears the rest; an executor that is
## the only one possible is filled in at once.
static func put(decree: Dictionary, key: String, word: String) -> Dictionary:
	var next := decree.duplicate()
	if key == "action":
		if decree.get("action", "") == word:
			return next
		next = {"action": word}
		var execs: Array = ACTIONS[word]["exec"]
		if execs.size() == 1:
			next["exec"] = execs[0]
	else:
		next[key] = word
	if key == "place" and next.get("place2", "") == word:
		next.erase("place2")
	return next


static func missing(decree: Dictionary) -> Array:
	return fields(decree).filter(func(f): return String(decree.get(f[0], "")).is_empty()).map(func(f): return f[1])


static func is_complete(decree: Dictionary) -> bool:
	return decree.has("action") and missing(decree).is_empty()


## Why this decree cannot stand beside those already issued this turn, or "".
static func conflict(decree: Dictionary, issued: Array) -> String:
	var target := String(decree.get("target", ""))
	for other in issued:
		if target.is_empty() or other.get("target", "") != target:
			continue
		var pair := [String(other["action"]), String(decree.get("action", ""))]
		pair.sort()
		if pair == ["Атаковать", "Отступить"]:
			return "%s уже получил приказ «%s». Одному легиону нужно одно направление." % [target, other["action"]]
		if pair == ["Засекретить", "Обнародовать"]:
			return "«%s» уже %s в этот ход." % [target, "засекречены" if other["action"] == "Засекретить" else "обнародованы"]
		if is_complete(decree) and _same(decree, other):
			return "Такой указ уже издан в этот ход."
	return ""


## One line: «Атаковать · Легион III · Гетулия (генерал)».
static func describe(decree: Dictionary) -> String:
	var parts := [decree["action"], decree["target"]]
	if decree.has("place2"):
		parts.append("%s → %s" % [decree["place"], decree["place2"]])
	elif decree.has("place"):
		parts.append(decree["place"])
	if decree.has("vol"):
		parts.append("%s %s" % [decree["vol"], ACTIONS[decree["action"]]["vol"]["unit"]])
	return " · ".join(parts) + " (%s)" % String(decree["exec"]).to_lower()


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
	var regions: Array = Engine.get_main_loop().root.get_node("GameState").regions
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
	return own + foreign
