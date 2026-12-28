class_name AudienceScene
extends Control
## The picture of an audience: the place and the bust of the official before it,
## two screen pixels for one of the picture. The bust gathers out of blocks
## (portrait.gdshader) and nods while it talks.

const PIXEL := 2.0
const GATHER := preload("res://shaders/portrait.gdshader")
const GATHER_TIME := 0.8

## The bust is up on every other tick of the speech.
var nod := false:
	set(value):
		nod = value
		_arrange()

var _place := TextureRect.new()
var _bust := TextureRect.new()
var _face := ""
var _scene := ""
var _tween: Tween


func _init():
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	for picture in [_place, _bust]:
		picture.texture_filter = TEXTURE_FILTER_NEAREST
		picture.stretch_mode = TextureRect.STRETCH_SCALE
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(picture)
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
	_arrange()
	if other:
		if _tween:
			_tween.kill()
		_bust.material.set_shader_parameter("gathered", 0.0)
		_tween = create_tween()
		_tween.tween_property(_bust.material, "shader_parameter/gathered", 1.0, GATHER_TIME)


func _arrange():
	for picture in [_place, _bust]:
		if picture.texture == null:
			continue
		picture.size = picture.texture.get_size() * PIXEL
		# In the middle, on the ground.
		picture.position = Vector2((size.x - picture.size.x) / 2, size.y - picture.size.y).snapped(Vector2(PIXEL, PIXEL))
	if nod:
		_bust.position.y += PIXEL
