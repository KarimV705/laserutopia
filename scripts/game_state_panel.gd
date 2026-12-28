extends Panel
## Console along the bottom of the screen, in two tiers. Big keys bookend it:
## Аудит on the left, Завершить ход on the right. Between them the strip of
## the empire's resources and Caesar's energy, with the Указ, Донесения
## and История tabs on top of it. Badges show where Caesar is needed. The turn and date sit in a chip at the top of the screen.

## The turn is over and its decrees have been shown.
signal turn_shown

@onready var order_panel = $"../../../CanvasLayer/OrderPanel"
@onready var audit_panel = $"../../../CanvasLayer/AuditPanel"
@onready var news_panel = $"../../../CanvasLayer/NewsPanel"
@onready var history_panel = $"../../../CanvasLayer/HistoryPanel"
@onready var resources_row: HBoxContainer = %Resources
@onready var energy_row: HBoxContainer = %Energy

var _value_labels := {}
var _delta_labels := {}
## Key -> its AttentionBadge.
var _badges := {}
## Shows the decrees at work when a turn ends; set by WorldMap.
var playback: TurnPlayback
## The numbers on the console while it does: they change one by one.
var _counting := {}


func _ready():
	%AuditButton.pressed.connect(audit_panel.open)
	%OrderButton.pressed.connect(order_panel.open)
	%ReportsButton.pressed.connect(func():
		Sfx.play("printer")
		news_panel.open())
	%HistoryButton.pressed.connect(history_panel.open)
	%NextTurnButton.pressed.connect(_on_next_turn_pressed)
	for key in [%OrderButton, %ReportsButton, %HistoryButton, %NextTurnButton]:
		_badges[key] = AttentionBadge.on(key)

	_build_resources()
	get_viewport().size_changed.connect(_arrange)
	_arrange()
	GameState.energy_changed.connect(update_display)
	GameState.reports_changed.connect(update_display)
	GameState.orders_changed.connect(_update_badges)
	GameState.notices_changed.connect(_update_badges)
	update_display()

	DebugMenu.add("Ход", "Завершить ход", _on_next_turn_pressed)
	DebugMenu.add("Ход", "Прожить 5 ходов", _debug_turns.bind(5))
	DebugMenu.add("Ход", "Полная энергия", _debug_energy.bind(GameState.ENERGY_PER_TURN))
	DebugMenu.add("Ход", "Энергия на нуле", _debug_energy.bind(0))
	DebugMenu.add("Ресурсы", "Всё +10%", _debug_resources.bind(1.1))
	DebugMenu.add("Ресурсы", "Всё −10%", _debug_resources.bind(0.9))


## Turns with random decrees, some of them absurd, to fill the history.
func _debug_turns(count: int):
	for i in count:
		for j in randi_range(1, GameState.ENERGY_PER_TURN):
			GameState.add_order(DecreeBook.random(randf() < 0.3))
		GameState.next_turn()
	update_display()


func _debug_energy(value: int):
	GameState.energy = value
	GameState.energy_changed.emit()


func _debug_resources(factor: float):
	for id in GameState.resources:
		GameState.resources[id] = roundi(GameState.resources[id] * factor)
	update_display()


## Wide: the strip between the two big keys. Tall: tabs, strip, energy and the
## big keys under one another, across the whole width.
func _arrange():
	var tall := ScreenLayout.is_tall(get_viewport_rect().size)
	offset_top = -ScreenLayout.CONSOLE_TALL if tall else -ScreenLayout.CONSOLE_WIDE
	# Tall: one solid plate, or scraps of the map show between its rows.
	theme_type_variation = &"Console" if tall else &"Well"
	mouse_filter = MOUSE_FILTER_STOP if tall else MOUSE_FILTER_IGNORE
	if tall:
		ScreenLayout.put($Tabs, [0, 14], [0, 12], [1, -14], [0, 60])
		ScreenLayout.put($Strip, [0, 12], [0, 60], [1, -12], [0, 152])
		ScreenLayout.put(%AuditButton, [0, 12], [0, 160], [0, 172], [0, 224])
		ScreenLayout.put(%NextTurnButton, [0, 180], [0, 160], [1, -12], [0, 224])
	else:
		ScreenLayout.put($Tabs, [0, 206], [0, 12], [1, -222], [0, 52])
		ScreenLayout.put($Strip, [0, 204], [0, 52], [1, -220], [0, 108])
		ScreenLayout.put(%AuditButton, [0, 12], [0, 12], [0, 196], [0, 108])
		ScreenLayout.put(%NextTurnButton, [1, -208], [0, 12], [1, -12], [0, 108])
	%NextTurnButton.text = "Завершить ход" if tall else "Завершить\nход"
	$Strip/Row.vertical = tall
	$Strip/Row.add_theme_constant_override("separation", 2 if tall else 8)
	$Strip/Row/RuleRight.visible = not tall
	$Strip/Row/RuleBelow.visible = tall
	resources_row.size_flags_vertical = SIZE_EXPAND_FILL


func _build_resources():
	# Read-outs in one line, split by hairlines: icon, value, trend.
	for i in GameState.RESOURCES.size():
		var info: Dictionary = GameState.RESOURCES[i]
		if i > 0:
			var rule := VSeparator.new()
			rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
			resources_row.add_child(rule)
		# Read-outs share the free width equally, so the hairlines stay evenly
		# spaced on any screen and the row never pushes past its edges.
		var item := HBoxContainer.new()
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.alignment = BoxContainer.ALIGNMENT_CENTER
		item.add_theme_constant_override("separation", 6)
		item.tooltip_text = info["name"]
		item.mouse_filter = Control.MOUSE_FILTER_PASS

		var icon := TextureRect.new()
		icon.texture = PixelIcons.texture(info["id"], UiStyle.INK)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(icon)
		var value := _label("", "ResourceValue")
		var delta := _label("", "DeltaFlat")
		item.add_child(value)
		item.add_child(delta)

		resources_row.add_child(item)
		_value_labels[info["id"]] = value
		_delta_labels[info["id"]] = delta


func _label(text: String, variation: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _on_next_turn_pressed():
	if playback == null or playback.playing:
		return
	_counting = GameState.resources.duplicate()
	_update_badges()
	GameState.next_turn()
	await playback.play(GameState.reports)
	_counting = {}
	Sfx.play("turn")
	update_display()
	turn_shown.emit()


## A decree has done its work: the numbers follow.
func count(change: Dictionary):
	for id in change:
		_counting[id] = _counting.get(id, 0) + change[id]
		_value_labels[id].text = str(_counting[id])
		_delta_labels[id].text = "▲" if change[id] > 0 else "▼"
		_delta_labels[id].theme_type_variation = "DeltaUp" if change[id] > 0 else "DeltaDown"
		var blink := create_tween()
		for alpha in [0.2, 1.0, 0.2, 1.0]:
			blink.tween_callback(_value_labels[id].set_modulate.bind(Color(1, 1, 1, alpha)))
			blink.tween_interval(0.1)


func update_display():
	if not _counting.is_empty():
		return
	%Date.text = GameState.get_date_string()
	%TurnNumber.text = "Ход " + Roman.numeral(GameState.current_turn)

	for info in GameState.RESOURCES:
		var id: String = info["id"]
		var delta := GameState.resource_delta(id)
		_value_labels[id].text = str(GameState.resources[id])
		var delta_label: Label = _delta_labels[id]
		if delta > 0:
			delta_label.text = "▲"
			delta_label.theme_type_variation = "DeltaUp"
		elif delta < 0:
			delta_label.text = "▼"
			delta_label.theme_type_variation = "DeltaDown"
		else:
			delta_label.text = ""
			delta_label.theme_type_variation = "DeltaFlat"

	_update_energy()
	_update_badges()


## Leads through the turn: read the reports, then issue decrees, then end it.
func _update_badges():
	if not _counting.is_empty():
		for key in _badges:
			_badges[key].text = ""
		return
	var unread := GameState.unread_reports()
	_badges[%ReportsButton].text = str(unread) if unread > 0 else ""
	_badges[%HistoryButton].text = "!" if GameState.history_unread else ""
	_badges[%OrderButton].text = "!" if unread == 0 and GameState.energy > 0 and GameState.pending_orders.is_empty() else ""
	_badges[%NextTurnButton].text = "!" if unread == 0 and GameState.energy == 0 else ""


# One square per point of energy: filled while it lasts, hollow once spent.
func _update_energy():
	while energy_row.get_child_count() < GameState.ENERGY_PER_TURN:
		energy_row.add_child(_label("■", "EnergyToken"))
	for i in energy_row.get_child_count():
		energy_row.get_child(i).text = "■" if i < GameState.energy else "□"
	energy_row.tooltip_text = "Энергия Цезаря: %d из %d. Аудит и указ стоят по 1 энергии." % [GameState.energy, GameState.ENERGY_PER_TURN]
