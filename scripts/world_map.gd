extends Node2D

func _ready():
	for region in $Regions.get_children():
		if region.has_signal("selected"):
			region.selected.connect(_on_region_selected)

func _on_region_selected(region):
	print("Выбран регион: ", region.region_name)

	$UI/RegionPanel.visible = true
	$UI/RegionPanel/RegionName.text = region.region_name
	$UI/RegionPanel/Population.text = "Population:  " + group_thousands(region.population)
	$UI/RegionPanel/MilitaryStrength.text = "Military strength:  " + str(region.military_strength)
	$UI/RegionPanel/Loyalty.text = "Loyalty:  " + str(region.loyalty) + "%"

	for other_region in $Regions.get_children():
		if other_region is Area2D:
			other_region.is_selected = other_region == region
			other_region.update_visual()


func group_thousands(value: int) -> String:
	var digits := str(absi(value))
	var result := ""
	while digits.length() > 3:
		result = " " + digits.right(3) + result
		digits = digits.left(-3)
	return ("-" if value < 0 else "") + digits + result
