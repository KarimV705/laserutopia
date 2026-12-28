extends SceneTree
## Finds where the level names of the map fit best and writes the places to
## scripts/map_name_places.gd. Names keep inside their land and off the
## buildings, and off the rivers where they can. Run it after the provinces or
## MapBuildings.PLACES have changed:
##   godot --headless --path . -s res://tools/place_names.gd
## The same after moving a strategic object (MapObjects.ITEMS).

const OUT := "res://scripts/map_name_places.gd"
const STEP := 12.0
## Ground a building covers on the screen around its foot, in map pixels.
const BUILDING := Rect2(-50, -75, 100, 105)
## A strategic object is bigger and has its own name under it.
const OBJECT := Rect2(-80, -110, 160, 215)


func _initialize():
	var main: Node = load("res://tscn/main.tscn").instantiate()
	var rivers: Array[PackedVector2Array] = []
	for river in main.get_node("WorldMap/Water/Rivers").get_children():
		rivers.append(river.transform * river.points)
	var lines := PackedStringArray()
	for region in main.get_node("WorldMap/Regions").get_children():
		var shapes: Array[PackedVector2Array] = []
		for child in region.get_children():
			if child is Polygon2D:
				shapes.append(region.transform * child.transform * child.polygon)
		var buildings: Array[Rect2] = []
		for place in MapBuildings.PLACES.get(String(region.name), []):
			buildings.append(Rect2(place[1] + BUILDING.position, BUILDING.size))
		var object := MapObjects.of(region.name)
		if not object.is_empty():
			buildings.append(Rect2(object["at"] + OBJECT.position, OBJECT.size))
		lines.append(_place(region.name, region.region_name, _largest(shapes), buildings, rivers))
	for land in main.get_node("WorldMap/Lands").get_children():
		if land.has_meta("label"):
			lines.append(_place(land.name, land.get_meta("label"), land.transform * land.polygon, [], rivers))
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string("class_name MapNamePlaces\n## Written by tools/place_names.gd, do not edit by hand.\n"
			+ "## Node name → [middle of the name, free width there], in map pixels.\n\nconst PLACES := {\n"
			+ "\n".join(lines) + "\n}\n")
	file.close()
	print("Saved ", OUT, ": ", lines.size(), " names")
	main.free()
	quit()


func _place(node: String, text: String, shape: PackedVector2Array, buildings: Array, rivers: Array) -> String:
	var box := Rect2(shape[0], Vector2.ZERO)
	for p in shape:
		box = box.expand(p)
	var near: Array[PackedVector2Array] = []
	for river in rivers:
		for i in river.size() - 1:
			if box.grow(50).has_point(river[i]):
				near.append(PackedVector2Array([river[i], river[i + 1]]))
	# Height of the name over its width.
	var ratio := 2.2 / text.length()
	var best := Vector3(box.get_center().x, box.get_center().y, 0)
	var best_score := 0.0
	var reach := maxf(box.size.x, box.size.y)
	var y := box.position.y
	while y < box.end.y:
		var x := box.position.x
		while x < box.end.x:
			var at := Vector2(x, y)
			if Geometry2D.is_point_in_polygon(at, shape):
				var from_centre := 1.0 - 0.35 * at.distance_to(box.get_center()) / reach
				# Find the widest name that fits here, if it can beat the best one.
				var low := 0.0
				var high := box.size.x
				while high - low > 6.0:
					var middle := (low + high) / 2.0
					if _fits(at, middle, ratio, shape, buildings):
						low = middle
					else:
						high = middle
				# Room beyond a comfortable width adds little.
				var score := minf(low, text.length() * 30.0) + low * 0.15
				score *= from_centre
				if score > best_score:
					var rect := Rect2(at - Vector2(low, low * ratio) / 2.0, Vector2(low, low * ratio))
					for segment in near:
						if _crosses(segment[0], segment[1], rect):
							score *= 0.8
							break
				if score > best_score:
					best_score = score
					best = Vector3(x, y, low)
			x += STEP
		y += STEP
	return '\t"%s": [Vector2(%d, %d), %d],' % [node, best.x, best.y, best.z]


func _fits(at: Vector2, width: float, ratio: float, shape: PackedVector2Array, buildings: Array) -> bool:
	var rect := Rect2(at - Vector2(width, width * ratio) / 2.0, Vector2(width, width * ratio))
	for building in buildings:
		if rect.intersects(building):
			return false
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for k in 4:
		for i in 6:
			if not Geometry2D.is_point_in_polygon(corners[k].lerp(corners[(k + 1) % 4], i / 6.0), shape):
				return false
	return true


func _crosses(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	if rect.has_point(a) or rect.has_point(b):
		return true
	var diagonals := [[rect.position, rect.end], [Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y)]]
	return diagonals.any(func(d): return Geometry2D.segment_intersects_segment(a, b, d[0], d[1]) != null)


func _largest(shapes: Array[PackedVector2Array]) -> PackedVector2Array:
	var best := shapes[0]
	var best_area := 0.0
	for shape in shapes:
		var area := 0.0
		for i in shape.size():
			area += shape[i].cross(shape[(i + 1) % shape.size()])
		if absf(area) > best_area:
			best_area = absf(area)
			best = shape
	return best
