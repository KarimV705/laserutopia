class_name Officials
## The people Caesar can summon for an audit: who they are, what they look like
## (ui/portraits, ui/scenes; made by tools/portraits) and what they answer. An
## answer may change the face and the place.
##
## The engineer's first questions come from «Предыстория войны по неделям»; the
## other lines are drafts.

const LIST := [
	{"id": "scipio", "name": "Сципион", "post": "Генеральный штаб", "signs": ["Сципион"], "scene": "front",
			"hello": "Сципион входит, не снимая шлема. Шлема на нём нет."},
	{"id": "engineer", "name": "Инженер", "post": "Электростанции и заводы", "signs": ["Инженер"], "scene": "engineer1",
			"hello": "Инженер входит и щурится: здесь темнее, чем на станции."},
	{"id": "treasurer", "name": "Казначей", "post": "Казна и биржа", "signs": ["Казначей"], "scene": "treasury",
			"hello": "Казначей входит, продолжая считать про себя."},
	{"id": "supplier", "name": "Снабженец", "post": "Продовольствие и обозы", "signs": ["Снаб"], "scene": "road",
			"hello": "Снабженец опоздал. Говорит, что выехал вовремя."},
	{"id": "propaganda", "name": "Пропаганда", "post": "Печать и правда", "signs": ["Минпроп", "Министр пропаганды"], "scene": "office",
			"hello": "Министр входит. О его приходе уже написано."},
	{"id": "prefect", "name": "Префект Рима", "post": "Порядок в столице", "signs": ["Префект"], "scene": "rome",
			"hello": "Префект входит и докладывает, что в приёмной спокойно."},
	{"id": "theatre", "name": "Театр", "post": "Голос народа", "signs": ["Театр"], "scene": "theatre",
			"hello": "Влетает маска. Под ней никого."},
]

## Heads and masks that hang in the air over their shadow. The bases are chosen in
## tools/portraits/make_busts.py.
const IN_THE_AIR := ["scipio", "engineer_glad", "treasurer", "treasurer_sharp", "supplier", "propaganda", "theatre", "comedy"]


static func photo(id: String) -> Texture2D:
	return load("res://ui/portraits/id_%s.png" % id)


## Who has signed a report, or an empty dictionary.
static func author(from: String) -> Dictionary:
	for official in LIST:
		if official["signs"].any(func(sign): return from.begins_with(sign)):
			return official
	return {}


## What Caesar may ask today: [{"q", "a", "face", "scene"}].
static func topics(id: String, state: Node) -> Array:
	var r: Dictionary = state.resources
	var first: bool = state.current_turn == Chronicle.FIRST_TURN
	var list := []
	match id:
		"scipio":
			if first:
				list.append(_topic("От кого вы знаете, что вопрос со светом решён?", "Из столичной печати, Цезарь. Оснований не доверять Министерству пропаганды Генеральный штаб не имеет."))
			list.append(_topic("Кого освобождать следующим?", _weakest(state), "scipio_stern", "storm"))
			list.append(_topic("Когда Африка будет освобождена?", _progress(state)))
			list.append(_topic("Сколько людей мы потеряли?", "Эти сведения засекречены, Цезарь. Вашим указом. В строю сейчас %d." % r["legions"], "scipio_ashamed"))
		"engineer":
			if first:
				list.append(_topic("Что нам даёт электростанция?", "Фактическая производительность пока составляет 38 процентов от проектной. Это приносит империи энергию света: +8. В будущем этот показатель продолжит расти."))
				list.append(_topic("Что значит «уточнить порядок распределения»?", "Указанная мощность позволяет обеспечить потребности либо местной промышленности, либо имперских легионов. Потому я прошу мудро уточнить порядок распределения.", "engineer_grave", "engineer2"))
			else:
				list.append(_topic("Работает ли электростанция?", "Работает, Цезарь. Свет идёт. Куда он идёт, зависит от ваших указов." if state.station_runs
						else "Стоит. Материалы не пускают заставы: %s в изоляции. Панели чистим, чтобы не скучать." % Consequences.STATION, "engineer_grave", "engineer2"))
			list.append(_topic("Сколько света в запасе?", "%d единиц. Легионам хватит, если они никуда не пойдут." % r["power"]))
			list.append(_topic("Что с Великим лазером?", "Есть чертёж, фундамент и очередь на экскурсию. Как оружие он возможен. Когда-нибудь.", "engineer_glad"))
			list.append(_topic("Ты доволен своей работой?", "…", "engineer_away", "engineer3"))
		"treasurer":
			list.append(_topic("Сколько денег в казне?", "%d денариев. Если не считать долгов. Мы их не считаем." % r["treasury"]))
			list.append(_topic("Что приносят наши земли?", "За ход: %s. Легионы съедают %d продовольствия, это уже вычтено." % [Consequences.describe(Consequences.income(state)).to_lower(), Consequences.RATIONS], "treasurer_calm"))
			list.append(_topic("Во что обходится война?", "Дешевле, чем мир, который за ней последует. Это не моя мысль, так сказано в смете.", "treasurer_sharp"))
		"supplier":
			if first:
				list.append(_topic("Кто должен дать разрешение на проезд?", "Регион изолирован указом Цезаря. Разрешение вправе дать только Цезарь. Запрос направлен и ожидает рассмотрения в общем порядке.", "supplier_worried", "harbour"))
			elif not state.isolated.is_empty():
				list.append(_topic("Почему стоят обозы?", "%s в изоляции. Обозы стоят у застав, погонщики женятся." % ", ".join(state.isolated), "supplier_worried", "harbour"))
			list.append(_topic("Сколько у нас продовольствия?", "%d по ведомости. Ведомость питательнее, но склады тоже не пусты." % r["food"]))
			list.append(_topic("Почему легионы голодают?", "Чем успешнее наступление, тем длиннее дорога. Ещё одна победа, и обозы не доедут вовсе.", "supplier_dark"))
		"propaganda":
			if first:
				list.append(_topic("Рим и правда обрёл солнце?", "Об этом написано, Цезарь. Значит, это уже произошло. Осталось подключить."))
			list.append(_topic("Что пишут о войне?", "Слова «война» в печати нет. Есть освобождение. Освобождение идёт по плану.", "propaganda_aside"))
			list.append(_topic("Что думает народ?", _mood(r["support"])))
		"prefect":
			if first:
				list.append(_topic("Сколько света теперь расходует столица?", "Учёт потребления прекращён вместе с ограничениями. Население выражает удовлетворение."))
			list.append(_topic("Спокойно ли в Риме?", "Спокойно. Поддержка %d из 100. Остальные тоже спокойны, но дома." % r["support"]))
			list.append(_topic("О чём говорят на форуме?", "О погоде, Цезарь. О том, что она стала гораздо лучше."))
		"theatre":
			list.append(_topic("Что сегодня дают?", "Комедию «Освобождение». Зрители смеются в тех же местах, где хор плачет.", "comedy", "comedy"))
			list.append(_topic("А завтра?", "Ту же пьесу. Меняем только маску.", "", "smile"))
			list.append(_topic("Кто ты под маской?", "Тот, кому запретили говорить это без маски.", "", "unmasked"))
	return list


static func _topic(q: String, a: String, face := "*", scene := "") -> Dictionary:
	return {"q": q, "a": a, "face": face, "scene": scene}


static func _progress(state: Node) -> String:
	var land: Array = state.regions.filter(func(region): return region.playable)
	var free: int = land.filter(func(region): return region.is_roman()).size()
	if free == land.size():
		return "Африка освобождена, Цезарь. Вся. Местных об этом уведомили."
	return "Освобождено регионов: %d из %d. Остальные ещё не знают, что их освобождают." % [free, land.size()]


static func _weakest(state: Node) -> String:
	var near: Array = state.frontier()
	if near.is_empty():
		return "Некого, Цезарь. Карта кончилась."
	near.sort_custom(func(a, b): return a.defence < b.defence)
	var names := PackedStringArray()
	for region in near.slice(0, 3):
		names.append("%s (оборона %d)" % [region.region_name, region.defence])
	return "Слабее всех: %s. Со светом легион сбивает по две, без света по одной." % ", ".join(names)


static func _mood(support: int) -> String:
	if support >= 75:
		return "Народ в восторге. Мы проверяли: каждый, кого спросили, был в восторге."
	if support >= 45:
		return "Народ думает правильно. Иногда вслух, тогда мы помогаем с формулировкой."
	return "Народ временно думает сам. Мы над этим работаем."
