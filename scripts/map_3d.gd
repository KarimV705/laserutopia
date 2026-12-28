class_name Map3D
extends Node3D
## Pseudo-3D strategic map. Every Region (its 2D polygons in main.tscn stay the
## source of the shape) becomes a thick slab on the sea, seen by
## a tilted perspective camera: steep when zoomed out, lower and closer when
## zoomed in. Seams between provinces glow; the frontier of Rome glows stronger.
## The player acts in Africa: it is in the clear and selectable; the lands
## around show faintly through a fog of war and cannot be selected.
##
## Controls — PC: drag with any mouse button to pan, wheel to zoom, WASD/arrows.
## Touch: one finger pans, two fingers pinch to zoom, tap selects.

signal region_clicked(region)

## 2D map pixels → 3D units.
const PX := 0.01
const SLAB_HEIGHT := 0.22
## Gap between neighbouring slabs, in map pixels.
const JOINT := 7.0
const LIFT := 0.14
const RIM_WIDTH := 5.0

const LAND_HEIGHT := 0.07
## Provinces outside Africa: shown, not playable. Lower, duller stone, faint names.
const OUTER_HEIGHT := 0.1
const OUTER_TONE := UiStyle.MAP_OUTER_TONE
const OUTER_INK := UiStyle.MAP_OUTER_INK
const WATER_COLOR := UiStyle.MAP_WATER
## Azure sea of the design document: calm and flat, so the marble reads on it.
const SEA_COLOR := UiStyle.MAP_SEA

const LAND_COLOR := UiStyle.MAP_LAND
const INK := UiStyle.INK
## Layers on top of a slab, world units above it. Thinner gaps flicker when
## the camera is far away.
const ABOVE_WATER := 0.004
const ABOVE_SHADOW := 0.006
const ABOVE_ROAD := 0.008
const ABOVE_GLOW := 0.01
const CAST_SHADOW := preload("res://shaders/cast_shadow.gdshader")
const TRACE := preload("res://shaders/circuit_trace.gdshader")
const EVENING_SCREEN := preload("res://shaders/evening_screen.gdshader")
## Outline of the selected province.
const SELECT_COLOR := UiStyle.INK
const SEAM_GLOW := preload("res://shaders/seam_glow.gdshader")
const FOG := preload("res://shaders/fog_of_war.gdshader")
## Seam light: inner borders and the frontier (limes) of Rome.
const SEAM_COLOR := UiStyle.MAP_SEAM
## Frontier of Rome: the neon rose of the design palette.
const LIMES_COLOR := UiStyle.MAP_LIMES
## Width of the light spilling over the slabs, in map pixels.
const HALO_WIDTH := 34.0
## Fog of war: cell size of the reveal map and how far it looks, world units.
const REVEAL_CELL := 0.25
const REVEAL_MAX := 10.0
const FOG_HEIGHT := 0.5
## Marble tones; above 1.0 lifts the warm marble texture toward white.
## Plain flat stone, no texture: white for Rome, a breath of lavender for
## everyone else, so ownership reads at a glance. Values over 1 make up for
## the soft lighting.
const ROME_TONE := UiStyle.MAP_ROME_TONE
## The capital: Italy, where Rome and the Capitol stand. It is not played on
## yet, but it is always in sight, in its own warm tone.
const CAPITAL_REGION := "Italia"
const CAPITAL_TONE := UiStyle.MAP_CAPITAL_TONE
## Rome on the map, in map pixels (12.48° E, 41.9° N).
const ROME_PX := Vector2(2193, 606)
const CAPITOL_SCALE := 2.2
const LANDMARK_SCALE := 0.78
const OBJECT_SCALE := 1.25
const INK_OF_OBJECT := UiStyle.INK_HOVER
## Radius of the light round an object, in map pixels.
const OBJECT_RING := 78.0
## When the night is over, on the clock of DayCycle, and how long it takes to
## get there after a turn, in seconds.
const MORNING := 0.31
const NIGHT_TIME := 3.0
## A province changes hands this slowly.
const CAPTURE_TIME := 1.2
## Fill of the selected province, so it reads apart from its neighbours.
const SELECTED_TONE := UiStyle.MAP_SELECTED_TONE
const FOREIGN_TONE := UiStyle.MAP_FOREIGN_TONE
const TONES := [1.0, 0.985, 0.97, 0.99]

## Camera angle to the ground, in degrees, fully zoomed out and fully zoomed in.
@export var tilt_far := 70.0
@export var tilt_near := 50.0
@export var distance_min := 4.0
@export var distance_max := 46.0
@export var drag_threshold := 8.0
@export var keyboard_pan_speed := 1.2
## Seconds from midnight to midnight, and the time the game starts at (0..1).
@export var day_length := 240.0
@export_range(0.0, 1.0) var time_of_day := 0.64

var camera: Camera3D

var _rig: Node3D
var _distance := 16.0
var _target_distance := 16.0
var _bounds := Rect2()
var _slabs := {}
var _sun: DirectionalLight3D
var _environment: Environment
var _evening: ShaderMaterial
var _fog_material: ShaderMaterial
var _lamp_material: StandardMaterial3D
var _lamp_glow: ShaderMaterial
var _landmark_stone: StandardMaterial3D
## Materials of the shadows cast on the ground.
var _shadows: Array[ShaderMaterial] = []
var _shadow_nodes: Array[MeshInstance3D] = []
var _shadows_seen := true
## The names, printed over the picture.
var _names: MapNames
var _since_light := 0.0
var _capitol_shadow: Array[MeshInstance3D] = []
var _capitol_shadow_material: ShaderMaterial
var _hovered = null
var _selected = null

var _pressing := false
var _dragging := false
var _press_position := Vector2.ZERO
var _press_ground := Vector3.ZERO
var _touches := {}
var _pinch_start_span := 0.0
var _pinch_start_distance := 0.0


## regions: Region nodes; lands: Polygon2D of the lands beyond the empire;
## lakes: Polygon2D; rivers: Line2D; borders: Line2D with metadata "kind"
## ("border" or "limes"); map_rect: extent of the map data. All in map pixels.
func build(regions: Array, lands: Array = [], lakes: Array = [], rivers: Array = [],
		borders: Array = [], map_rect := Rect2()):
	_setup_scene()
	for region in regions:
		_build_region(region)
	for land in lands:
		_build_land(land)
	for lake in lakes:
		_build_water(lake)
	for river in rivers:
		_build_river(river)
	for border in borders:
		_build_seam(border)
	_reveal_known_lands(regions, map_rect)
	_build_capitol()
	_build_landmarks()
	_build_objects()
	_build_roads()
	_print_names(lands)
	_apply_light()
	# Start over Roman Africa.
	var focus := Vector2.ZERO
	var count := 0
	for region in regions:
		if region.is_roman() and region.playable:
			focus += region.global_position * PX
			count += 1
	focus = focus / count if count else _bounds.get_center()
	_rig.position = Vector3(focus.x, 0, focus.y)
	_distance = 26.0
	_target_distance = _distance
	get_viewport().size_changed.connect(_fit_view)
	_fit_view()


func set_selected(region):
	if _selected == region:
		return
	var previous = _selected
	_selected = region
	_refresh(previous)
	_refresh(region)


# --- scene ---------------------------------------------------------------

func _setup_scene():
	if _rig:
		return
	_rig = Node3D.new()
	_rig.name = "CameraRig"
	add_child(_rig)

	camera = Camera3D.new()
	# A near plane this far out keeps the depth buffer fine enough for the thin
	# layers on the slabs.
	camera.near = 0.6
	camera.far = 300.0
	add_child(camera)
	camera.make_current()

	_environment = Environment.new()
	var environment := _environment
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = SEA_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	# Real shadows double the light in the Compatibility renderer (Godot 4.8) and
	# cost a lot on phones: slabs get a painted drop shadow instead.
	sun.shadow_enabled = false
	add_child(sun)
	_sun = sun

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(600, 600)
	ground.position = Vector3(22, -0.02, 24)
	ground.mesh = plane
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = SEA_COLOR
	ground_material.roughness = 1.0
	ground_material.metallic_specular = 0.0
	ground.material_override = ground_material
	add_child(ground)

	# Under the interface, over the 3D picture.
	var screen := CanvasLayer.new()
	screen.layer = -1
	add_child(screen)
	_names = MapNames.new()
	_names.camera = camera
	screen.add_child(_names)
	var evening := ColorRect.new()
	evening.material = ShaderMaterial.new()
	evening.material.shader = EVENING_SCREEN
	_evening = evening.material
	evening.mouse_filter = Control.MOUSE_FILTER_IGNORE
	evening.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(evening)


# --- day and night ---------------------------------------------------------

const LIGHT_STEP := 1.0 / 20.0


func _advance_time(delta: float):
	# After a pause (a hidden browser tab) the day goes on from where it was.
	delta = minf(delta, 0.1)
	if _night and _night.is_running():
		_apply_light()
		return
	time_of_day = fposmod(time_of_day + delta / day_length, 1.0)
	_since_light += delta
	if _since_light >= LIGHT_STEP:
		_since_light = 0.0
		_apply_light()


var _night: Tween


## The turn is over: the rest of the day and the night run by, and it is morning.
func pass_night():
	if _night:
		_night.kill()
	var way := fposmod(MORNING - time_of_day, 1.0)
	# In the morning already: a whole day goes by.
	if way < 0.15:
		way += 1.0
	var from := time_of_day
	_night = create_tween()
	_night.tween_method(func(part): time_of_day = fposmod(from + way * part, 1.0), 0.0, 1.0, NIGHT_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _apply_light():
	var light := DayCycle.at(time_of_day)
	_environment.ambient_light_color = light.sky
	_environment.ambient_light_energy = light.sky_energy
	_sun.light_color = light.sun
	_sun.light_energy = light.sun_energy
	_sun.rotation = Vector3(-light.height, atan2(-light.direction.x, -light.direction.y), 0)
	_evening.set_shader_parameter("west", light.west)
	_evening.set_shader_parameter("east", light.east)
	_evening.set_shader_parameter("corners", light.corners)
	_fog_material.set_shader_parameter("light", light.total)
	for shadow in _shadows:
		shadow.set_shader_parameter("light", light.shade)
		shadow.set_shader_parameter("reach", light.reach)
	# On the sea the shadow has a color of its own: it fades into the water.
	_sea_shadow_material().set_shader_parameter("surface", SEA_COLOR.lerp(UiStyle.MAP_SEA_SHADOW, light.strength))
	_lamp_material.albedo_color = UiStyle.MAP_LAMP_OFF.lerp(UiStyle.MAP_LAMP, light.lamps)
	# Small things need more light than the ground to be made out, at night most.
	_landmark_stone.albedo_color = Color(1.35, 1.35, 1.4).lerp(Color(1.7, 1.9, 2.2), light.lamps)
	_lamp_glow.set_shader_parameter("intensity", light.lamps * 0.75)
	_cast_capitol_shadow(light.reach)
	# Faded out, a shadow may still differ from the ground of a neighbour.
	var shadows_seen: bool = light.strength > 0.01
	if shadows_seen != _shadows_seen:
		_shadows_seen = shadows_seen
		for node in _shadow_nodes:
			node.visible = shadows_seen
	_names.set_night(light.night, light.dawn)
	for trace in _traces:
		trace.set_shader_parameter("light", light.total)
		trace.set_shader_parameter("lamps", light.lamps)


func _cast_shadow_material(surface: Color, lift: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = CAST_SHADOW
	material.set_shader_parameter("surface", surface)
	material.set_shader_parameter("lift", lift)
	_shadows.append(material)
	return material


func _tone_of(region) -> Color:
	if String(region.name) == CAPITAL_REGION:
		return CAPITAL_TONE
	if not region.playable:
		return OUTER_TONE
	var tone: Color = (ROME_TONE if region.is_roman() else FOREIGN_TONE) * float(TONES[posmod(hash(String(region.name)), TONES.size())])
	tone.a = 1.0
	return tone


## The shadow of `mesh` on the plane its node stands on.
func _shadow_of(mesh: Mesh, material: ShaderMaterial) -> MeshInstance3D:
	var shadow := MeshInstance3D.new()
	shadow.mesh = mesh
	shadow.material_override = material
	shadow.extra_cull_margin = 4.0
	shadow.visible = _shadows_seen
	_shadow_nodes.append(shadow)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shadow


func _build_region(region):
	var shapes: Array[PackedVector2Array] = []
	for child in region.get_children():
		if child is Polygon2D:
			var xf: Transform2D = child.global_transform
			var outline := PackedVector2Array()
			for p in child.polygon:
				outline.append(xf * p)
			# Offsetting also cleans up any self-crossing of the source outline.
			for piece in Geometry2D.offset_polygon(outline, -JOINT * 0.5):
				if absf(_area(piece)) > 60.0:
					shapes.append(piece)
	if shapes.is_empty():
		return

	var seed_value := hash(String(region.name))
	var tone := _tone_of(region)
	var height := SLAB_HEIGHT
	if not region.playable and String(region.name) != CAPITAL_REGION:
		height = OUTER_HEIGHT

	var slab := Node3D.new()
	slab.name = String(region.name)
	add_child(slab)

	var material := StandardMaterial3D.new()
	material.albedo_color = tone
	material.roughness = 0.9
	material.metallic_specular = 0.2
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var rim_material := StandardMaterial3D.new()
	rim_material.albedo_color = SELECT_COLOR
	rim_material.metallic = 0.15
	rim_material.roughness = 0.45
	rim_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var vein_offset := Vector2(rng.randf(), rng.randf())

	var rims: Array[MeshInstance3D] = []
	var box := Rect2(shapes[0][0], Vector2.ZERO)
	for shape in shapes:
		var mesh := _extrude(shape, height, vein_offset)
		add_child(_shadow_of(mesh, _sea_shadow_material()))

		var body := MeshInstance3D.new()
		body.mesh = mesh
		body.material_override = material
		slab.add_child(body)

		var rim := MeshInstance3D.new()
		rim.mesh = _extrude(_largest(Geometry2D.offset_polygon(shape, RIM_WIDTH)), SLAB_HEIGHT - 0.03, Vector2.ZERO)
		rim.material_override = rim_material
		rim.visible = false
		slab.add_child(rim)
		rims.append(rim)

		for p in shape:
			box = box.expand(p)

	_slabs[region] = {"node": slab, "material": material, "tone": tone, "rims": rims, "shapes": shapes,
			"box": box, "height": height, "roman": region.is_roman()}


## A land around the sea: a low slab of plain stone with its name, not playable.
func _build_land(land: Polygon2D):
	var outline := PackedVector2Array()
	var xf := land.global_transform
	for p in land.polygon:
		outline.append(xf * p)
	var shape := _largest(Geometry2D.offset_polygon(outline, -JOINT * 0.5))
	if shape.size() < 3:
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = LAND_COLOR
	material.roughness = 0.9
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := MeshInstance3D.new()
	body.mesh = _extrude(shape, LAND_HEIGHT, Vector2.ZERO)
	body.material_override = material
	add_child(body)


## A lake, laid into the slabs it crosses so it lifts with them.
func _build_water(lake: Polygon2D):
	var outline := PackedVector2Array()
	var xf := lake.global_transform
	for p in lake.polygon:
		outline.append(xf * p)
	_lay_on_slabs([outline], ABOVE_WATER)


## A river: its ribbon is cut by the slab outlines, so it ends exactly at the
## coast and does not hang over the seams.
func _build_river(river: Line2D):
	var line := PackedVector2Array()
	var xf := river.global_transform
	for p in river.points:
		line.append(xf * p)
	_lay_on_slabs(Geometry2D.offset_polyline(line, river.width * 0.5,
			Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND), ABOVE_WATER + 0.001)


## Lays flat pieces on top of the slabs they overlap, `above` their surface.
func _lay_on_slabs(polygons: Array, above: float):
	for polygon in polygons:
		var box := Rect2(polygon[0], Vector2.ZERO)
		for p in polygon:
			box = box.expand(p)
		for region in _slabs:
			var entry: Dictionary = _slabs[region]
			if not entry.box.intersects(box):
				continue
			for shape in entry.shapes:
				for piece in Geometry2D.intersect_polygons(polygon, shape):
					var mesh := _flat(piece, entry.height + above)
					if mesh:
						entry.node.add_child(_water_instance(mesh))


## The seams of Africa: {"line", "between", "limes", "core", "halo"}.
var _seams: Array[Dictionary] = []


## A glowing seam along a border: a bright core in the gap between the slabs
## and a soft light spilling over their edges.
func _build_seam(border: Line2D):
	var line := PackedVector2Array()
	var xf := border.global_transform
	for p in border.points:
		line.append(xf * p)
	if line.size() < 2 or not border.get_meta("playable", true):
		return  # lands outside Africa do not glow
	var limes: bool = border.get_meta("kind", "border") == "limes"
	var core := MeshInstance3D.new()
	core.mesh = _ribbon(line, JOINT + 2.0, SLAB_HEIGHT - 0.02, false)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(core)
	var halo := MeshInstance3D.new()
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	var seam := {"line": line, "between": border.get_meta("between", PackedStringArray()), "core": core, "halo": halo}
	_seams.append(seam)
	_light_seam(seam, limes)


## Rose for the frontier of Rome, blue for the borders inside it and beyond.
func _light_seam(seam: Dictionary, limes: bool):
	seam["limes"] = limes
	var color := LIMES_COLOR if limes else SEAM_COLOR
	seam.core.material_override = _glow_material(color, 1.0)
	seam.halo.mesh = _ribbon(seam.line, HALO_WIDTH * (1.4 if limes else 1.0), SLAB_HEIGHT + ABOVE_GLOW, true)
	seam.halo.material_override = _glow_material(color, 0.55 if limes else 0.22)


## Provinces have changed hands: their stone takes the tone of the new owner and
## the frontier moves. Returns the provinces that changed. With `only` the others
## wait for their turn.
func update_owners(only: Array = []) -> Array:
	var changed := []
	var roman := {}
	for region in _slabs:
		var entry: Dictionary = _slabs[region]
		var waits: bool = not only.is_empty() and not only.has(region)
		if waits or entry.roman == region.is_roman():
			roman[String(region.name)] = entry.roman
			continue
		entry.roman = region.is_roman()
		roman[String(region.name)] = entry.roman
		changed.append(region)
		create_tween().tween_method(func(tone: Color):
			entry.tone = tone
			_paint(region), entry.tone, _tone_of(region), CAPTURE_TIME)
		_mark_object(region)
	for seam in _seams:
		if seam.between.size() < 2:
			continue
		var limes: bool = roman.get(seam.between[0], false) != roman.get(seam.between[1], false)
		if limes == seam.limes:
			continue
		_light_seam(seam, limes)
		# The new line flares up out of the dark.
		for part in [seam.core, seam.halo]:
			var steady: ShaderMaterial = part.material_override
			var flare: ShaderMaterial = steady.duplicate()
			var full: float = steady.get_shader_parameter("intensity")
			part.material_override = flare
			var tween := create_tween()
			tween.tween_method(func(value): flare.set_shader_parameter("intensity", value), 0.0, full * 2.0, CAPTURE_TIME * 0.6)
			tween.tween_method(func(value): flare.set_shader_parameter("intensity", value), full * 2.0, full, CAPTURE_TIME * 0.4)
			tween.tween_callback(func(): part.material_override = steady)
	return changed


var _glow_materials := {}


func _glow_material(color: Color, intensity: float) -> ShaderMaterial:
	var key := "%s/%s" % [color.to_html(), intensity]
	if not _glow_materials.has(key):
		var material := ShaderMaterial.new()
		material.shader = SEAM_GLOW
		material.set_shader_parameter("glow_color", color)
		material.set_shader_parameter("intensity", intensity)
		_glow_materials[key] = material
	return _glow_materials[key]


# --- fog of war ----------------------------------------------------------

var _revealed := {}


## The playable provinces (Africa) are in the clear; the fog thickens with the
## distance from them.
func _reveal_known_lands(regions: Array, map_rect: Rect2):
	for region in regions:
		if region.playable and _slabs.has(region):
			_revealed[region] = true
	# The fog also clears over the capital, which cannot be picked.
	var known := _revealed.duplicate()
	for region in regions:
		if String(region.name) == CAPITAL_REGION and _slabs.has(region):
			known[region] = true

	_bounds = Rect2()
	for region in known:
		var box: Rect2 = _slabs[region].box
		var world := Rect2(box.position * PX, box.size * PX)
		_bounds = world if not _bounds.has_area() else _bounds.merge(world)
	if not _bounds.has_area():
		_bounds = Rect2(-5, -5, 10, 10)

	if not map_rect.has_area():
		map_rect = Rect2(_bounds.position / PX, _bounds.size / PX)
	var world_rect := Rect2(map_rect.position * PX, map_rect.size * PX)
	var w := int(ceil(world_rect.size.x / REVEAL_CELL))
	var h := int(ceil(world_rect.size.y / REVEAL_CELL))

	# Distance (in cells) to the nearest known land: mark the known cells...
	var far := 1.0e9
	var dist := PackedFloat32Array()
	dist.resize(w * h)
	dist.fill(far)
	for region in known:
		var entry: Dictionary = _slabs[region]
		var box: Rect2 = entry.box
		var x0 := maxi(0, int((box.position.x * PX - world_rect.position.x) / REVEAL_CELL))
		var x1 := mini(w - 1, int((box.end.x * PX - world_rect.position.x) / REVEAL_CELL))
		var y0 := maxi(0, int((box.position.y * PX - world_rect.position.y) / REVEAL_CELL))
		var y1 := mini(h - 1, int((box.end.y * PX - world_rect.position.y) / REVEAL_CELL))
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var point := (world_rect.position + Vector2(x + 0.5, y + 0.5) * REVEAL_CELL) / PX
				for shape in entry.shapes:
					if Geometry2D.is_point_in_polygon(point, shape):
						dist[y * w + x] = 0.0
						break
	# ...then a two-pass chamfer distance transform.
	var diagonal := 1.4142
	for y in h:
		for x in w:
			var i := y * w + x
			var d := dist[i]
			if x > 0:
				d = minf(d, dist[i - 1] + 1.0)
			if y > 0:
				d = minf(d, dist[i - w] + 1.0)
				if x > 0:
					d = minf(d, dist[i - w - 1] + diagonal)
				if x < w - 1:
					d = minf(d, dist[i - w + 1] + diagonal)
			dist[i] = d
	for y in range(h - 1, -1, -1):
		for x in range(w - 1, -1, -1):
			var i := y * w + x
			var d := dist[i]
			if x < w - 1:
				d = minf(d, dist[i + 1] + 1.0)
			if y < h - 1:
				d = minf(d, dist[i + w] + 1.0)
				if x < w - 1:
					d = minf(d, dist[i + w + 1] + diagonal)
				if x > 0:
					d = minf(d, dist[i + w - 1] + diagonal)
			dist[i] = d

	_known_distance = dist
	_known_rect = Rect2(world_rect.position, Vector2(w, h))

	var bytes := PackedByteArray()
	bytes.resize(w * h)
	for i in w * h:
		bytes[i] = int(clampf(dist[i] * REVEAL_CELL / REVEAL_MAX, 0.0, 1.0) * 255.0)
	var image := Image.create_from_data(w, h, false, Image.FORMAT_L8, bytes)

	var material := ShaderMaterial.new()
	_fog_material = material
	material.shader = FOG
	material.set_shader_parameter("reveal", ImageTexture.create_from_image(image))
	material.set_shader_parameter("reveal_rect", Vector4(world_rect.position.x, world_rect.position.y, w * REVEAL_CELL, h * REVEAL_CELL))
	material.set_shader_parameter("reveal_max", REVEAL_MAX)
	material.set_shader_parameter("map_rect", Vector4(world_rect.position.x, world_rect.position.y, world_rect.size.x, world_rect.size.y))
	# Drawn after every other transparent thing (labels, seams, water).
	material.render_priority = Material.RENDER_PRIORITY_MAX
	var fog := MeshInstance3D.new()
	fog.name = "FogOfWar"
	var plane := PlaneMesh.new()
	plane.size = Vector2(600, 600)
	fog.mesh = plane
	fog.position = Vector3(world_rect.get_center().x, FOG_HEIGHT, world_rect.get_center().y)
	fog.material_override = material
	fog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fog)


## Rome and the Capitol: the seat of decisions, a small temple standing on the
## capital's slab, ringed with a slow rose glow so it reads from afar.
func _build_capitol():
	_capitol_shadow_material = _cast_shadow_material(CAPITAL_TONE, ABOVE_SHADOW)
	_lamp_material = StandardMaterial3D.new()
	_lamp_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lamp_glow = ShaderMaterial.new()
	_lamp_glow.shader = SEAM_GLOW
	_lamp_glow.set_shader_parameter("glow_color", UiStyle.MAP_LAMP)
	_lamp_glow.set_shader_parameter("pulse", 0.0)

	var temple := Node3D.new()
	temple.name = "Capitol"
	temple.position = Vector3(ROME_PX.x * PX, SLAB_HEIGHT, ROME_PX.y * PX)
	temple.scale = Vector3.ONE * CAPITOL_SCALE
	add_child(temple)

	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(1.2, 1.19, 1.24)
	stone.roughness = 0.9
	var roof := StandardMaterial3D.new()
	roof.albedo_color = UiStyle.MAP_ROOF
	roof.roughness = 0.9
	# The hall behind the columns is dark, so the columns stand out.
	var hall := StandardMaterial3D.new()
	hall.albedo_color = INK
	hall.roughness = 1.0

	const W := 0.56
	const D := 0.4
	const STEP := 0.025
	const COLUMN := 0.22
	for i in 3:
		var grow := (2 - i) * 0.06
		_temple_part(temple, _box(W + grow, STEP, D + grow), Vector3(0, STEP * (i + 0.5), 0), stone)
	var base := STEP * 3
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.022
	cylinder.bottom_radius = 0.025
	cylinder.height = COLUMN
	cylinder.radial_segments = 10
	for row in [-1, 1]:
		for k in 6:
			var x := lerpf(-W / 2 + 0.045, W / 2 - 0.045, k / 5.0)
			_temple_part(temple, cylinder, Vector3(x, base + COLUMN / 2, row * (D / 2 - 0.045)), stone)
	_temple_part(temple, _box(W - 0.18, COLUMN * 0.9, D - 0.2), Vector3(0, base + COLUMN * 0.45, 0), hall)
	_temple_part(temple, _box(W + 0.01, 0.045, D + 0.01), Vector3(0, base + COLUMN + 0.0225, 0), stone)
	var pediment := PrismMesh.new()
	pediment.size = Vector3(W + 0.04, 0.08, D + 0.04)
	_temple_part(temple, pediment, Vector3(0, base + COLUMN + 0.045 + 0.04, 0), roof)

	var ring := PackedVector2Array()
	for k in 49:
		ring.append(ROME_PX + Vector2.from_angle(TAU * k / 48.0) * 112.0)
	var glow := MeshInstance3D.new()
	glow.mesh = _ribbon(ring, HALO_WIDTH, SLAB_HEIGHT + ABOVE_GLOW, true)
	glow.material_override = _glow_material(LIMES_COLOR, 0.7)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)


## The temple's shadow, cut at the coast of Italy: it must not hang over the sea.
func _cast_capitol_shadow(reach: Vector2):
	const FOOT := Vector2(0.31, 0.23)
	const ROOF := Vector2(0.3, 0.06)
	const TOP := 0.42
	var by := reach * TOP * CAPITOL_SCALE / PX
	var corners := PackedVector2Array()
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(ROME_PX + corner * FOOT * CAPITOL_SCALE / PX)
		corners.append(ROME_PX + corner * ROOF * CAPITOL_SCALE / PX + by)
	var outline := Geometry2D.convex_hull(corners)
	outline.remove_at(outline.size() - 1)  # the hull repeats its first point
	var pieces := []
	for region in _slabs:
		if String(region.name) == CAPITAL_REGION:
			for shape in _slabs[region].shapes:
				pieces.append_array(Geometry2D.intersect_polygons(outline, shape))
	while _capitol_shadow.size() < pieces.size():
		var shadow := _shadow_of(null, _capitol_shadow_material)
		add_child(shadow)
		_capitol_shadow.append(shadow)
	for i in _capitol_shadow.size():
		_capitol_shadow[i].mesh = _flat(pieces[i], 0.0) if i < pieces.size() else null
		_capitol_shadow[i].position.y = SLAB_HEIGHT


## Towers, pyramids and villages of Africa. They stand on their slab and rise
## with it when the province is selected.
func _build_landmarks():
	var stone := StandardMaterial3D.new()
	_landmark_stone = stone
	stone.vertex_color_use_as_albedo = true
	stone.vertex_color_is_srgb = true
	stone.roughness = 1.0
	stone.metallic_specular = 0.0
	var halo := _disc(0.95)
	var built := {}
	var places := MapBuildings.PLACES
	for region in _slabs:
		if not places.has(String(region.name)):
			continue
		var entry: Dictionary = _slabs[region]
		var shade := _cast_shadow_material(entry.tone, ABOVE_SHADOW)
		entry["shade"] = shade
		for place in places[String(region.name)]:
			var kind: String = place[0]
			if not built.has(kind):
				built[kind] = MapBuildings.create(kind)
			var node := Node3D.new()
			node.name = kind.capitalize()
			node.position = Vector3(place[1].x * PX, entry.height, place[1].y * PX)
			node.scale = Vector3.ONE * LANDMARK_SCALE
			entry.node.add_child(node)
			for part in [[built[kind].stone, stone], [built[kind].lamps, _lamp_material], [halo, _lamp_glow]]:
				var instance := MeshInstance3D.new()
				instance.mesh = part[0]
				instance.material_override = part[1]
				instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(instance)
			node.add_child(_shadow_of(built[kind].stone, shade))


# --- strategic objects -------------------------------------------------------

## Province node name → {"ring", "name"} of its object.
var _objects := {}


## The strategic objects (MapObjects): bigger than the landmarks, with their
## names and a ring of light, rose while they are to be taken, blue in Rome.
func _build_objects():
	var ring_line := PackedVector2Array()
	for k in 41:
		ring_line.append(Vector2.from_angle(TAU * k / 40.0) * OBJECT_RING)
	var ring_mesh := _ribbon(ring_line, HALO_WIDTH * 0.8, ABOVE_GLOW, true)
	for region in _slabs:
		var object := MapObjects.of(region.name)
		if object.is_empty():
			continue
		var entry: Dictionary = _slabs[region]
		if not entry.has("shade"):
			entry["shade"] = _cast_shadow_material(entry.tone, ABOVE_SHADOW)
		var built := MapBuildings.create(object["kind"])
		var node := Node3D.new()
		node.name = "Object"
		node.position = Vector3(object["at"].x * PX, entry.height, object["at"].y * PX)
		entry.node.add_child(node)
		var model := Node3D.new()
		model.scale = Vector3.ONE * OBJECT_SCALE
		node.add_child(model)
		for part in [[built.stone, _landmark_stone], [built.lamps, _lamp_material]]:
			var instance := MeshInstance3D.new()
			instance.mesh = part[0]
			instance.material_override = part[1]
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			model.add_child(instance)
		model.add_child(_shadow_of(built.stone, entry.shade))
		var ring := MeshInstance3D.new()
		ring.mesh = ring_mesh
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(ring)
		_objects[region] = {"ring": ring}


func _mark_object(region):
	if not _objects.has(region):
		return
	var mark: Dictionary = _objects[region]
	mark.ring.material_override = _glow_material(SEAM_COLOR if region.is_roman() else LIMES_COLOR, 0.6)
	if mark.has("name"):
		mark.name["color"] = INK_OF_OBJECT if region.is_roman() else UiStyle.ROSE_DEEP
		_names.queue_redraw()


# --- roads -----------------------------------------------------------------

## Width of a road and size of a city, in map pixels.
const ROMAN_ROAD := 8.0
const TRAIL := 5.0
const CITY := 15.0

var _traces: Array[ShaderMaterial] = []


## Traces of a circuit board between the cities (see tools/lay_roads.gd). Each
## piece lies on its own slab and rises with it.
func _build_roads():
	var solid := _trace_material(0.0)
	var dashed := _trace_material(30.0)
	for road in MapRoads.ROADS:
		var run := PackedVector2Array()
		var start := 0.0
		var way := 0.0
		var owner = null
		var points := _dense(road[1], 8.0)
		for i in points.size() - 1:
			var here = _playable_at((points[i] + points[i + 1]) / 2.0)
			if here != owner:
				_lay_trace(run, start, owner, road[0], solid, dashed)
				run = PackedVector2Array([points[i]])
				start = way
				owner = here
			run.append(points[i + 1])
			way += points[i].distance_to(points[i + 1])
		_lay_trace(run, start, owner, road[0], solid, dashed)
	# A city is a contact pad: copper with a hole in it.
	for node in MapRoads.CITIES:
		var at: Vector2 = MapRoads.CITIES[node]
		var region = _playable_at(at)
		if region == null:
			continue
		for part in [[CITY, solid, 0.0004], [CITY * 0.5, _slabs[region].material, 0.0008]]:
			var square := PackedVector2Array()
			for k in 8:
				square.append(at + Vector2.from_angle(TAU * (k + 0.5) / 8.0) * part[0])
			var pad := MeshInstance3D.new()
			pad.mesh = _flat(square, _slabs[region].height + ABOVE_ROAD + part[2])
			pad.material_override = part[1]
			_slabs[region].node.add_child(pad)


func _trace_material(dash: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TRACE
	material.set_shader_parameter("copper", UiStyle.MAP_ROAD)
	material.set_shader_parameter("signal", UiStyle.MAP_LAMP)
	material.set_shader_parameter("dash", dash)
	_traces.append(material)
	return material


func _lay_trace(line: PackedVector2Array, start: float, region, roman: bool, solid: Material, dashed: Material):
	if region == null or line.size() < 2:
		return
	var trace := MeshInstance3D.new()
	trace.mesh = _ribbon(line, ROMAN_ROAD if roman else TRAIL, _slabs[region].height + ABOVE_ROAD, false, start)
	trace.material_override = solid if roman else dashed
	trace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_slabs[region].node.add_child(trace)


func _dense(corners: Array, step: float) -> PackedVector2Array:
	var points := PackedVector2Array([corners[0]])
	for i in corners.size() - 1:
		var parts := maxi(1, int(corners[i].distance_to(corners[i + 1]) / step))
		for k in parts:
			points.append(corners[i].lerp(corners[i + 1], (k + 1.0) / parts))
	return points


func _playable_at(point: Vector2):
	for region in _revealed:
		var entry: Dictionary = _slabs[region]
		if entry.box.has_point(point) and entry.shapes.any(func(shape): return Geometry2D.is_point_in_polygon(point, shape)):
			return region
	return null


## A flat disc whose vertex alpha fades to the rim, for the light of lamps.
func _disc(radius: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		for p in [[Vector2.ZERO, 1.0], [Vector2.from_angle(TAU * i / 20), 0.0], [Vector2.from_angle(TAU * (i + 1) / 20), 0.0]]:
			st.set_color(Color(1, 1, 1, p[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p[0].x * radius, ABOVE_GLOW, p[0].y * radius))
	return st.commit()


func _box(x: float, y: float, z: float) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(x, y, z)
	return mesh


func _temple_part(parent: Node3D, mesh: Mesh, at: Vector3, material: Material):
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)


func is_revealed(region) -> bool:
	return _revealed.has(region)


var _sea_shadow: ShaderMaterial


func _sea_shadow_material() -> ShaderMaterial:
	if not _sea_shadow:
		_sea_shadow = _cast_shadow_material(UiStyle.MAP_SEA_SHADOW, 0.004)
	return _sea_shadow


func _water_instance(mesh: Mesh) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = WATER_COLOR
	material.roughness = 0.25
	material.metallic_specular = 0.7
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


func _flat(shape: PackedVector2Array, height: float) -> ArrayMesh:
	var indices := Geometry2D.triangulate_polygon(shape)
	if indices.is_empty():
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in indices:
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(shape[i].x * PX, height, shape[i].y * PX))
	return st.commit()


## A flat band along `line`. With `falloff` its vertex alpha fades from the
## middle (1) to both edges (0), for glow. UV.x is the way along the line,
## counted from `start`.
func _ribbon(line: PackedVector2Array, width: float, height: float, falloff := false, start := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := width * 0.5
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in line.size():
		var prev := line[maxi(i - 1, 0)]
		var next := line[mini(i + 1, line.size() - 1)]
		var dir := (next - prev).normalized()
		var normal := Vector2(-dir.y, dir.x)
		left.append(line[i] + normal * half)
		right.append(line[i] - normal * half)
	var edge_alpha := 0.0 if falloff else 1.0
	var way := start
	for i in line.size() - 1:
		var next_way := way + line[i].distance_to(line[i + 1])
		# Two strips: left edge → centre → right edge.
		var quads := [[left[i], line[i], line[i + 1], left[i + 1]], [line[i], right[i], right[i + 1], line[i + 1]]]
		var alphas := [[edge_alpha, 1.0, 1.0, edge_alpha], [1.0, edge_alpha, edge_alpha, 1.0]]
		for q in 2:
			for k in [0, 1, 2, 0, 2, 3]:
				var p: Vector2 = quads[q][k]
				st.set_color(Color(1, 1, 1, alphas[q][k]))
				st.set_uv(Vector2(way if k < 2 else next_way, 0))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(p.x * PX, height, p.y * PX))
		way = next_way
	return st.commit()


## A prism over `shape`: a marble top and straight sides down to the ground.
func _extrude(shape: PackedVector2Array, height: float, vein_offset: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var texture_size := Vector2(512, 512)

	var indices := Geometry2D.triangulate_polygon(shape)
	for i in indices:
		var p := shape[i]
		st.set_normal(Vector3.UP)
		st.set_uv(p / texture_size * 1.1 + vein_offset)
		st.add_vertex(Vector3(p.x * PX, height, p.y * PX))

	var clockwise := Geometry2D.is_polygon_clockwise(shape)
	var run := 0.0
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var edge := b - a
		var outward := Vector2(edge.y, -edge.x).normalized()
		if clockwise:
			outward = -outward
		var normal := Vector3(outward.x, 0, outward.y)
		var u0 := run / texture_size.x
		run += edge.length()
		var u1 := run / texture_size.x
		var v := height / (PX * texture_size.y)
		var corners := [
			[Vector3(a.x * PX, height, a.y * PX), Vector2(u0, 0)],
			[Vector3(b.x * PX, height, b.y * PX), Vector2(u1, 0)],
			[Vector3(b.x * PX, 0, b.y * PX), Vector2(u1, v)],
			[Vector3(a.x * PX, 0, a.y * PX), Vector2(u0, v)],
		]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(normal)
			st.set_uv(corners[k][1] + vein_offset)
			st.add_vertex(corners[k][0])
	return st.commit()


func _paint(region):
	var entry: Dictionary = _slabs[region]
	var is_selected: bool = region == _selected
	var is_hovered: bool = region == _hovered
	var tone: Color = entry.tone
	if is_selected:
		entry.material.albedo_color = SELECTED_TONE
	elif is_hovered:
		entry.material.albedo_color = tone * Color(0.9, 0.93, 1.0)
	else:
		entry.material.albedo_color = tone
	if entry.has("shade"):
		entry.shade.set_shader_parameter("surface", entry.material.albedo_color)


func _refresh(region):
	if region == null or not _slabs.has(region):
		return
	_paint(region)
	var entry: Dictionary = _slabs[region]
	var is_selected: bool = region == _selected
	for rim in entry.rims:
		rim.visible = is_selected
	var node: Node3D = entry.node
	var tween := node.create_tween()
	tween.tween_property(node, "position:y", LIFT if is_selected else 0.0, 0.18) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


# --- names ---------------------------------------------------------------

## Distance from the known lands, in cells, over an area of so many cells.
var _known_distance := PackedFloat32Array()
var _known_rect := Rect2()


## Places come from MapNamePlaces, see tools/place_names.gd.
func _print_names(lands: Array):
	_names.add("Рим", Vector3(ROME_PX.x * PX, SLAB_HEIGHT, (ROME_PX.y + 150.0) * PX), 2.0, INK, 0)
	for region in _slabs:
		var capital := String(region.name) == CAPITAL_REGION
		var near: bool = region.playable or capital
		_print_name(region, region.region_name, region.global_position, _slabs[region].height,
				INK if near else OUTER_INK, (1 if region.is_roman() else 2) if near else 3)
	for region in _objects:
		var object := MapObjects.of(region.name)
		var at: Vector2 = object["at"] + object.get("label", Vector2(0, OBJECT_RING + 12))
		_objects[region]["name"] = _names.add(object["name"], Vector3(at.x * PX, SLAB_HEIGHT, at.y * PX), 3.0, UiStyle.MUTED, 2, true)
		_mark_object(region)
	for land in lands:
		if land.has_meta("label"):
			_print_name(land, land.get_meta("label"), land.get_meta("label_position"), LAND_HEIGHT, OUTER_INK, 4)
	_names.arrange()


func _print_name(node: Node, text: String, at: Vector2, height: float, color: Color, rank: int):
	var place: Array = MapNamePlaces.PLACES.get(String(node.name), [at, 200.0])
	var world := Vector3(place[0].x * PX, height, place[0].y * PX)
	color.a *= 1.0 - 0.75 * smoothstep(2.0, 8.0, _distance_to_known(world))
	_names.add(text, world, place[1] * PX, color, rank)


func _distance_to_known(at: Vector3) -> float:
	var cell := Vector2i((Vector2(at.x, at.z) - _known_rect.position) / REVEAL_CELL)
	if cell.x < 0 or cell.y < 0 or cell.x >= int(_known_rect.size.x) or cell.y >= int(_known_rect.size.y):
		return REVEAL_MAX
	return _known_distance[cell.y * int(_known_rect.size.x) + cell.x] * REVEAL_CELL


# --- camera --------------------------------------------------------------

## Vertical angle of view of a 720 pixel high screen.
const FOV := 34.0
## Where the camera is heading, when it makes room for a window.
var _glide = null
## The player does not move the map while the decrees are carried out.
var locked := false


## A point of the map, in map pixels, on the screen.
func screen_of(point: Vector2) -> Vector2:
	return camera.unproject_position(Vector3(point.x * PX, SLAB_HEIGHT, point.y * PX))


## The outline of a province in map pixels, thinned out.
func outline_of(region) -> PackedVector2Array:
	var line := PackedVector2Array()
	if _slabs.has(region):
		var way := 1.0e9
		var shape: PackedVector2Array = _slabs[region].shapes[0]
		for i in shape.size():
			way += shape[i].distance_to(shape[i - 1])
			if way > 26.0:
				line.append(shape[i])
				way = 0.0
	return line


## Moves the camera so that the points (map pixels) are inside `free`, a part of
## the screen.
func frame(points: Array, free: Rect2):
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	var screen := get_viewport().get_visible_rect().size
	var tall := 2.0 * tan(deg_to_rad(camera.fov) / 2.0)
	var span := (box.size + Vector2(330, 230)) * PX
	var distance := maxf(span.x / (tall * free.size.x / screen.y), span.y / (tall * free.size.y / screen.y))
	_target_distance = clampf(distance, 13.0, _farthest())
	var middle := box.get_center() * PX
	var up := (screen.y / 2.0 - free.get_center().y) / screen.y * tall * _target_distance
	var aside := (screen.x / 2.0 - free.get_center().x) / screen.y * tall * _target_distance
	_glide = Vector3(middle.x + aside, 0, middle.y + up)


## A bigger or taller window shows more of the map, not a bigger map: the map
## keeps its scale next to the interface.
func _fit_view():
	var size := get_viewport().get_visible_rect().size
	var taller := clampf(size.y / 720.0, 0.8, 1.6)
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(FOV) / 2.0) * taller))
	_apply_camera()


## How far out the camera may go: a tall window is narrow and needs more.
func _farthest() -> float:
	return distance_max * (1.4 if ScreenLayout.is_tall(get_viewport().get_visible_rect().size) else 1.0)


## Moves the map so that the province is inside `free`, a part of the screen.
func bring_into(region, free: Rect2):
	var at: Vector2 = region.global_position * PX
	var ground := Vector3(at.x, SLAB_HEIGHT, at.y)
	var now := camera.unproject_position(ground)
	var room := free.grow_individual(-minf(60, free.size.x / 2), -minf(40, free.size.y / 2),
			-minf(60, free.size.x / 2), -minf(40, free.size.y / 2))
	if room.has_point(now):
		return
	var hit = _ground_at(now.clamp(room.position, room.end), SLAB_HEIGHT)
	if hit != null:
		_glide = _within_bounds(_rig.position + ground - hit)


func _process(delta: float):
	if not _rig:
		return
	_advance_time(delta)
	var pan := Vector2.ZERO
	if not _blocked():
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
			pan.x -= 1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
			pan.x += 1
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
			pan.y -= 1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
			pan.y += 1
	if pan != Vector2.ZERO:
		var speed := keyboard_pan_speed * _distance * delta
		_rig.position += Vector3(pan.x, 0, pan.y).normalized() * speed

	if pan != Vector2.ZERO:
		_glide = null
	if _glide != null:
		_rig.position = _rig.position.lerp(_glide, minf(1.0, delta * 10.0))
		if _rig.position.distance_to(_glide) < 0.02:
			_glide = null
		_apply_camera()

	if not is_equal_approx(_distance, _target_distance) or pan != Vector2.ZERO:
		_distance = lerpf(_distance, _target_distance, minf(1.0, delta * 12.0))
		if absf(_distance - _target_distance) < 0.001:
			_distance = _target_distance
		_apply_camera()


func _within_bounds(at: Vector3) -> Vector3:
	var area := _bounds.grow(2.0)
	return Vector3(clampf(at.x, area.position.x, area.end.x), at.y, clampf(at.z, area.position.y, area.end.y))


func _apply_camera():
	_rig.position = _within_bounds(_rig.position)
	var t := clampf(inverse_lerp(distance_min, distance_max, _distance), 0.0, 1.0)
	var tilt := deg_to_rad(lerpf(tilt_near, tilt_far, t))
	camera.position = _rig.position + Vector3(0, sin(tilt), cos(tilt)) * _distance
	camera.look_at(_rig.position, Vector3.UP)
	_names.queue_redraw()


func _ground_at(screen_position: Vector2, height := 0.0):
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	return Plane(Vector3.UP, height).intersects_ray(origin, direction)


## Where a province is on the screen: a small frame around its name.
func screen_rect(region) -> Rect2:
	var at: Vector2 = region.global_position * PX
	var centre := camera.unproject_position(Vector3(at.x, SLAB_HEIGHT, at.y))
	return Rect2(centre - Vector2(50, 25), Vector2(100, 50))


func _region_at(screen_position: Vector2):
	var hit = _ground_at(screen_position, SLAB_HEIGHT)
	if hit == null:
		return null
	return _playable_at(Vector2(hit.x, hit.z) / PX)


func _zoom(factor: float):
	_target_distance = clampf(_target_distance * factor, distance_min, _farthest())


# --- input ---------------------------------------------------------------

func _blocked() -> bool:
	if locked:
		return true
	var scene := get_tree().current_scene
	var blocker := scene.get_node_or_null("CanvasLayer/Blocker") if scene else null
	return blocker != null and blocker.visible


func _unhandled_input(event):
	if not camera:
		return
	if _blocked():
		_pressing = false
		_touches.clear()
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		if _touches.size() >= 2:
			_dragging = true
			_pinch_start_span = _touch_span()
			_pinch_start_distance = _target_distance
		return

	if event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() >= 2 and _pinch_start_span > 0.0:
			var span := _touch_span()
			if span > 0.0:
				_target_distance = clampf(_pinch_start_distance * _pinch_start_span / span, distance_min, _farthest())
		return

	if event is InputEventMagnifyGesture:
		_zoom(1.0 / event.factor)
		return

	if event is InputEventPanGesture:
		_zoom(1.0 + event.delta.y * 0.05)
		return

	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					_zoom(0.88)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					_zoom(1.0 / 0.88)
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
				if event.pressed:
					_glide = null
					_pressing = true
					_dragging = false
					_press_position = event.position
					var hit = _ground_at(event.position)
					_press_ground = hit if hit != null else _rig.position
				elif _pressing:
					_pressing = false
					if not _dragging and event.button_index == MOUSE_BUTTON_LEFT:
						var region = _region_at(event.position)
						if region:
							region_clicked.emit(region)
		return

	if event is InputEventMouseMotion:
		if _pressing and _touches.size() < 2:
			if not _dragging and event.position.distance_to(_press_position) > drag_threshold:
				_dragging = true
			if _dragging:
				var hit = _ground_at(event.position)
				if hit != null:
					_rig.position += _press_ground - hit
					_apply_camera()
		elif not _pressing:
			_set_hovered(_region_at(event.position))


func _touch_span() -> float:
	var points := _touches.values()
	return points[0].distance_to(points[1]) if points.size() >= 2 else 0.0


func _set_hovered(region):
	if region == _hovered:
		return
	var previous = _hovered
	_hovered = region
	_refresh(previous)
	_refresh(region)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if region else Input.CURSOR_ARROW)


func _area(polygon: PackedVector2Array) -> float:
	var area := 0.0
	for i in polygon.size():
		var a := polygon[i]
		var b := polygon[(i + 1) % polygon.size()]
		area += a.x * b.y - b.x * a.y
	return area * 0.5


func _largest(polygons: Array) -> PackedVector2Array:
	var best := PackedVector2Array()
	var best_area := 0.0
	for polygon in polygons:
		var area := 0.0
		for i in polygon.size():
			var a: Vector2 = polygon[i]
			var b: Vector2 = polygon[(i + 1) % polygon.size()]
			area += a.x * b.y - b.x * a.y
		if absf(area) > best_area:
			best_area = absf(area)
			best = polygon
	return best
