extends Node2D
## Map data lives here as 2D nodes (Regions, Lands, Water); Map3D draws it in 3D.

@onready var map_3d: Map3D = $"../Map3D"
@onready var region_panel = $UI/RegionPanel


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
	get_viewport().size_changed.connect(_arrange)
	_arrange()


## The date: a chip in the middle, or a line across the top of a tall window.
func _arrange():
	if ScreenLayout.is_tall(get_viewport_rect().size):
		ScreenLayout.put($UI/Clock, [0, 12], [0, 12], [1, -12], [0, 44])
	else:
		ScreenLayout.put($UI/Clock, [0.5, -150], [0, 16], [0.5, 150], [0, 44])


func _on_region_selected(region: Region):
	region_panel.show_region(region, map_3d.screen_rect(region))
	map_3d.set_selected(region)
	map_3d.bring_into(region, region_panel.free_map())


func _clear_selection():
	map_3d.set_selected(null)
