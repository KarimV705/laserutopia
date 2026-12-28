class_name AudienceScene
extends Control
## The picture of an audience: the place and the bust of the official before it,
## two screen pixels for one of the picture. Both pictures are 256×192 and lie one
## on the other. The bust gathers out of blocks (portrait.gdshader) and nods while
## it talks; a head without a body hangs in the air and sways over its shadow.

const PIXEL := 2.0
const GATHER := preload("res://shaders/portrait.gdshader")
const GATHER_TIME := 0.8
## How far a head sways, in pixels of the picture, and how long it takes.
const SWAY := 3.0
const SWAY_TIME := 4.0

## The bust is up on every other tick of the speech.
var nod := false:
	set(value):
		nod = value
		_arrange()

var _place := TextureRect.new()
var _shadow := TextureRect.new()
var _bust := TextureRect.new()
var _sways := false
var _sway := 0.0
var _face := ""
var _scene := ""
var _tween: Tween


func _init():
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	for picture in [_place, _shadow, _bust]:
		picture.texture_filter = TEXTURE_FILTER_NEAREST
		picture.stretch_mode = TextureRect.STRETCH_SCALE
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(picture)
	_shadow.texture = load("res://ui/portraits/shadow.png")
	_bust.material = ShaderMaterial.new()
	_bust.material.shader = GATHER
	_bust.material.set_shader_parameter("screen_color", Color(UiStyle.INK, 0.0))
	resized.connect(_arrange)


## face: a picture of ui/portraits, "" for nobody; scene: one of ui/scenes.
func show_face(face: String, scene: String):
	if face == _face and scene == _scene:
		return
	var other := face != _face
	_face = face
	_scene = scene
	_place.texture = load("res://ui/scenes/%s.png" % scene)
	_bust.texture = load("res://ui/portraits/%s.png" % face) if face != "" else null
	_sways = face in Officials.IN_THE_AIR
	_shadow.visible = _sways
	_arrange()
	if other:
		if _tween:
			_tween.kill()
		_bust.material.set_shader_parameter("gathered", 0.0)
		_tween = create_tween()
		_tween.tween_property(_bust.material, "shader_parameter/gathered", 1.0, GATHER_TIME)


func _process(_delta):
	var way := 0.0
	if _sways and is_visible_in_tree():
		way = roundf(sin(Time.get_ticks_msec() / 1000.0 * TAU / SWAY_TIME) * SWAY - SWAY / 2) * PIXEL
	if way != _sway:
		_sway = way
		_arrange()


func _arrange():
	for picture in [_place, _shadow, _bust]:
		if picture.texture == null:
			continue
		picture.size = picture.texture.get_size() * PIXEL
		# In the middle, on the ground.
		picture.position = Vector2((size.x - picture.size.x) / 2, size.y - picture.size.y).snapped(Vector2(PIXEL, PIXEL))
	_bust.position.y += _sway + (PIXEL if nod else 0.0)
