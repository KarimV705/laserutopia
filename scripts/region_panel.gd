extends Panel
## Province card: slides in from the right edge when a province is clicked and
## shows what is going on in that province (not the empire-wide totals).
## Picking another province swaps the card out and back in.

signal dismissed

const SLIDE_TIME := 0.25
const SWAP_TIME := 0.16

@onready var region_name: Label = %RegionName
@onready var owner_label: Label = %OwnerLabel
@onready var garrison_label: Label = %GarrisonLabel
@onready var population_label: Label = %PopulationLabel
@onready var loyalty_label: Label = %LoyaltyLabel
@onready var loyalty_meter: ProgressBar = %LoyaltyMeter

var _tween: Tween
var _rest_left := 0.0
var _rest_right := 0.0


func _ready():
	_rest_left = offset_left
	_rest_right = offset_right
	visible = false
	%CloseButton.pressed.connect(hide_card)


func show_region(region):
	if not visible:
		_fill(region)
		visible = true
		_slide(true)
		return
	# Another province while the card is open: the card slides out with the
	# old one and comes back with the new, so the change is seen.
	if _tween:
		_tween.kill()
	var width := _rest_right - _rest_left
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC)
	_tween.set_ease(Tween.EASE_IN).set_parallel()
	_tween.tween_property(self, "offset_left", _rest_left + width + 40, SWAP_TIME)
	_tween.tween_property(self, "offset_right", _rest_right + width + 40, SWAP_TIME)
	_tween.chain().tween_callback(_fill.bind(region))
	_tween.chain().set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "offset_left", _rest_left, SWAP_TIME)
	_tween.parallel().tween_property(self, "offset_right", _rest_right, SWAP_TIME)


func _fill(region):
	region_name.text = region.region_name
	owner_label.text = region.owner_name
	garrison_label.text = region.garrison if region.garrison != "" else "нет"
	population_label.text = group_thousands(region.population)
	loyalty_label.text = "%d%%" % region.loyalty
	loyalty_meter.value = region.loyalty


func hide_card():
	if visible:
		_slide(false)
		dismissed.emit()


func _slide(showing: bool):
	if _tween:
		_tween.kill()
	var width := _rest_right - _rest_left
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC)
	if showing:
		offset_left = _rest_left + width + 40
		offset_right = _rest_right + width + 40
		_tween.set_ease(Tween.EASE_OUT)
		_tween.tween_property(self, "offset_left", _rest_left, SLIDE_TIME)
		_tween.tween_property(self, "offset_right", _rest_right, SLIDE_TIME)
	else:
		_tween.set_ease(Tween.EASE_IN)
		_tween.tween_property(self, "offset_left", _rest_left + width + 40, SLIDE_TIME)
		_tween.tween_property(self, "offset_right", _rest_right + width + 40, SLIDE_TIME)
		_tween.chain().tween_callback(func(): visible = false)


static func group_thousands(value: int) -> String:
	var digits := str(absi(value))
	var result := ""
	while digits.length() > 3:
		result = " " + digits.right(3) + result
		digits = digits.left(-3)
	return ("-" if value < 0 else "") + digits + result
