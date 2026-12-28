class_name MapBuildings
## Small landmarks of Africa, half ancient, half from the future: mud-brick
## towers with antennas, steep pyramids with floating caps, round villages,
## stelae, dishes in the desert. Each is one mesh of stone and one of lamps.

## Province node name → [kind, position in map pixels]. Edit freely; keep them
## off the names, rivers and borders.
const PLACES := {
	"Mauretania": [["arch", Vector2(1419, 1055)]],
	"Cyrenaica": [["arch", Vector2(2745, 1214)]],
	"Aegyptus": [["pyramid", Vector2(3417, 1666)]],
	"Gaetulia": [["tower", Vector2(1890, 1308)]],
	"Garamantes": [["tower", Vector2(2046, 1664)], ["station", Vector2(2256, 1654)], ["station", Vector2(2205, 1813)]],
	"LibyaInterior": [["tower", Vector2(2785, 1609)]],
	"Deserta": [["station", Vector2(1594, 1467)], ["tower", Vector2(811, 1606)], ["village", Vector2(950, 2017)]],
	"Meroe": [["nubian", Vector2(3265, 1952)]],
	"Axum": [["stelae", Vector2(3686, 2232)], ["stelae", Vector2(3633, 2603)], ["lighthouse", Vector2(4175, 2526)]],
	"Azania": [["village", Vector2(3613, 3249)]],
	"Nigritia": [["tower", Vector2(1887, 2077)], ["village", Vector2(1507, 1977)], ["lighthouse", Vector2(621, 2288)], ["village", Vector2(1090, 2616)]],
	"Agisymba": [["village", Vector2(2330, 2169)], ["village", Vector2(3243, 2402)], ["village", Vector2(3325, 2613)]],
	"SilvaMagna": [["station", Vector2(2513, 3238)], ["tower", Vector2(1701, 2614)], ["village", Vector2(3034, 3035)], ["tower", Vector2(2632, 3981)]],
	"FinisTerrae": [["lighthouse", Vector2(2961, 5066)], ["enclosure", Vector2(3174, 4221)], ["enclosure", Vector2(3665, 3989)], ["station", Vector2(2482, 4337)], ["village", Vector2(4148, 4388)]],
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


# --- the strategic objects (MapObjects) ------------------------------------

const PANEL := Color(0.16, 0.26, 0.62)
const GOLD := Color(1.0, 0.82, 0.36)
const LEAF := Color(0.45, 0.68, 0.5)
const POOL := Color(0.3, 0.62, 0.95)
const PURPLE := Color(0.66, 0.24, 0.56)


## Rows of solar panels turned to the south, a mast with a lamp behind them.
func _solar():
	for row in 3:
		for column in 3:
			var at := Vector3((column - 1) * 0.5, 0, (row - 1) * 0.36 + 0.08)
			_solid(_stone, DARK, at, 0.03, 0.03, 0.0, 0.14, 4)
			_slab(_stone, WHITE, at + Vector3(0, 0.15, 0), Vector3(0.44, 0.02, 0.28), 0.6)
			_slab(_stone, PANEL, at + Vector3(0, 0.166, 0.004), Vector3(0.4, 0.015, 0.24), 0.6)
	_solid(_stone, WHITE, Vector3(0, 0, -0.52), 0.09, 0.06, 0.0, 0.62, 6)
	_solid(_lamps, Color.WHITE, Vector3(0, 0, -0.52), 0.1, 0.1, 0.62, 0.72, 8)
	_solid(_stone, DARK, Vector3(0, 0, -0.52), 0.12, 0.0, 0.72, 0.8, 8)


## A hill with a lit adit, a headframe and a heap of ore.
func _mine(ore := Color(0.55, 0.5, 0.62)):
	_solid(_stone, CLAY, Vector3(-0.15, 0, -0.12), 0.55, 0.2, 0.0, 0.5, 7)
	_box(_stone, DARK, Vector3(-0.15, 0.14, 0.34), Vector3(0.24, 0.28, 0.06))
	_box(_lamps, Color.WHITE, Vector3(-0.15, 0.12, 0.375), Vector3(0.13, 0.2, 0.01))
	for x in [0.32, 0.56]:
		_box(_stone, DARK, Vector3(x, 0.32, 0.02), Vector3(0.04, 0.64, 0.04))
	_box(_stone, WHITE, Vector3(0.44, 0.65, 0.02), Vector3(0.36, 0.06, 0.12))
	_solid(_stone, ore, Vector3(0.36, 0, 0.36), 0.2, 0.0, 0.0, 0.2, 6)
	_solid(_stone, ore, Vector3(0.58, 0, 0.3), 0.13, 0.0, 0.0, 0.13, 6)


func _silver():
	_mine(Color(0.93, 0.96, 1.05))


func _gold():
	_mine(GOLD)


## Vats of purple under an open roof.
func _dyeworks():
	for i in 3:
		var at := Vector3((i - 1) * 0.42, 0, 0.18)
		_solid(_stone, SAND, at, 0.18, 0.18, 0.0, 0.18, 10)
		_solid(_stone, PURPLE, at, 0.14, 0.14, 0.18, 0.19, 10)
	_box(_stone, WHITE, Vector3(0, 0.2, -0.25), Vector3(1.0, 0.4, 0.3))
	_box(_stone, PURPLE, Vector3(0, 0.43, -0.25), Vector3(1.1, 0.06, 0.4))
	for x in [-0.3, 0.0, 0.3]:
		_box(_lamps, Color.WHITE, Vector3(x, 0.2, -0.095), Vector3(0.12, 0.18, 0.01))


## A quay with two cranes over a ship.
func _port():
	_box(_stone, SAND, Vector3(0, 0.05, -0.15), Vector3(1.2, 0.1, 0.4))
	for x in [-0.36, 0.36]:
		_box(_stone, DARK, Vector3(x, 0.38, -0.15), Vector3(0.06, 0.6, 0.06))
		_box(_stone, WHITE, Vector3(x, 0.68, 0.05), Vector3(0.07, 0.06, 0.6))
		_box(_lamps, Color.WHITE, Vector3(x, 0.74, -0.15), Vector3(0.06, 0.05, 0.06))
	_box(_stone, POOL, Vector3(0, 0.01, 0.3), Vector3(1.2, 0.02, 0.5))
	_box(_stone, CLAY, Vector3(0, 0.08, 0.3), Vector3(0.62, 0.12, 0.2))
	_box(_stone, WHITE, Vector3(0, 0.32, 0.3), Vector3(0.02, 0.4, 0.02))
	_box(_stone, WHITE, Vector3(0.12, 0.34, 0.3), Vector3(0.24, 0.24, 0.015))


## Domed silos of the Nile in two rows.
func _granary():
	for row in 2:
		for i in 3:
			var at := Vector3((i - 1) * 0.38, 0, row * 0.36 - 0.2)
			_solid(_stone, SAND, at, 0.17, 0.17, 0.0, 0.36, 10)
			_solid(_stone, WHITE, at, 0.17, 0.09, 0.36, 0.48, 10)
			_solid(_stone, CLAY, at, 0.09, 0.0, 0.48, 0.54, 10)
			_box(_lamps, Color.WHITE, at + Vector3(0, 0.1, 0.168), Vector3(0.08, 0.14, 0.01))


## Three dishes of different size that listen to the night.
func _ear():
	for p in [[Vector3(0, 0, -0.12), 1.0], [Vector3(-0.52, 0, 0.26), 0.55], [Vector3(0.52, 0, 0.26), 0.55]]:
		var at: Vector3 = p[0]
		var s: float = p[1]
		_solid(_stone, DARK, at, 0.1 * s, 0.06 * s, 0.0, 0.42 * s, 6)
		_solid(_stone, WHITE, at, 0.08 * s, 0.5 * s, 0.4 * s, 0.64 * s, 14, false)
		_solid(_lamps, Color.WHITE, at, 0.5 * s, 0.53 * s, 0.64 * s, 0.67 * s, 14, false)
		_solid(_stone, DARK, at, 0.02 * s, 0.02 * s, 0.42 * s, 0.9 * s, 4)
		_solid(_lamps, Color.WHITE, at, 0.06 * s, 0.0, 0.9 * s, 1.0 * s, 6)


## Water, palms and the little temple of Ammon.
func _oasis():
	_solid(_stone, SAND, Vector3(0, 0, 0.15), 0.62, 0.56, 0.0, 0.03, 14)
	_solid(_stone, POOL, Vector3(0, 0, 0.15), 0.46, 0.46, 0.03, 0.04, 14)
	for p in [Vector3(-0.56, 0, 0.0), Vector3(0.56, 0, 0.1), Vector3(-0.4, 0, 0.56), Vector3(0.36, 0, 0.58)]:
		_solid(_stone, THATCH, p, 0.035, 0.025, 0.0, 0.42, 5)
		_solid(_stone, LEAF, p, 0.24, 0.0, 0.38, 0.52, 6)
	_box(_stone, WHITE, Vector3(0, 0.15, -0.42), Vector3(0.5, 0.3, 0.26))
	_box(_stone, SAND, Vector3(0, 0.33, -0.42), Vector3(0.58, 0.06, 0.34))
	_box(_lamps, Color.WHITE, Vector3(0, 0.12, -0.285), Vector3(0.12, 0.2, 0.01))


## Furnaces whose mouths never go dark.
func _forge():
	for p in [[Vector3(-0.4, 0, 0.05), 0.8], [Vector3(0.08, 0, -0.14), 1.1], [Vector3(0.48, 0, 0.12), 0.7]]:
		var s: float = p[1]
		_solid(_stone, CLAY, p[0], 0.27 * s, 0.13 * s, 0.0, 0.72 * s, 8)
		_solid(_stone, DARK, p[0], 0.15 * s, 0.15 * s, 0.72 * s, 0.78 * s, 8)
		_solid(_lamps, Color.WHITE, p[0], 0.11 * s, 0.0, 0.78 * s, 0.98 * s, 6)
		_box(_lamps, Color.WHITE, p[0] + Vector3(0, 0.1 * s, 0.25 * s), Vector3(0.13 * s, 0.14 * s, 0.04))


## A ring of mirrors that throws the sun at one tower.
func _mirrors():
	for i in 10:
		var turn := TAU * i / 10
		var at := Vector3(cos(turn), 0, sin(turn)) * 0.62
		_solid(_stone, DARK, at, 0.025, 0.025, 0.0, 0.12, 4)
		_slab(_stone, Color(0.72, 0.88, 1.1), at + Vector3(0, 0.16, 0), Vector3(0.24, 0.02, 0.2), 0.5)
	_solid(_stone, WHITE, Vector3.ZERO, 0.13, 0.08, 0.0, 0.8, 8)
	_solid(_lamps, Color.WHITE, Vector3.ZERO, 0.13, 0.13, 0.8, 0.98, 8)
	_solid(_stone, DARK, Vector3.ZERO, 0.14, 0.0, 0.98, 1.1, 8)


## One stele, taller than any other; its tip hovers.
func _obelisk():
	_solid(_stone, WHITE, Vector3.ZERO, 0.36, 0.36, 0.0, 0.08, 4)
	_solid(_stone, SAND, Vector3.ZERO, 0.24, 0.24, 0.08, 0.16, 4)
	_solid(_stone, CLAY, Vector3.ZERO, 0.16, 0.09, 0.16, 1.2, 4)
	_solid(_lamps, Color.WHITE, Vector3.ZERO, 0.08, 0.08, 1.24, 1.27, 4)
	_solid(_stone, WHITE, Vector3.ZERO, 0.09, 0.0, 1.32, 1.52, 4)
	for y in [0.4, 0.62, 0.84]:
		_box(_lamps, Color.WHITE, Vector3(0, y, 0.115 - y * 0.03), Vector3(0.07, 0.1, 0.01))


## White heaps of salt and a shed.
func _salt():
	for p in [[Vector3(-0.42, 0, 0.1), 0.3], [Vector3(0.02, 0, 0.26), 0.36], [Vector3(0.44, 0, 0.04), 0.26], [Vector3(-0.1, 0, -0.3), 0.24]]:
		_solid(_stone, Color(1.05, 1.05, 1.1), p[0], p[1], 0.0, 0.0, p[1] * 1.1, 8)
	_box(_stone, CLAY, Vector3(0.42, 0.13, -0.36), Vector3(0.36, 0.26, 0.24))
	_box(_lamps, Color.WHITE, Vector3(0.42, 0.12, -0.235), Vector3(0.1, 0.14, 0.01))


## A wall across the water with its sluices lit.
func _dam():
	_box(_stone, POOL, Vector3(0, 0.16, -0.32), Vector3(1.2, 0.32, 0.4))
	_box(_stone, WHITE, Vector3(0, 0.24, -0.06), Vector3(1.3, 0.48, 0.14))
	for x in [-0.42, -0.14, 0.14, 0.42]:
		_box(_stone, SAND, Vector3(x + 0.14, 0.26, 0.03), Vector3(0.05, 0.52, 0.06))
		_box(_lamps, Color.WHITE, Vector3(x, 0.14, 0.015), Vector3(0.1, 0.12, 0.01))
	_box(_stone, POOL, Vector3(0, 0.01, 0.3), Vector3(0.7, 0.02, 0.6))


## A tree above the forest; amber glows in its crown.
func _tree():
	_solid(_stone, THATCH, Vector3.ZERO, 0.16, 0.08, 0.0, 0.7, 7)
	for p in [[Vector3.ZERO, 0.52, 0.62, 1.0], [Vector3.ZERO, 0.36, 0.86, 1.24]]:
		_solid(_stone, LEAF, p[0], p[1], 0.06, p[2], p[3], 9)
	for i in 6:
		var at := Vector3(cos(TAU * i / 6), 0, sin(TAU * i / 6)) * 0.44
		_solid(_lamps, Color.WHITE, at, 0.0, 0.06, 0.5, 0.58, 5)
		_solid(_lamps, Color.WHITE, at, 0.06, 0.0, 0.58, 0.66, 5)
	for p in [Vector3(-0.5, 0, 0.32), Vector3(0.52, 0, 0.26), Vector3(0.1, 0, 0.56)]:
		_solid(_stone, LEAF, p, 0.16, 0.0, 0.0, 0.36, 7)


## A cut diamond as large as a house, held by three claws.
func _diamond():
	_solid(_stone, WHITE, Vector3.ZERO, 0.46, 0.4, 0.0, 0.08, 12)
	for i in 3:
		var at := Vector3(cos(TAU * i / 3 + 0.5), 0, sin(TAU * i / 3 + 0.5)) * 0.32
		_solid(_stone, DARK, at, 0.05, 0.03, 0.08, 0.6, 5)
	_solid(_stone, Color(0.4, 0.74, 1.05), Vector3.ZERO, 0.0, 0.32, 0.2, 0.64, 8)
	_solid(_lamps, Color.WHITE, Vector3.ZERO, 0.32, 0.32, 0.64, 0.67, 8)
	_solid(_stone, Color(0.62, 0.88, 1.1), Vector3.ZERO, 0.32, 0.18, 0.67, 0.82, 8)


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


## A thin plate leaning to the viewer by `tilt` radians.
func _slab(st: SurfaceTool, color: Color, centre: Vector3, size: Vector3, tilt: float):
	var h := size / 2
	var turn := Basis(Vector3.RIGHT, tilt)
	for axis in 3:
		var u := Vector3.ZERO
		var v := Vector3.ZERO
		var n := Vector3.ZERO
		n[axis] = h[axis]
		u[(axis + 1) % 3] = h[(axis + 1) % 3]
		v[(axis + 2) % 3] = h[(axis + 2) % 3]
		for way in [-1.0, 1.0]:
			var c: Vector3 = centre + turn * (n * way)
			var a := turn * u
			var b := turn * v
			_triangle(st, color, c - a - b, c + a - b, c + a + b, turn * (n * way))
			_triangle(st, color, c - a - b, c + a + b, c - a + b, turn * (n * way))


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
