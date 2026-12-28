class_name MapRoads
## Written by tools/lay_roads.gd, do not edit by hand. In map pixels.

## Province node name → its city.
const CITIES := {
	"Mauretania": Vector2(1106, 1153),
	"Numidia": Vector2(1850, 1105),
	"Africa": Vector2(2282, 1201),
	"Cyrenaica": Vector2(2858, 1249),
	"Aegyptus": Vector2(3290, 1297),
	"Garamantes": Vector2(2330, 1441),
	"Agisymba": Vector2(2714, 2497),
	"SilvaMagna": Vector2(2234, 3217),
	"Gaetulia": Vector2(1490, 1321),
	"Deserta": Vector2(1250, 1705),
	"Nigritia": Vector2(1850, 2281),
	"Meroe": Vector2(3458, 1801),
	"Axum": Vector2(3962, 2617),
	"Azania": Vector2(3434, 3505),
	"LibyaInterior": Vector2(2906, 1777),
}

## [is it a Roman road, its corners].
const ROADS := [
	[true, [Vector2(1106, 1153), Vector2(1106, 1057), Vector2(1154, 1009), Vector2(1346, 1009), Vector2(1370, 1033), Vector2(1634, 1033), Vector2(1706, 1105), Vector2(1850, 1105)]],
	[true, [Vector2(1850, 1105), Vector2(1898, 1153), Vector2(1994, 1153), Vector2(2090, 1249), Vector2(2162, 1249), Vector2(2186, 1225), Vector2(2258, 1225), Vector2(2282, 1201)]],
	[true, [Vector2(2858, 1249), Vector2(2954, 1249), Vector2(3002, 1297), Vector2(3290, 1297)]],
	[false, [Vector2(2282, 1201), Vector2(2282, 1393), Vector2(2330, 1441)]],
	[false, [Vector2(2330, 1441), Vector2(2426, 1441), Vector2(2498, 1513), Vector2(2498, 2329), Vector2(2666, 2497), Vector2(2714, 2497)]],
	[false, [Vector2(2714, 2497), Vector2(2714, 2881), Vector2(2378, 3217), Vector2(2234, 3217)]],
	[false, [Vector2(1106, 1153), Vector2(1274, 1321), Vector2(1490, 1321)]],
	[false, [Vector2(1490, 1321), Vector2(1250, 1561), Vector2(1250, 1705)]],
	[false, [Vector2(1250, 1705), Vector2(1442, 1705), Vector2(1778, 2041), Vector2(1778, 2233), Vector2(1826, 2281), Vector2(1850, 2281)]],
	[false, [Vector2(3290, 1297), Vector2(3242, 1297), Vector2(3194, 1345), Vector2(3194, 1609), Vector2(3386, 1801), Vector2(3458, 1801)]],
	[false, [Vector2(3458, 1801), Vector2(3482, 1801), Vector2(3578, 1897), Vector2(3578, 2257), Vector2(3938, 2617), Vector2(3962, 2617)]],
	[false, [Vector2(3962, 2617), Vector2(3914, 2617), Vector2(3818, 2713), Vector2(3818, 3169), Vector2(3482, 3505), Vector2(3434, 3505)]],
	[false, [Vector2(2858, 1249), Vector2(2930, 1249), Vector2(3098, 1417), Vector2(3098, 1729), Vector2(3050, 1777), Vector2(2906, 1777)]],
	[false, [Vector2(2906, 1777), Vector2(2930, 1801), Vector2(3458, 1801)]],
	[false, [Vector2(3458, 1801), Vector2(3410, 1801), Vector2(3338, 1873), Vector2(3338, 1993), Vector2(2834, 2497), Vector2(2714, 2497)]],
]
