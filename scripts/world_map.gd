extends Node2D
## Map data lives here as 2D nodes (Regions, Lands, Water); Map3D draws it in 3D.

## Interface scale on touch screens, so text stays readable on a phone.
@onready var map_3d: Map3D = $"../Map3D"
@onready var region_panel = $UI/RegionPanel


func _ready():
	var regions := $Regions.get_children().filter(func(node): return node is Region)
	map_3d.build(regions, $Lands.get_children(), $Water/Lakes.get_children(), $Water/Rivers.get_children(),
			$Borders.get_children(), $Borders.get_meta("map_rect", Rect2()))
	for layer in [$Regions, $Lands, $Water, $Borders]:
		layer.visible = false
	map_3d.region_clicked.connect(_on_region_selected)
	region_panel.dismissed.connect(_clear_selection)
	GameState.regions = regions
	_setup_touch_screen()


## Phones get the same interface as computers (one layout at 1280×720, scaled
## to the screen), and a request to turn the phone when it is held upright.
func _setup_touch_screen():
	if not DisplayServer.is_touchscreen_available():
		return
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var veil := ColorRect.new()
	veil.color = UiStyle.FACE
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(veil)
	var label := Label.new()
	label.text = "Поверните устройство\nгоризонтально"
	label.theme = preload("res://ui/roman_theme.tres")
	label.theme_type_variation = &"TitleLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.add_child(label)
	var update := func():
		var size := get_viewport().get_visible_rect().size
		layer.visible = size.y > size.x
	get_viewport().size_changed.connect(update)
	update.call()


func _on_region_selected(region: Region):
	region_panel.show_region(region)
	map_3d.set_selected(region)


func _clear_selection():
	map_3d.set_selected(null)
