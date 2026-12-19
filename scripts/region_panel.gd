extends Panel
## Province card: a window that jumps out of the clicked province and shows what
## is going on in it (not the empire-wide totals).

signal dismissed

@onready var region_name: Label = %RegionName
@onready var owner_label: Label = %OwnerLabel
@onready var garrison_label: Label = %GarrisonLabel
@onready var population_label: Label = %PopulationLabel
@onready var loyalty_label: Label = %LoyaltyLabel
@onready var loyalty_meter: ProgressBar = %LoyaltyMeter

var _zoom: WinZoom
var _origin := Rect2()


func _ready():
	visible = false
	%CloseButton.pressed.connect(hide_card)


## from: the clicked province on the screen. An open card keeps the old
## province until the frame arrives, so the change is seen.
func show_region(region, from := Rect2()):
	_stop_zoom()
	_origin = from if from.has_area() else WinZoom.origin_for(self)
	_zoom = WinZoom.play(get_parent(), _origin, WinZoom.rect_of(self), func():
		_fill(region)
		visible = true)


func _fill(region):
	region_name.text = region.region_name
	var fits: bool = region.region_name.length() * UiStyle.TEXT_BIG / 2 <= region_name.size.x
	region_name.add_theme_font_size_override("font_size", UiStyle.TEXT_BIG if fits else UiStyle.TEXT)
	owner_label.text = region.owner_name
	garrison_label.text = region.garrison if region.garrison != "" else "нет"
	population_label.text = group_thousands(region.population)
	loyalty_label.text = "%d%%" % region.loyalty
	loyalty_meter.value = region.loyalty


func hide_card():
	_stop_zoom()
	if visible:
		visible = false
		_zoom = WinZoom.play(get_parent(), WinZoom.rect_of(self), _origin)
	dismissed.emit()


func _stop_zoom():
	if is_instance_valid(_zoom):
		_zoom.queue_free()
	_zoom = null


static func group_thousands(value: int) -> String:
	var digits := str(absi(value))
	var result := ""
	while digits.length() > 3:
		result = " " + digits.right(3) + result
		digits = digits.left(-3)
	return ("-" if value < 0 else "") + digits + result
