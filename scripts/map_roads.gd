class_name MapRoads
## Written by tools/lay_roads.gd, do not edit by hand. In map pixels.

## Province node name → its city.
const CITIES := {
	"Mauretania": Vector2(1106, 1153),
	"Numidia": Vector2(1754, 1105),
	"Africa": Vector2(2042, 1153),
	"Cyrenaica": Vector2(2594, 1345),
	"Aegyptus": Vector2(3242, 1297),
	"Garamantes": Vector2(2354, 1825),
	"Agisymba": Vector2(2738, 2521),
	"SilvaMagna": Vector2(2210, 3265),
	"Gaetulia": Vector2(1634, 1177),
	"Deserta": Vector2(1106, 1849),
	"Nigritia": Vector2(1226, 2641),
	"Meroe": Vector2(3434, 2065),
	"Axum": Vector2(3938, 2665),
	"Azania": Vector2(3434, 3625),
	"LibyaInterior": Vector2(2906, 1897),
}

## [is it a Roman road, its corners].
const ROADS := [
	[true, [Vector2(1106, 1153), Vector2(1106, 1057), Vector2(1154, 1009), Vector2(1346, 1009), Vector2(1370, 1033), Vector2(1466, 1033), Vector2(1490, 1057), Vector2(1490, 1081), Vector2(1514, 1105), Vector2(1658, 1105), Vector2(1682, 1129), Vector2(1706, 1129), Vector2(1730, 1105), Vector2(1754, 1105)]],
	[true, [Vector2(1754, 1105), Vector2(1874, 1105), Vector2(1898, 1129), Vector2(2018, 1129), Vector2(2042, 1153)]],
	[true, [Vector2(2594, 1345), Vector2(2642, 1393), Vector2(2834, 1393), Vector2(2858, 1369), Vector2(2930, 1369), Vector2(2978, 1417), Vector2(3122, 1417), Vector2(3242, 1297)]],
	[false, [Vector2(2042, 1153), Vector2(2042, 1273), Vector2(2090, 1321), Vector2(2474, 1321), Vector2(2522, 1369), Vector2(2522, 1657), Vector2(2354, 1825)]],
	[false, [Vector2(2354, 1825), Vector2(2450, 1825), Vector2(2738, 2113), Vector2(2738, 2521)]],
	[false, [Vector2(2738, 2521), Vector2(2690, 2521), Vector2(2474, 2737), Vector2(2474, 3097), Vector2(2306, 3265), Vector2(2210, 3265)]],
	[false, [Vector2(1106, 1153), Vector2(1130, 1177), Vector2(1634, 1177)]],
	[false, [Vector2(1634, 1177), Vector2(1586, 1177), Vector2(1490, 1273), Vector2(1490, 1585), Vector2(1226, 1849), Vector2(1106, 1849)]],
	[false, [Vector2(1106, 1849), Vector2(1226, 1969), Vector2(1226, 2641)]],
	[false, [Vector2(3242, 1297), Vector2(3194, 1345), Vector2(3194, 1993), Vector2(3266, 2065), Vector2(3434, 2065)]],
	[false, [Vector2(3434, 2065), Vector2(3434, 2185), Vector2(3746, 2497), Vector2(3746, 2593), Vector2(3818, 2665), Vector2(3938, 2665)]],
	[false, [Vector2(3938, 2665), Vector2(3890, 2665), Vector2(3698, 2857), Vector2(3698, 3409), Vector2(3482, 3625), Vector2(3434, 3625)]],
	[false, [Vector2(2594, 1345), Vector2(2594, 1729), Vector2(2738, 1873), Vector2(2882, 1873), Vector2(2906, 1897)]],
	[false, [Vector2(2906, 1897), Vector2(3098, 1897), Vector2(3266, 2065), Vector2(3434, 2065)]],
	[false, [Vector2(3434, 2065), Vector2(3194, 2065), Vector2(2738, 2521)]],
]
