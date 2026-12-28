extends Panel
## Province card: a window that jumps out of the clicked province and shows what
## is going on in it (not the empire-wide totals).

signal dismissed

@onready var region_name: Label = %RegionName
@onready var owner_label: Label = %OwnerLabel
@onready var garrison_label: Label = %GarrisonLabel
@onready var population_label: Label = %PopulationLabel
@onready var object_label: Label = %ObjectLabel
@onready var gives_label: Label = %GivesLabel
@onready var loyalty_caption: Label = $Facts/LoyaltyRow/LoyaltyCaption
@onready var loyalty_label: Label = %LoyaltyLabel
@onready var loyalty_meter: ProgressBar = %LoyaltyMeter

var _zoom: WinZoom
var _origin := Rect2()
var _region = null


func _ready():
	visible = false
	%CloseButton.pressed.connect(hide_card)
	get_viewport().size_changed.connect(_arrange)
	_arrange()


const HEIGHT := 342.0


## Wide: in the right corner. Tall: right above the console.
func _arrange():
	if ScreenLayout.is_tall(get_viewport_rect().size):
		ScreenLayout.put(self, [0, 12], [1, -ScreenLayout.CONSOLE_TALL - HEIGHT], [1, -12], [1, -ScreenLayout.CONSOLE_TALL])
	else:
		ScreenLayout.put(self, [1, -316], [0, 16], [1, -16], [0, 16 + HEIGHT])


## The part of the map no window covers while the card is open.
func free_map() -> Rect2:
	var screen := get_viewport_rect().size
	if ScreenLayout.is_tall(screen):
		return Rect2(0, 140, screen.x, screen.y - 140 - HEIGHT - ScreenLayout.CONSOLE_TALL)
	return Rect2(0, 50, screen.x - 328, screen.y - 50 - ScreenLayout.CONSOLE_WIDE)


## from: the clicked province on the screen. An open card keeps the old
## province until the frame arrives, so the change is seen.
func show_region(region, from := Rect2()):
	_stop_zoom()
	_origin = from if from.has_area() else WinZoom.origin_for(self)
	_zoom = WinZoom.play(get_parent(), _origin, WinZoom.rect_of(self), func():
		_fill(region)
		visible = true)


## The province shown may have changed hands.
func refresh():
	if visible and _region != null:
		_fill(_region)


func _fill(region):
	_region = region
	region_name.text = region.region_name
	var fits: bool = region.region_name.length() * UiStyle.TEXT_BIG / 2 <= region_name.size.x
	region_name.add_theme_font_size_override("font_size", UiStyle.TEXT_BIG if fits else UiStyle.TEXT)
	owner_label.text = region.owner_name + (", изоляция" if region.region_name in GameState.isolated else "")
	garrison_label.text = region.garrison if region.garrison != "" else "нет"
	population_label.text = group_thousands(region.population)
	var object := MapObjects.of(region.name)
	object_label.text = object.get("name", "")
	object_label.add_theme_color_override("font_color", UiStyle.INK if region.is_roman() else UiStyle.ROSE_DEEP)
	var gives := Consequences.describe(object.get("gives", {})) + " за ход"
	if object.get("part", false):
		gives += "\nЧасть Великого лазера"
	gives_label.text = gives
	# Rome counts the loyalty of its provinces, and the defence of the others.
	var roman: bool = region.is_roman()
	loyalty_caption.text = "Лояльность" if roman else "Оборона"
	if roman:
		loyalty_label.text = "%d%%" % region.loyalty
		loyalty_meter.value = region.loyalty
	else:
		var full := maxi(1, object.get("defence", 1))
		loyalty_label.text = "%d из %d" % [region.defence, full]
		loyalty_meter.value = 100.0 * region.defence / full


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
