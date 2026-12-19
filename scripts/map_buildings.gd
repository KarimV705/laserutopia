class_name MapBuildings
## Small landmarks of Africa, half ancient, half from the future: mud-brick
## towers with antennas, steep pyramids with floating caps, round villages,
## stelae, dishes in the desert. Each is one mesh of stone and one of lamps.

## Province node name → [kind, position in map pixels]. Edit freely; keep them
## off the names, rivers and borders.
const PLACES := {
	"Mauretania": [["arch", Vector2(1419, 1055)]],
	"Africa": [["lighthouse", Vector2(1997, 1121)]],
	"Cyrenaica": [["arch", Vector2(2745, 1214)]],
	"Aegyptus": [["pyramid", Vector2(3417, 1666)]],
	"Gaetulia": [["tower", Vector2(1890, 1308)]],
	"Garamantes": [["tower", Vector2(2046, 1664)], ["station", Vector2(2256, 1654)]],
	"Deserta": [["station", Vector2(1594, 1467)]],
	"Autololes": [["tower", Vector2(811, 1606)]],
	"Perorsi": [["village", Vector2(950, 2017)]],
	"Tibesti": [["station", Vector2(2205, 1813)]],
	"LibyaInterior": [["tower", Vector2(2785, 1609)]],
	"Meroe": [["nubian", Vector2(3265, 1952)]],
	"AethiopiaInterior": [["village", Vector2(3243, 2402)]],
	"Sudd": [["village", Vector2(3325, 2613)]],
	"Axum": [["stelae", Vector2(3686, 2232)]],
	"AethiopiaMontana": [["stelae", Vector2(3633, 2603)]],
	"Barbaria": [["lighthouse", Vector2(4175, 2526)]],
	"Azania": [["village", Vector2(3613, 3249)]],
	"Nigritia": [["tower", Vector2(1887, 2077)], ["village", Vector2(1507, 1977)]],
	"Hesperia": [["lighthouse", Vector2(621, 2288)]],
	"LitusSilvarum": [["village", Vector2(1090, 2616)]],
	"TheonOchema": [["tower", Vector2(1701, 2614)]],
	"Agisymba": [["village", Vector2(2330, 2169)]],
	"SilvaMagna": [["station", Vector2(2513, 3238)]],
	"Pygmaei": [["village", Vector2(3034, 3035)]],
	"TerraeOccidentales": [["tower", Vector2(2632, 3981)]],
	"Zambezia": [["enclosure", Vector2(3174, 4221)]],
	"Sofala": [["enclosure", Vector2(3665, 3989)]],
	"DesertaAustralis": [["station", Vector2(2482, 4337)]],
	"FinisTerrae": [["lighthouse", Vector2(2961, 5066)]],
	"Menuthias": [["village", Vector2(4148, 4388)]],
}

const SAND := Color(0.95, 0.84, 0.72)
const CLAY := Color(0.88, 0.66, 0.55)
const THATCH := Color(0.8, 0.68, 0.5)
const WHITE := Color(0.97, 0.95, 0.99)
const DARK := Color(0.2, 0.24, 0.5)

var _stone := SurfaceTool.new()
var _lamps := SurfaceTool.new()


## {"stone": ArrayMesh, "lamps": ArrayMesh}, standing on y = 0, about 1 unit high.
static func create(kind: String) -> Dictionary:
	var b := MapBuildings.new()
	b._stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	b._lamps.begin(Mesh.PRIMITIVE_TRIANGLES)
	b.call("_" + kind)
	return {"stone": b._stone.commit(), "lamps": b._lamps.commit()}


# --- the landmarks ---------------------------------------------------------

## Giza: a great pyramid whose capstone hovers over it, and a small one.
func _pyramid():
	_solid(_stone, SAND, Vector3.ZERO, 0.62, 0.1, 0.0, 0.62, 4)
	_solid(_lamps, Color.WHITE, Vector3.ZERO, 0.1, 0.1, 0.64, 0.66, 4)
	_solid(_stone, WHITE, Vector3.ZERO, 0.1, 0.0, 0.72, 0.84, 4)
	_solid(_stone, SAND, Vector3(0.72, 0, 0.28), 0.28, 0.0, 0.0, 0.34, 4)


## Meroe: three steep pyramids with lit caps.
func _nubian():
	for p in [[Vector3(-0.36, 0, 0.06), 0.8], [Vector3(0.06, 0, -0.12), 1.0], [Vector3(0.42, 0, 0.12), 0.66]]:
		var s: float = p[1]
		_solid(_stone, CLAY, p[0], 0.26 * s, 0.05 * s, 0.0, 0.72 * s, 4)
		_solid(_lamps, Color.WHITE, p[0], 0.05 * s, 0.0, 0.72 * s, 0.88 * s, 4)
		_solid(_stone, DARK, p[0] + Vector3(0, 0, 0.2 * s), 0.09 * s, 0.07 * s, 0.0, 0.18 * s, 4)


## Sahara and Sahel: a mud-brick tower bristling with beams, with a mast on top.
func _tower():
	for p in [[Vector3.ZERO, 0.22, 1.0], [Vector3(-0.3, 0, 0.04), 0.19, 0.5], [Vector3(0.3, 0, 0.04), 0.19, 0.62]]:
		var at: Vector3 = p[0]
		var r: float = p[1]
		var h: float = p[2]
		_solid(_stone, CLAY, at, r, r * 0.55, 0.0, h, 4)
		_solid(_stone, SAND, at, r * 0.55, 0.0, h, h + 0.16, 4)
		# Beam ends in rows on the front wall.
		for level in [0.45, 0.7]:
			var wall := lerpf(r, r * 0.55, level) * 0.7071
			for x in [-0.5, 0.5]:
				_box(_stone, DARK, at + Vector3(wall * x, h * level, wall), Vector3(0.03, 0.03, 0.07))
		_box(_lamps, Color.WHITE, at + Vector3(0, h * 0.18, r * 0.66), Vector3(0.08, 0.17, 0.03))
	_solid(_stone, DARK, Vector3.ZERO, 0.014, 0.01, 1.1, 1.36, 4)
	_solid(_lamps, Color.WHITE, Vector3.ZERO, 0.0, 0.045, 1.34, 1.39, 4)
	_solid(_lamps, Color.WHITE, Vector3.ZERO, 0.045, 0.0, 1.39, 1.45, 4)


## A round village: thatched huts about a glass dome.
func _village():
	_solid(_stone, WHITE, Vector3.ZERO, 0.24, 0.24, 0.0, 0.06, 10)
	_solid(_lamps, Color.WHITE, Vector3.ZERO, 0.21, 0.17, 0.06, 0.17, 10)
	_solid(_stone, WHITE, Vector3.ZERO, 0.17, 0.0, 0.17, 0.27, 10)
	for i in 5:
		var at := Vector3(cos(TAU * i / 5 + 0.3), 0, sin(TAU * i / 5 + 0.3)) * 0.48
		_solid(_stone, CLAY, at, 0.13, 0.13, 0.0, 0.16, 8)
		_solid(_stone, THATCH, at, 0.2, 0.0, 0.15, 0.4, 8)
		_box(_lamps, Color.WHITE, at + Vector3(0, 0.07, 0.125), Vector3(0.06, 0.1, 0.02))


## Axum: carved stelae with rows of lit windows.
func _stelae():
	for p in [[Vector3(-0.3, 0, 0.05), 0.7], [Vector3(0.02, 0, 0), 1.15], [Vector3(0.32, 0, 0.1), 0.5]]:
		var at: Vector3 = p[0]
		var h: float = p[1]
		_solid(_stone, WHITE, at, 0.14, 0.14, 0.0, 0.05, 4)
		_solid(_stone, SAND, at, 0.11, 0.075, 0.05, h, 4)
		_solid(_stone, SAND, at, 0.075, 0.02, h, h + 0.07, 4)
		for i in int(h / 0.16):
			var y := 0.14 + i * 0.16
			var z := lerpf(0.11, 0.075, y / h) * 0.7071
			_box(_lamps, Color.WHITE, at + Vector3(0, y, z), Vector3(0.06, 0.07, 0.015))


## Great Zimbabwe: a ring wall with a conical tower, a light running round it.
func _enclosure():
	for i in 14:
		if i == 4:
			continue  # the gate
		var a0 := TAU * i / 14
		var a1 := TAU * (i + 1) / 14
		var middle := Vector3(cos((a0 + a1) / 2), 0, sin((a0 + a1) / 2)) * 0.5
		_solid(_stone, SAND, middle, 0.135, 0.12, 0.0, 0.24, 6)
		_solid(_lamps, Color.WHITE, middle, 0.06, 0.06, 0.24, 0.26, 6)
	_solid(_stone, CLAY, Vector3(0.12, 0, -0.1), 0.17, 0.1, 0.0, 0.66, 10)
	_solid(_lamps, Color.WHITE, Vector3(0.12, 0, -0.1), 0.1, 0.0, 0.66, 0.74, 10)
	_solid(_stone, CLAY, Vector3(-0.17, 0, 0.1), 0.12, 0.1, 0.0, 0.2, 8)


## The Pharos: three storeys and the lamp.
func _lighthouse():
	_solid(_stone, WHITE, Vector3.ZERO, 0.42, 0.42, 0.0, 0.08, 4)
	_solid(_stone, SAND, Vector3.ZERO, 0.24, 0.18, 0.08, 0.6, 4)
	_solid(_stone, WHITE, Vector3.ZERO, 0.13, 0.11, 0.6, 0.86, 8)
	_solid(_lamps, Color.WHITE, Vector3.ZERO, 0.08, 0.08, 0.86, 0.98, 8)
	_solid(_stone, DARK, Vector3.ZERO, 0.12, 0.0, 0.98, 1.12, 8)


## Roman Africa: a triumphal arch with a lit inscription.
func _arch():
	for x in [-0.27, 0.27]:
		_box(_stone, WHITE, Vector3(x, 0.24, 0), Vector3(0.2, 0.48, 0.26))
	_box(_stone, WHITE, Vector3(0, 0.6, 0), Vector3(0.78, 0.24, 0.3))
	_box(_stone, SAND, Vector3(0, 0.74, 0), Vector3(0.84, 0.05, 0.36))
	_box(_lamps, Color.WHITE, Vector3(0, 0.61, 0.152), Vector3(0.5, 0.09, 0.01))


## The deep desert listens to the sky: a dish on a mud-brick base.
func _station():
	_solid(_stone, CLAY, Vector3.ZERO, 0.34, 0.26, 0.0, 0.2, 6)
	_solid(_stone, DARK, Vector3.ZERO, 0.05, 0.04, 0.2, 0.46, 6)
	_solid(_stone, WHITE, Vector3.ZERO, 0.06, 0.46, 0.44, 0.66, 12, false)
	_solid(_lamps, Color.WHITE, Vector3.ZERO, 0.46, 0.49, 0.66, 0.68, 12, false)
	_solid(_stone, DARK, Vector3.ZERO, 0.016, 0.016, 0.46, 0.84, 4)
	_solid(_lamps, Color.WHITE, Vector3.ZERO, 0.045, 0.0, 0.84, 0.92, 6)
	for x in [-0.5, 0.5]:
		_solid(_stone, CLAY, Vector3(x, 0, 0.16), 0.1, 0.07, 0.0, 0.16, 4)


# --- solids ------------------------------------------------------------------

## A tapering body of `sides` walls between two heights. Four-sided ones stand
## with a wall to the viewer.
func _solid(st: SurfaceTool, color: Color, at: Vector3, r0: float, r1: float, y0: float, y1: float, sides: int, capped := true):
	var turn := PI / sides
	for i in sides:
		var a := Vector3(cos(TAU * i / sides + turn), 0, sin(TAU * i / sides + turn))
		var b := Vector3(cos(TAU * (i + 1) / sides + turn), 0, sin(TAU * (i + 1) / sides + turn))
		var up0 := at + Vector3(0, y0, 0)
		var up1 := at + Vector3(0, y1, 0)
		var out := a + b
		if r0 > 0.0:
			_triangle(st, color, up0 + a * r0, up0 + b * r0, up1 + b * r1, out)
		if r1 > 0.0:
			_triangle(st, color, up0 + a * r0, up1 + b * r1, up1 + a * r1, out)
			if capped:
				_triangle(st, color, up1, up1 + a * r1, up1 + b * r1, Vector3.UP)
			else:
				# An open bowl shows its inside too.
				_triangle(st, color, up0 + a * r0, up0 + b * r0, up1 + b * r1, -out)
				_triangle(st, color, up0 + a * r0, up1 + b * r1, up1 + a * r1, -out)


func _box(st: SurfaceTool, color: Color, centre: Vector3, size: Vector3):
	var h := size / 2
	for axis in 3:
		var u := Vector3.ZERO
		var v := Vector3.ZERO
		var n := Vector3.ZERO
		n[axis] = h[axis]
		u[(axis + 1) % 3] = h[(axis + 1) % 3]
		v[(axis + 2) % 3] = h[(axis + 2) % 3]
		for way in [-1.0, 1.0]:
			var c: Vector3 = centre + n * way
			_triangle(st, color, c - u - v, c + u - v, c + u + v, n * way)
			_triangle(st, color, c - u - v, c + u + v, c - u + v, n * way)


## Wound so that its front looks along `out`.
func _triangle(st: SurfaceTool, color: Color, a: Vector3, b: Vector3, c: Vector3, out: Vector3):
	var normal := (c - a).cross(b - a).normalized()
	if normal.dot(out) < 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	for p in [a, b, c]:
		st.set_color(color)
		st.set_normal(normal)
		st.add_vertex(p)
