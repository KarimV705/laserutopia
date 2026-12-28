extends ModalPanel
## Decree window: a typed form (DecreeForm). Below it are the words for the
## blank being filled; the chosen word is typed into the form. Press a filled
## blank to choose again. «Скрепить печатью» stamps the decree, and the sheet
## flies into the «Исходящие» tray: issued for one energy, carried out when the
## turn ends. Fields follow DecreeBook (the order system of the design docs).

const FLY_STEPS := 6

@onready var form: DecreeForm = %Form
@onready var seal_button: Button = %SealButton
@onready var pick_title: Label = %PickTitle
@onready var words: GridContainer = %Words
@onready var tray_list: VBoxContainer = %TrayList
@onready var hint_label: Label = %HintLabel

var decree: Dictionary = {}
## The blank chosen by hand; otherwise the first empty one waits.
var _chosen := ""
var _busy := false
var _tall := false


func _ready():
	super()
	form.blank_pressed.connect(_on_blank_pressed)
	seal_button.pressed.connect(_on_seal_pressed)
	GameState.energy_changed.connect(_refresh)
	GameState.orders_changed.connect(_fill_tray)
	opened.connect(_refresh)
	opened.connect(_fill_tray)
	_refresh()
	_fill_tray()


func arrange(tall: bool, room: Vector2):
	_tall = tall
	var card_size := Vector2(minf(room.x, 560), minf(room.y, 780)) if tall else Vector2(860, minf(room.y, 576))
	set_card_size(card_size)
	var form_bottom := 44 + DecreeForm.LINE * 10 + 22
	if tall:
		ScreenLayout.put(form, [0, 16], [0, 44], [1, -16], [0, form_bottom])
		ScreenLayout.put(%Pick, [0, 16], [0, form_bottom + 10], [1, -16], [1, -158])
		ScreenLayout.put(%Tray, [0, 16], [1, -150], [1, -16], [1, -46])
	else:
		ScreenLayout.put(form, [0, 16], [0, 44], [1, -300], [0, form_bottom])
		ScreenLayout.put(%Pick, [0, 16], [0, form_bottom + 10], [1, -300], [1, -46])
		ScreenLayout.put(%Tray, [1, -288], [0, 44], [1, -16], [1, -46])
	# Wide: at the foot of the form, right of the signature. Tall: beside the
	# tray's title, as the form is too narrow for both.
	if tall:
		ScreenLayout.put(seal_button, [1, -200], [1, -146], [1, -20], [1, -106])
	else:
		ScreenLayout.put(seal_button, [1, -488], [0, form_bottom - 52], [1, -310], [0, form_bottom - 12])
	words.columns = 3 if tall else 4
	# Tall: the slips start below the seal key, which shares the tray's top.
	$Card/Tray/Scroll.offset_top = 48 if tall else 34
	ScreenLayout.put(hint_label, [0, 3], [1, -41], [1, -3], [1, -3])


func _waiting() -> String:
	var fields := DecreeBook.fields(decree)
	for field in fields:
		if field[0] == _chosen:
			return _chosen
	for field in fields:
		if String(decree.get(field[0], "")).is_empty():
			return field[0]
	return ""


func _refresh():
	if not is_node_ready():
		return
	var waiting := _waiting()
	form.show_decree(decree, waiting, GameState.decrees_issued + 1)

	for child in words.get_children():
		child.queue_free()
	var field: Array = []
	for f in DecreeBook.fields(decree):
		if f[0] == waiting:
			field = f
	if field.is_empty():
		pick_title.text = "Указ составлен. Нажмите на строку бланка, чтобы исправить её."
	else:
		pick_title.text = field[1]
		for word in field[2]:
			var block := DecreeBlock.create(field[0], word)
			block.draggable = false
			block.custom_minimum_size.x = 0
			block.picked.connect(_on_word_picked.bind(field[0]))
			words.add_child(block)

	var conflict := DecreeBook.conflict(decree, GameState.pending_orders)
	var complete := DecreeBook.is_complete(decree)
	seal_button.disabled = _busy or not complete or not conflict.is_empty() or GameState.energy <= 0
	if GameState.energy <= 0:
		hint_label.text = "> Энергия на этот ход исчерпана"
	elif not conflict.is_empty():
		hint_label.text = "> " + conflict
	elif not decree.has("action"):
		hint_label.text = "> Выберите действие. Указ стоит 1 энергию ■"
	elif not complete:
		hint_label.text = "> Осталось указать: " + ", ".join(DecreeBook.missing(decree).map(
				func(m): return String(m).get_slice(",", 0).to_lower()))
	else:
		hint_label.text = "> Указ готов. Скрепите его печатью: 1 энергия ■"


func _fill_tray():
	for child in tray_list.get_children():
		child.queue_free()
	if GameState.pending_orders.is_empty():
		var empty := Label.new()
		empty.text = "Пока пусто. Изданные указы лягут сюда и исполнятся в конце хода."
		empty.theme_type_variation = "SmallText"
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tray_list.add_child(empty)
		return
	for order in GameState.pending_orders:
		var slip := Label.new()
		slip.text = "Указ № %s\n%s" % [Roman.numeral(order["number"]), DecreeBook.describe(order)]
		slip.theme_type_variation = "BodyText"
		slip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tray_list.add_child(slip)


func _on_blank_pressed(key: String):
	if _busy:
		return
	_chosen = key
	Sfx.play("select")
	_refresh()


func _on_word_picked(_data: Dictionary, key: String):
	if _busy:
		return
	decree = DecreeBook.put(decree, key, _data["text"])
	_chosen = ""
	_refresh()


func _on_seal_pressed():
	if _busy or not DecreeBook.is_complete(decree):
		return
	_busy = true
	_refresh()
	# The seal falls in four steps, then the sheet flies into the tray.
	var tween := create_tween()
	tween.tween_method(func(t): form.stamp = snappedf(t, 0.25), 0.0, 1.0, 0.3)
	tween.tween_callback(Sfx.play.bind("stamp"))
	tween.tween_interval(0.45)
	tween.tween_callback(Sfx.play.bind("paper"))
	var start := form.position
	var goal: Vector2 = %Tray.position + %Tray.size / 2 - form.size * 0.1
	tween.tween_method(func(t): _fly(start, goal, snappedf(t, 1.0 / FLY_STEPS)), 0.0, 1.0, 0.36)
	tween.tween_callback(_issue.bind(start))


func _fly(start: Vector2, goal: Vector2, t: float):
	form.scale = Vector2.ONE * lerpf(1.0, 0.2, t)
	form.position = start.lerp(goal, t).floor()
	form.modulate.a = 1.0 - t * 0.7


func _issue(start: Vector2):
	GameState.add_order(decree)
	decree = {}
	_chosen = ""
	form.reset()
	form.scale = Vector2.ONE
	form.position = start
	form.modulate.a = 1.0
	_busy = false
	_refresh()
