extends SceneTree
## Lays the roads of the map like traces of a circuit board: straight runs with
## 45° bends that keep to the land and go round names and buildings. Writes
## scripts/map_roads.gd. Run it after place_names.gd:
##   godot --headless --path . -s res://tools/lay_roads.gd

const OUT := "res://scripts/map_roads.gd"
const CELL := 24.0
## Chains of provinces. Roman roads are solid, caravan trails dashed.
const ROMAN := [
	["Mauretania", "Numidia", "Africa"],
	["Cyrenaica", "Aegyptus"],
]
const TRAILS := [
	["Africa", "Garamantes", "Agisymba", "SilvaMagna"],
	["Mauretania", "Gaetulia", "Deserta", "Nigritia"],
	["Aegyptus", "Meroe", "Axum", "Azania"],
	["Cyrenaica", "LibyaInterior", "Meroe"],
	["Meroe", "Agisymba"],
]
const DIRECTIONS := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1),
		Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]

var _origin: Vector2
var _w := 0
var _h := 0
## Number of the province in each cell, -1 for none; cost of a step there.
var _owner := PackedInt32Array()
var _cost := PackedFloat32Array()
## Which provinces belong to Rome: its roads do not leave them.
var _roman: Array[bool] = []


func _initialize():
	var main: Node = load("res://tscn/main.tscn").instantiate()
	var names := []
	var shapes := []
	var area := Rect2()
	for region in main.get_node("WorldMap/Regions").get_children():
		if not region.playable:
			continue
		var own := []
		for child in region.get_children():
			if child is Polygon2D:
				var shape: PackedVector2Array = region.transform * child.transform * child.polygon
				own.append(shape)
				for p in shape:
					area = area.expand(p) if area.has_area() else Rect2(p, Vector2.ONE)
		names.append([String(region.name), region.region_name])
		shapes.append(own)
		_roman.append(region.is_roman())
	_origin = area.position
	_w = int(area.size.x / CELL) + 1
	_h = int(area.size.y / CELL) + 1
	_owner.resize(_w * _h)
	_owner.fill(-1)
	_cost.resize(_w * _h)
	_cost.fill(1.0)
	for i in names.size():
		for shape in shapes[i]:
			var box := Rect2(shape[0], Vector2.ZERO)
			for p in shape:
				box = box.expand(p)
			_each_cell(box, func(cell, at):
				if Geometry2D.is_point_in_polygon(at, shape):
					_owner[cell] = i)
	# Keep off coasts and borders, names and buildings.
	for y in _h:
		for x in _w:
			for d in DIRECTIONS:
				if _owner_at(x + d.x, y + d.y) != _owner[y * _w + x]:
					_cost[y * _w + x] += 0.4
	for entry in names:
		var place: Array = MapNamePlaces.PLACES[entry[0]]
		var half := Vector2(entry[1].length() * 9.0 + 14.0, 34.0)
		_each_cell(Rect2(place[0] - half, half * 2), func(cell, _at): _cost[cell] += 40.0)
		for building in MapBuildings.PLACES.get(entry[0], []):
			_each_cell(Rect2(building[1] + Vector2(-56, -80), Vector2(112, 120)), func(cell, _at): _cost[cell] += 40.0)
		var object := MapObjects.of(entry[0])
		if not object.is_empty():
			_each_cell(Rect2(object["at"] + Vector2(-84, -110), Vector2(168, 215)), func(cell, _at): _cost[cell] += 40.0)

	var cities := {}
	var roads := []
	for group in [[true, ROMAN], [false, TRAILS]]:
		for chain in group[1]:
			for node in chain:
				if not cities.has(node):
					cities[node] = _find_city(node, names)
			for i in chain.size() - 1:
				var path := _route(cities[chain[i]], cities[chain[i + 1]], group[0])
				if path.is_empty():
					push_error("No way from %s to %s" % [chain[i], chain[i + 1]])
				else:
					roads.append([group[0], _corners(path)])

	var text := "class_name MapRoads\n## Written by tools/lay_roads.gd, do not edit by hand. In map pixels.\n\n## Province node name → its city.\nconst CITIES := {\n"
	for node in cities:
		text += '\t"%s": %s,\n' % [node, _vector(_at(cities[node]))]
	text += "}\n\n## [is it a Roman road, its corners].\nconst ROADS := [\n"
	for road in roads:
		text += "\t[%s, [%s]],\n" % [road[0], ", ".join(road[1].map(_vector))]
	text += "]\n"
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	print("Saved ", OUT, ": ", cities.size(), " cities, ", roads.size(), " roads")
	main.free()
	quit()


func _vector(p: Vector2) -> String:
	return "Vector2(%d, %d)" % [p.x, p.y]


func _at(cell: Vector2i) -> Vector2:
	return _origin + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


func _owner_at(x: int, y: int) -> int:
	return _owner[y * _w + x] if x >= 0 and y >= 0 and x < _w and y < _h else -1


func _each_cell(box: Rect2, what: Callable):
	var from := Vector2i((box.position - _origin) / CELL).clamp(Vector2i.ZERO, Vector2i(_w - 1, _h - 1))
	var to := Vector2i((box.end - _origin) / CELL).clamp(Vector2i.ZERO, Vector2i(_w - 1, _h - 1))
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			what.call(y * _w + x, _at(Vector2i(x, y)))


## The cell nearest to the name with free ground all round it.
func _find_city(node: String, names: Array) -> Vector2i:
	var index := names.find_custom(func(entry): return entry[0] == node)
	var centre: Vector2 = MapNamePlaces.PLACES[node][0]
	var best := Vector2i.ZERO
	var best_score := INF
	for y in _h:
		for x in _w:
			if _owner[y * _w + x] != index:
				continue
			var score := _at(Vector2i(x, y)).distance_to(centre) + _cost[y * _w + x] * 30.0
			for d in DIRECTIONS:
				if _owner_at(x + d.x, y + d.y) != index:
					score += 60.0
				else:
					score += _cost[(y + d.y) * _w + x + d.x] * 6.0
			if score < best_score:
				best_score = score
				best = Vector2i(x, y)
	return best


## Cheapest way over land; a state is a cell and the direction it was entered.
func _route(from: Vector2i, to: Vector2i, inside: bool) -> Array:
	var box := Rect2i(from, Vector2i.ONE).expand(to).grow(16)
	var cost := {}
	var previous := {}
	var queue := [[0.0, from, -1]]
	cost[[from, -1]] = 0.0
	while not queue.is_empty():
		var top: Array = _pop(queue)
		var key := [top[1], top[2]]
		if top[1] == to:
			var path := [to]
			while previous.has(key):
				key = previous[key]
				path.push_front(key[0])
			return path
		if cost[key] < top[0] - _guess(top[1], to) - 0.001:
			continue
		for d in 8:
			var next: Vector2i = top[1] + DIRECTIONS[d]
			if not box.has_point(next) or _owner_at(next.x, next.y) < 0:
				continue
			if inside and not _roman[_owner_at(next.x, next.y)]:
				continue
			var turn := 0
			if top[2] >= 0:
				turn = absi(top[2] - d)
				turn = mini(turn, 8 - turn)
			if turn > 1:
				continue
			var step := _cost[next.y * _w + next.x] * (1.4142 if d % 2 else 1.0) + turn * 4.0
			var total: float = cost[key] + step
			var next_key := [next, d]
			if total < cost.get(next_key, INF):
				cost[next_key] = total
				previous[next_key] = key
				_push(queue, [total + _guess(next, to), next, d])
	return []


func _guess(a: Vector2i, b: Vector2i) -> float:
	var d := (a - b).abs()
	return maxi(d.x, d.y) + 0.4142 * mini(d.x, d.y)


func _push(heap: Array, item: Array):
	heap.append(item)
	var i := heap.size() - 1
	while i > 0 and heap[(i - 1) / 2][0] > heap[i][0]:
		var up := (i - 1) / 2
		var swap = heap[up]
		heap[up] = heap[i]
		heap[i] = swap
		i = up


func _pop(heap: Array) -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if heap.is_empty():
		return top
	heap[0] = last
	var i := 0
	while true:
		var least := i
		for child in [i * 2 + 1, i * 2 + 2]:
			if child < heap.size() and heap[child][0] < heap[least][0]:
				least = child
		if least == i:
			return top
		var swap = heap[least]
		heap[least] = heap[i]
		heap[i] = swap
		i = least
	return top


func _corners(path: Array) -> Array:
	var corners := [_at(path[0])]
	for i in range(1, path.size() - 1):
		if path[i] - path[i - 1] != path[i + 1] - path[i]:
			corners.append(_at(path[i]))
	corners.append(_at(path[-1]))
	return corners
