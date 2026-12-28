extends Node2D
## Map data lives here as 2D nodes (Regions, Lands, Water); Map3D draws it in 3D.

@onready var map_3d: Map3D = $"../Map3D"
@onready var region_panel = $UI/RegionPanel
@onready var menu_panel = $"../CanvasLayer/MenuPanel"
@onready var console = $UI/GameStatePanel
@onready var blocker = $"../CanvasLayer/Blocker"

var playback: TurnPlayback
var _boot_layer: CanvasLayer


func _ready():
	if get_viewport() is Window:
		ScreenLayout.follow(get_window())
	var regions := $Regions.get_children().filter(func(node): return node is Region)
	map_3d.build(regions, $Lands.get_children(), $Water/Lakes.get_children(), $Water/Rivers.get_children(),
			$Borders.get_children(), $Borders.get_meta("map_rect", Rect2()))
	for layer in [$Regions, $Lands, $Water, $Borders]:
		layer.visible = false
	map_3d.region_clicked.connect(_on_region_selected)
	region_panel.dismissed.connect(_clear_selection)
	GameState.regions = regions
	GameState.borders_changed.connect(_on_borders_changed)
	GameState.turn_advanced.connect(_on_turn_advanced)
	playback = TurnPlayback.new(map_3d)
	var stage := CanvasLayer.new()
	stage.layer = 3
	add_child(stage)
	stage.add_child(playback)
	console.playback = playback
	console.turn_shown.connect(_on_turn_shown)
	playback.changed.connect(console.count)
	$UI/MenuButton.pressed.connect(menu_panel.open)
	menu_panel.new_game.connect(_on_new_game)
	menu_panel.closed.connect(func():
		$UI.visible = true
		_show_debug_menu())
	_boot(regions.filter(func(region): return region.playable).size())
	get_viewport().size_changed.connect(_arrange)
	_arrange()
	_add_debug_keys()


## The self-test of the machine, then the menu over the bare map, then the game.
func _boot(provinces: int):
	DebugMenu.available = false
	$UI.visible = false
	blocker.visible = true
	_boot_layer = CanvasLayer.new()
	_boot_layer.layer = 50
	add_child(_boot_layer)
	var screen := BootScreen.new(provinces)
	_boot_layer.add_child(screen)
	screen.finished.connect(func():
		screen.queue_free()
		if GameState.caesar_name.is_empty():
			_ask_name(menu_panel.open)
		else:
			_boot_layer.queue_free()
			menu_panel.open())


## Covers the screen with the DOS terminal until the player has a name.
func _ask_name(then: Callable):
	DebugMenu.available = false
	if not is_instance_valid(_boot_layer) or _boot_layer.is_queued_for_deletion():
		_boot_layer = CanvasLayer.new()
		_boot_layer.layer = 50
		add_child(_boot_layer)
	var screen := NameScreen.new()
	_boot_layer.add_child(screen)
	screen.chosen.connect(func():
		_boot_layer.queue_free()
		then.call()
		_show_debug_menu())


## A new game belongs to a new Caesar, or to the same one if the name stays.
func _on_new_game():
	region_panel.hide_card()
	_ask_name(func(): pass)


## Straight to the game, for tests.
func skip_boot():
	_boot_layer.free()
	blocker.visible = false
	$UI.visible = true
	_show_debug_menu()


## Only over the game itself: the boot and name screens take every key.
func _show_debug_menu():
	var booting := is_instance_valid(_boot_layer) and not _boot_layer.is_queued_for_deletion()
	DebugMenu.available = $UI.visible and not booting


## A turn without the show (a new game, tests): the map follows at once.
func _on_turn_advanced():
	if not playback.playing and console._counting.is_empty():
		_on_turn_shown()


func _on_borders_changed():
	if console._counting.is_empty():
		map_3d.update_owners()
		region_panel.refresh()


## The night runs by and it is morning.
func _on_turn_shown():
	map_3d.update_owners()
	region_panel.refresh()
	map_3d.pass_night()


func _add_debug_keys():
	DebugMenu.add("Карта", "Захватить соседа", _debug_take)
	DebugMenu.add("Указ", "Анимации всех указов", _debug_show_all)
	for hour in [["Утро", 0.25], ["Полдень", 0.5], ["Закат", 0.8], ["Ночь", 0.0]]:
		DebugMenu.add("Сутки", hour[0], func(): map_3d.time_of_day = hour[1])
	var usual := map_3d.day_length
	DebugMenu.add("Сутки", "Стоп / пуск времени", func():
		map_3d.day_length = usual if is_inf(map_3d.day_length) else INF)
	DebugMenu.add("Имя", "Спросить имя заново", _ask_name.bind(func(): pass))


## Every decree there is, acted out without any effect.
func _debug_show_all():
	if playback.playing:
		return
	var reports := []
	for action in DecreeBook.ACTIONS.keys() + ["Собрать", "Назначить"]:
		reports.append(debug_report(action))
	reports.append({"income": true, "change": Consequences.income(GameState)})
	console._counting = GameState.resources.duplicate()
	await playback.play(reports)
	console._counting = {}
	console.update_display()


## A made-up report on a decree of this kind, for tests.
func debug_report(action: String) -> Dictionary:
	var decree := {"glitch": true} if not DecreeBook.ACTIONS.has(action) else {}
	decree = DecreeBook.put(decree, "action", action)
	while not DecreeBook.is_complete(decree):
		for field in DecreeBook.fields(decree):
			if String(decree.get(field[0], "")).is_empty():
				decree = DecreeBook.put(decree, field[0], field[2].pick_random() if not field[2].is_empty() else "Африка")
				break
	decree["number"] = 1
	var act := {"lit": randf() < 0.5, "home": "Нумидия", "before": 3, "after": 1}
	return {"order": decree, "act": act, "stamp": "Исполнено", "change": {"treasury": -100, "support": 2}}


## The weakest province at the frontier falls to Rome.
func _debug_take():
	var near := GameState.regions.filter(func(region):
		return region.playable and not region.is_roman() and GameState.regions.any(func(other):
			return other.is_roman() and other.playable and String(region.name) in other.neighbours))
	near.sort_custom(func(a, b): return a.defence < b.defence)
	if near.is_empty():
		return
	near[0].owner_name = near[0].ROME
	near[0].defence = 0
	near[0].loyalty = Consequences.LOYALTY_OF_THE_TAKEN
	GameState.borders_changed.emit()


## The date: a chip in the middle, or a line across the top of a tall window.
func _arrange():
	if ScreenLayout.is_tall(get_viewport_rect().size):
		ScreenLayout.put($UI/Clock, [0, 12], [0, 12], [1, -92], [0, 44])
		ScreenLayout.put($UI/MenuButton, [1, -84], [0, 12], [1, -12], [0, 44])
	else:
		ScreenLayout.put($UI/Clock, [0.5, -190], [0, 16], [0.5, 150], [0, 48])
		ScreenLayout.put($UI/MenuButton, [0.5, 154], [0, 16], [0.5, 222], [0, 48])


func _on_region_selected(region: Region):
	Sfx.play("select")
	region_panel.show_region(region, map_3d.screen_rect(region))
	map_3d.set_selected(region)
	map_3d.bring_into(region, region_panel.free_map())


func _clear_selection():
	map_3d.set_selected(null)
