extends Node2D

func _ready():
	for region in $Regions.get_children():
		if region.has_signal("selected"):
			region.selected.connect(_on_region_selected)

func _on_region_selected(region):
	print("Выбран регион: ", region.region_name)

	$UI/RegionPanel/RegionName.text = region.region_name
	$UI/RegionPanel/Population.text = "Population: " + str(region.population)
	$UI/RegionPanel/MilitaryStrength.text = "Military: " + str(region.military_strength)
	$UI/RegionPanel/Loyalty.text = "Loyalty: " + str(region.loyalty)

	for other_region in $Regions.get_children():
		if other_region is Area2D:
			other_region.is_selected = other_region == region
			other_region.update_visual()
