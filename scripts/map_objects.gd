class_name MapObjects
## The strategic objects: one in every province of Africa. Rome gets what an
## object gives every turn while it holds the province (Consequences), and three
## of them are the parts of the Great Laser, the aim of the campaign.
##
## Province node name →
##   kind     what MapBuildings models
##   name     printed under it on the map
##   at       its place, in map pixels; run tools/place_names.gd and
##            tools/lay_roads.gd after moving it
##   label    where the middle of the name stands from there, if not under it
##   gives    resources a turn, by the ids of GameState.RESOURCES
##   defence  strength the legions have to break before the province falls
##   part     true for a part of the Great Laser
## The names, the gifts and the defences are drafts.

const ITEMS := {
	# --- in Roman hands from the start ---
	"Africa": {"kind": "solar", "name": "Солнечная электростанция", "at": Vector2(2008, 1006), "label": Vector2(335, -60), "gives": {"power": 8}, "defence": 0},
	"Mauretania": {"kind": "dyeworks", "name": "Пурпурные мастерские", "at": Vector2(1624, 1008), "label": Vector2(-260, -118), "gives": {"treasury": 20}, "defence": 0},
	"Numidia": {"kind": "mine", "name": "Железные рудники", "at": Vector2(1812, 978), "label": Vector2(-60, -150), "gives": {"production": 1}, "defence": 0},
	"Cyrenaica": {"kind": "port", "name": "Порт Аполлония", "at": Vector2(2965, 1290), "gives": {"treasury": 30}, "defence": 0},
	"Aegyptus": {"kind": "granary", "name": "Житницы Нила", "at": Vector2(3325, 1470), "gives": {"food": 3}, "defence": 0},
	# --- the first line beyond the frontier ---
	"Gaetulia": {"kind": "silver", "name": "Серебряные рудники", "at": Vector2(1350, 1319), "gives": {"treasury": 60}, "defence": 2},
	"Garamantes": {"kind": "ear", "name": "Ухо пустыни", "at": Vector2(2413, 1480), "gives": {"power": 4, "support": 1}, "defence": 3},
	"LibyaInterior": {"kind": "oasis", "name": "Оазис Аммона", "at": Vector2(2990, 1680), "gives": {"food": 4}, "defence": 2},
	"Meroe": {"kind": "forge", "name": "Плавильни Мероэ", "at": Vector2(3465, 1905), "gives": {"production": 4}, "defence": 4},
	# --- deeper ---
	"Deserta": {"kind": "mirrors", "name": "Зеркала пустыни", "at": Vector2(1690, 1725), "gives": {"power": 10}, "defence": 5, "part": true},
	"Axum": {"kind": "obelisk", "name": "Поющий обелиск", "at": Vector2(3880, 2520), "gives": {"support": 2}, "defence": 5, "part": true},
	"Nigritia": {"kind": "gold", "name": "Золотые прииски", "at": Vector2(2068, 2176), "gives": {"treasury": 120}, "defence": 4},
	"Agisymba": {"kind": "salt", "name": "Соляные копи", "at": Vector2(2493, 2370), "gives": {"treasury": 40, "food": 2}, "defence": 4},
	"Azania": {"kind": "dam", "name": "Плотина Лунных гор", "at": Vector2(3448, 3330), "gives": {"power": 6, "food": 2}, "defence": 5},
	"SilvaMagna": {"kind": "tree", "name": "Янтарное дерево", "at": Vector2(2240, 3045), "gives": {"power": 5}, "defence": 6},
	"FinisTerrae": {"kind": "diamond", "name": "Алмазный глаз", "at": Vector2(3010, 4060), "gives": {"treasury": 100}, "defence": 7, "part": true},
}


## The object of a province (its node name), or an empty dictionary.
static func of(node: String) -> Dictionary:
	return ITEMS.get(node, {})


## How many parts of the Great Laser there are.
static func parts() -> int:
	return ITEMS.values().filter(func(item): return item.get("part", false)).size()
