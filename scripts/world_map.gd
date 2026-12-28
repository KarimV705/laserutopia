extends Node2D
## Map data lives here as 2D nodes (Regions, Lands, Water); Map3D draws it in 3D.

@onready var map_3d: Map3D = $"../Map3D"
@onready var region_panel = $UI/RegionPanel
@onready var menu_panel = $"../CanvasLayer/MenuPanel"
@onready var blocker = $"../CanvasLayer/Blocker"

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
	GameState.turn_advanced.connect(map_3d.pass_night)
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


## The frontier moves in the morning light, once the night of the turn is over.
func _on_borders_changed():
	await get_tree().create_timer(map_3d.NIGHT_TIME * 0.8).timeout
	var changed: Array = map_3d.update_owners()
	if changed.is_empty():
		return
	Sfx.play("stamp")
	region_panel.refresh()
	if not blocker.visible:
		map_3d.bring_into(changed[0], region_panel.free_map())


func _add_debug_keys():
	DebugMenu.add("Карта", "Захватить соседа", _debug_take)
	for hour in [["Утро", 0.25], ["Полдень", 0.5], ["Закат", 0.8], ["Ночь", 0.0]]:
		DebugMenu.add("Сутки", hour[0], func(): map_3d.time_of_day = hour[1])
	var usual := map_3d.day_length
	DebugMenu.add("Сутки", "Стоп / пуск времени", func():
		map_3d.day_length = usual if is_inf(map_3d.day_length) else INF)
	DebugMenu.add("Имя", "Спросить имя заново", _ask_name.bind(func(): pass))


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
