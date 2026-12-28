class_name OrderAnimation
extends Control
## Acts a decree out over the map: legions march and fire, crates of goods
## travel, fences go up. Everything is drawn in whole pixels of two and moves in
## jumps, like the windows of the terminal. TurnPlayback runs `t` from 0 to 1.

const STEPS := 30.0
const PIXEL := 2.0
const TILE := 34.0
## Order of the places when a decree is for all the legions or the industry.
const WORKS := "Нумидия"

## "#" ink, "+" the color of the sprite, "o" paper.
const SPRITES := {
	"shield": [
		".#######.", "#+++o+++#", "#+++o+++#", "#++ooo++#", "#ooooooo#", "#++ooo++#",
		"#+++o+++#", "#+++o+++#", ".#+++++#.", "..#####..",
	],
	"eagle": [
		"#....#....#", "##..###..##", "###.#+#.###", ".####+####.", "..##+++##..", "....#+#....",
		".....#.....", "...#####...", "...#ooo#...", "...#####...", ".....#.....", ".....#.....",
		".....#.....", ".....#.....", ".....#.....",
	],
	"flag": [
		"##..........", "#+++++......", "#++++++++++.", "#++++o++++++", "#+++ooo+++++", "#++++o+++++.",
		"#+++++++....", "##..........", "#...........", "#...........", "#...........", "#...........", "#...........",
	],
	"lock": [
		"..#####..", ".#.....#.", ".#.....#.", "#########", "#+++++++#", "#+++#+++#", "#+++#+++#", "#+++++++#", "#########",
	],
	"glass": [
		"..#####....", ".#ooooo#...", "#oo+oooo#..", "#o+ooooo#..", "#ooooooo#..", "#ooooooo#..", ".#ooooo#...",
		"..######...", ".......##..", "........##.", ".........##",
	],
	"horse": [
		"..............##...", ".............####..", "............######.", "...........###.###.", "#.........####.....",
		"##.##########......", ".#############.....", "..############.....", "..###########......", "..##.##...###......",
		"..#...#...#.#......", ".##...#..##.##.....", ".#....##.#...#.....",
	],
	"shell": ["..###..", ".#+#+#.", "#+#+#+#", "#+#+#+#", ".#+#+#.", "..###.."],
	"cross": ["##...##", "#+#.#+#", ".#+#+#.", "..#+#..", ".#+#+#.", "#+#.#+#", "##...##"],
}

var map: Map3D
var report: Dictionary
var t := 0.0:
	set(value):
		t = floorf(value * STEPS) / STEPS
		queue_redraw()

var _order: Dictionary
var _act: Dictionary
var _refused := false
var _font: Font
var _tick := 0
var _done := {}


func _init(the_map: Map3D, the_report: Dictionary):
	map = the_map
	report = the_report
	_order = report.get("order", {})
	_act = report.get("act", {})
	_refused = report.get("stamp", "") == "Отказано"
	_font = load(UiStyle.FONT_PATH)
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


## The places the camera has to show.
func points() -> Array:
	if report.get("income", false):
		return _region_points(func(region): return region.is_roman() and region.playable)
	if _order.get("glitch", false):
		return [map.ROME_PX, _at("Африка")]
	match _order["action"]:
		"Атаковать", "Отступить":
			return [_home(), _at(_order["place"])]
		"Перераспределить":
			return [_at(_order["place"])] + _receivers()
		"Финансировать":
			return [map.ROME_PX, _at(_order["place"])]
		"Закупить":
			return [map.ROME_PX, map.ROME_PX + Vector2(900, 200)]
		"Реквизировать":
			return [map.ROME_PX, _at(_order["place"])]
		"Инспектировать":
			return _inspected()
		"Засекретить":
			return [map.ROME_PX]
		"Обнародовать":
			return [map.ROME_PX] + _region_points(func(region): return region.is_roman() and region.playable)
		"Изолировать", "Снять изоляцию":
			return [_at(_order["target"]), _at(_order["target"]) + Vector2(0, 160)]
	return [_at(_order.get("place", "Рим"))]


## Runs `what` once, when the scene gets to `part`.
func _once(part: float, what: Callable):
	if t >= part and not _done.has(part):
		_done[part] = true
		what.call()


func _process(_delta):
	_tick = Time.get_ticks_msec() / 80
	queue_redraw()


func _draw():
	if report.get("income", false):
		_income()
		return
	if _order.get("glitch", false):
		_absurd()
		return
	match _order["action"]:
		"Атаковать":
			_attack()
		"Оборонять":
			_defend()
		"Отступить":
			_retreat()
		"Перераспределить":
			_redistribute()
		"Финансировать":
			_finance()
		"Реквизировать":
			_requisition()
		"Закупить":
			_buy()
		"Инспектировать":
			_inspect()
		"Засекретить":
			_classify()
		"Обнародовать":
			_publish()
		"Изолировать":
			_fence(_part(0.1, 0.75))
		"Снять изоляцию":
			_fence(1.0 - _part(0.1, 0.6))
			_leave(_part(0.45, 1.0))
		"Субсидировать":
			_subsidise()


# --- the decrees -----------------------------------------------------------

func _attack():
	var from := map.screen_of(_home())
	var goal := map.screen_of(_at(_order["place"]))
	var lit: bool = _act.get("lit", false)
	var taken: bool = report.get("stamp", "") == "Взято"
	var halt := goal + (from - goal).normalized() * 120.0
	var march := _part(0.0, 0.4)
	_once(0.02, Sfx.play.bind("march"))
	_once(0.2, Sfx.play.bind("march"))
	_trail(from, from.lerp(halt, march), UiStyle.ROSE_DEEP)
	var fight := _part(0.42, 0.78)
	var fallen := int((1.0 if lit else 3.0) * fight)
	var men := _legion(from.lerp(halt, march), 5 - fallen, march < 1.0)
	if fight > 0.0 and fight < 1.0:
		for i in 4:
			_once(0.44 + i * 0.08, Sfx.play.bind("laser" if lit else "boom"))
		if lit:
			for k in men.size():
				if (_tick + k) % 3 != 0:
					var hit := goal + Vector2(_noise(k * 7 + _tick) * 60 - 30, _noise(k * 13 + _tick) * 40 - 30)
					draw_line(men[k], hit, UiStyle.ROSE, 6.0)
					draw_line(men[k], hit, Color.WHITE, 2.0)
					_burst(hit, 14.0, UiStyle.TITLE_ICON)
		else:
			for k in 3:
				var at := goal.lerp(halt, 0.35) + Vector2(_noise(k * 5 + _tick / 2) * 70 - 35, _noise(k * 11 + _tick / 2) * 50 - 25)
				_icon("legions", at, UiStyle.INK, 2.0)
				_burst(at + Vector2(10, 14), 10.0, UiStyle.SHADOW)
	if not taken or t < 0.8:
		_pips(goal - Vector2(0, 96), _act.get("before", 0), _act.get("after", 0), fight)
	if taken:
		_once(0.8, func():
			Sfx.play("boom")
			for region in GameState.regions:
				if region.region_name == _order["place"]:
					map.update_owners([region]))
		var up := _part(0.8, 0.95)
		if up > 0.0:
			_ring(goal, 40.0 + 120.0 * up, UiStyle.ROSE)
			_sprite("flag", goal - Vector2(-6, 20 + 34 * up), UiStyle.ROSE_DEEP, 4.0)


func _defend():
	var goal := map.screen_of(_at(_order["place"]))
	var up := int(_part(0.05, 0.6) * 10)
	for k in up:
		var turn := TAU * k / 10.0 - PI / 2
		_once(0.06 + k * 0.055, Sfx.play.bind("place"))
		_sprite("shield", goal + Vector2(cos(turn) * 88, sin(turn) * 56), UiStyle.AZURE, 3.0)
	# Arrows that never come near.
	var rain := _part(0.55, 1.0)
	if rain > 0.0:
		for k in 5:
			var side := Vector2(cos(k * 1.3), sin(k * 1.3) - 0.4).normalized()
			var way := fposmod(rain * 2.0 + k * 0.23, 1.0)
			var far := goal + side * (210.0 - 100.0 * minf(way * 2.0, 1.0) + 60.0 * maxf(way * 2.0 - 1.0, 0.0))
			draw_line(_snap(far), _snap(far + side * 16), UiStyle.INK, 2.0)


func _retreat():
	var goal := map.screen_of(_at(_order["place"]))
	var from := map.screen_of(_home())
	if from.distance_to(goal) < 60.0:
		from = goal + Vector2(-150, 130)
	var march := _part(0.05, 0.85)
	for i in 4:
		_once(0.05 + i * 0.2, Sfx.play.bind("march"))
	var at := from.lerp(goal, march)
	_trail(from, at, UiStyle.SHADOW)
	_legion(at, 5, march < 1.0)
	_sprite("flag", at - Vector2(-44, 70), Color.WHITE, 4.0)


func _redistribute():
	var id: String = Consequences.RESOURCE_OF[_order["target"]]
	var from := map.screen_of(_at(_order["place"]))
	var goals := _receivers()
	if _refused:
		# As far as the outpost and no further.
		var gate := from.lerp(map.screen_of(goals[0]), 0.4)
		var way := _part(0.05, 0.5)
		_barrier(gate)
		for k in 3:
			_crate(id, from.lerp(gate, maxf(0.0, way - k * 0.14)) - Vector2(TILE * 0.7, 0))
		if t > 0.55:
			_once(0.55, Sfx.play.bind("close"))
			_sprite("cross", gate - Vector2(0, 60), UiStyle.ROSE_DEEP, 5.0)
		return
	var count := maxi(4, goals.size())
	for k in count:
		var goal := map.screen_of(goals[k % goals.size()])
		var way := _part(0.05 + k * 0.1, 0.45 + k * 0.1)
		if way <= 0.0:
			continue
		if way < 1.0:
			_crate(id, _arc(from, goal, way))
		else:
			_once(0.45 + k * 0.1, Sfx.play.bind("place"))
			_burst(goal, 26.0, UiStyle.TITLE_ICON)
	if t > 0.75:
		for goal in goals:
			var at := map.screen_of(goal)
			if _order["place2"] == Consequences.LEGIONS:
				_legion(at + Vector2(0, 10), 3, false)
			_icon(id, at - Vector2(0, 46 + 12 * _part(0.75, 1.0)), UiStyle.GROWTH, 3.0)


func _finance():
	var from := map.screen_of(map.ROME_PX)
	var goal := map.screen_of(_at(_order["place"]))
	_stream("treasury", from, goal, 0.02, 0.62, 5, "coin")
	if _refused:
		_no(from)
	elif t > 0.65:
		var gained := ""
		for id in report.get("change", {}):
			if id != "treasury":
				gained = id
		_ring(goal, 30.0 + 80.0 * _part(0.65, 0.95), UiStyle.TITLE_ICON)
		if gained != "":
			_icon(gained, goal - Vector2(0, 50 + 30 * _part(0.65, 0.95)), UiStyle.GROWTH, 4.0)


func _requisition():
	var id: String = Consequences.RESOURCE_OF[_order["target"]]
	var middle := map.screen_of(_at(_order["place"]))
	var rome := map.screen_of(map.ROME_PX)
	if _refused:
		_barrier(middle.lerp(rome, 0.4))
		_no(middle)
		return
	# Out of every house, into one heap, away to Rome.
	var heap := _part(0.05, 0.4)
	for k in 6:
		var house := middle + Vector2(cos(TAU * k / 6.0) * 120, sin(TAU * k / 6.0) * 70)
		if t < 0.42:
			_crate(id, house.lerp(middle, heap))
		if t > 0.45:
			_icon("support", house, UiStyle.ROSE_DEEP, 2.0)
	_once(0.4, Sfx.play.bind("place"))
	if t >= 0.42:
		_stream(id, middle, rome, 0.42, 0.98, 4, "")


func _buy():
	var rome := map.screen_of(map.ROME_PX)
	var market := Vector2(size.x - 70, rome.y + 60)
	if _refused:
		_no(rome)
		return
	_stream("treasury", rome, market, 0.0, 0.5, 5, "coin")
	_stream(Consequences.RESOURCE_OF[_order["target"]], market, rome, 0.45, 0.98, 4, "place")


func _subsidise():
	var goal := map.screen_of(_at(_order["place"]))
	if _refused:
		_no(goal)
		return
	for k in 14:
		var at := goal + Vector2(_noise(k * 3) * 260 - 130, _noise(k * 5) * 130 - 65)
		var fall := _part(k * 0.035, k * 0.035 + 0.25)
		if fall > 0.0 and fall < 1.0:
			_icon("treasury", at - Vector2(0, 220 * (1.0 - fall)), UiStyle.BLOCK_COLORS["vol"], 2.0)
		elif fall >= 1.0:
			_once(k * 0.035 + 0.25, Sfx.play.bind("coin"))
			_icon("support", at - Vector2(0, 8 * _part(0.6, 1.0)), UiStyle.GROWTH, 2.0)


func _inspect():
	var places := _inspected()
	var part := t * places.size()
	var k := mini(int(part), places.size() - 1)
	var at := map.screen_of(places[k])
	var here := part - k
	_once(0.02, Sfx.play.bind("beep"))
	# A line of light runs over the place, the glass follows it.
	var x := lerpf(-90, 90, pingpong(here * 2.0, 1.0))
	draw_rect(Rect2(_snap(at + Vector2(-96, -70)), Vector2(192, 130)), Color(UiStyle.TITLE_ICON, 0.16))
	draw_rect(Rect2(_snap(at + Vector2(x, -70)), Vector2(4, 130)), UiStyle.ROSE)
	_sprite("glass", at + Vector2(x, -6), UiStyle.TITLE_ICON, 5.0)
	if t > 0.6:
		var id: String = {"Казна": "treasury", "Запасы": "food", "Выпуск": "production", "Армия": "legions"}[_order["target"]]
		_figure(id, str(GameState.resources[id]), at - Vector2(0, 104))


func _classify():
	var at := map.screen_of(map.ROME_PX) + Vector2(0, 20)
	_paper_sheet(at)
	var lines := int(_part(0.15, 0.75) * 7)
	for k in lines:
		_once(0.16 + k * 0.085, Sfx.play.bind("type"))
		draw_rect(Rect2(_snap(at + Vector2(-52, -58 + k * 17)), Vector2(104 - (k * 37) % 40, 12)), UiStyle.INK)
	if t > 0.8:
		_once(0.8, Sfx.play.bind("stamp"))
		_sprite("lock", at + Vector2(0, 6), UiStyle.ROSE_DEEP, 7.0)


func _publish():
	var rome := map.screen_of(map.ROME_PX)
	for k in 3:
		var wave := fposmod(t * 2.0 + k / 3.0, 1.0)
		_ring(rome, 30.0 + 240.0 * wave, Color(UiStyle.ROSE, 1.0 - wave))
	_once(0.02, Sfx.play.bind("printer"))
	var goals := _region_points(func(region): return region.is_roman() and region.playable)
	for k in goals.size():
		var goal := map.screen_of(goals[k])
		var way := _part(0.15 + k * 0.04, 0.6 + k * 0.04)
		if way > 0.0:
			_small_sheet(_arc(rome, goal, way))
	_paper_sheet(rome + Vector2(0, 10), 0.6)


## Fence tape round the province, `part` of the way.
func _fence(part: float):
	var region = _region(_order["target"])
	var line := map.outline_of(region)
	var shown := int(line.size() * part)
	for k in shown:
		var a := _snap(map.screen_of(line[k]))
		var b := _snap(map.screen_of(line[(k + 1) % line.size()]))
		draw_line(a, b, UiStyle.INK, 8.0)
		draw_line(a, b, UiStyle.ROSE if k % 2 else Color.WHITE, 4.0)
	for i in 6:
		_once(0.1 + i * 0.1, Sfx.play.bind("place"))
	var at := map.screen_of(_at(_order["target"])) - Vector2(0, 30)
	var closed: bool = _order["action"] == "Изолировать"
	if closed and part >= 1.0:
		_once(0.78, Sfx.play.bind("stamp"))
		_sprite("lock", at, UiStyle.ROSE_DEEP, 7.0)
	elif not closed and t < 0.35:
		_sprite("lock", at + Vector2(0, 80 * _part(0.1, 0.35)), Color(UiStyle.ROSE_DEEP, 1.0), 7.0)


## The carts that have been waiting set off.
func _leave(way: float):
	if way <= 0.0:
		return
	var at := map.screen_of(_at(_order["target"]))
	for k in 6:
		var side := Vector2(cos(TAU * k / 6.0 + 0.4), sin(TAU * k / 6.0 + 0.4) * 0.6)
		_crate(["food", "production", "power"][k % 3], at + side * (30 + 190 * way))


func _income():
	var k := 0
	for region in GameState.regions:
		if not region.is_roman() or not region.playable:
			continue
		var object := MapObjects.of(region.name)
		var runs: bool = not region.region_name in GameState.isolated
		var way := _part(0.05 + k * 0.05, 0.6 + k * 0.05)
		var at := map.screen_of(object["at"]) - Vector2(0, 40 + 44 * way)
		if way > 0.0:
			_once(0.05 + k * 0.05, Sfx.play.bind("coin"))
			var i := 0
			for id in object["gives"]:
				if runs or region.region_name == Consequences.STATION and GameState.current_turn == Chronicle.FIRST_TURN + 1:
					_figure(id, "+%d" % object["gives"][id], at - Vector2(0, i * 38))
				else:
					_sprite("lock", at, UiStyle.ROSE_DEEP, 3.0)
				i += 1
		k += 1


## The terminal has stopped checking for sense, and it shows.
func _absurd():
	_once(0.02, Sfx.play.bind("glitch"))
	for k in 26:
		if _noise(k + _tick * 31) > 0.45:
			var at := Vector2(_noise(k * 3 + _tick) * size.x, _noise(k * 7 + _tick) * size.y * 0.8)
			var colors := [UiStyle.INK, UiStyle.ROSE, UiStyle.AZURE, Color.WHITE]
			draw_rect(Rect2(_snap(at), Vector2(24 + _noise(k) * 120, 6 + int(_noise(k * 5) * 3) * 6)), Color(colors[k % 4], 0.55))
	var middle := Vector2(size.x / 2, size.y * 0.32)
	var shake := Vector2(_noise(_tick) * 12 - 6, _noise(_tick + 9) * 8 - 4)
	var words := [String(_order["target"]), String(_order["place"])]
	if t > 0.5 and _tick % 6 == 0:
		words.reverse()
	_word(words[0], middle + Vector2(0, -34) + shake, UiStyle.BLOCK_COLORS["target"])
	if t > 0.25:
		_word(words[1], middle + Vector2(0, 26) - shake, UiStyle.BLOCK_COLORS["place"])
	if _order["action"] == "Собрать":
		for k in 18:
			_sprite("shell", Vector2(_noise(k) * size.x, fposmod(_noise(k * 3) + t * 1.4, 1.0) * size.y * 0.8), UiStyle.TITLE_ICON, 4.0)
	# Incitatus attends in person.
	var gallop := Vector2(lerpf(-160, size.x + 160, t), size.y * 0.55 - absf(sin(t * 40)) * 14)
	_sprite("horse", gallop, UiStyle.INK, 6.0)


# --- props -----------------------------------------------------------------

func _part(from: float, to: float) -> float:
	return clampf(inverse_lerp(from, to, t), 0.0, 1.0)


func _snap(at: Vector2) -> Vector2:
	return at.snapped(Vector2(PIXEL, PIXEL))


func _noise(k: int) -> float:
	return fposmod(sin(k * 127.1) * 43758.5453, 1.0)


func _region(region_name: String):
	for region in GameState.regions:
		if region.region_name == region_name:
			return region
	return null


## A place on the map by its name in the decree.
func _at(place: String) -> Vector2:
	var region = _region(WORKS if place == Consequences.INDUSTRY else place)
	if region == null:
		return map.ROME_PX
	return MapObjects.of(region.name).get("at", region.global_position)


func _region_points(which: Callable) -> Array:
	return GameState.regions.filter(which).map(func(region): return _at(region.region_name))


func _legions() -> Array:
	return _region_points(func(region): return region.garrison != "" and region.playable)


func _home() -> Vector2:
	var home: String = _act.get("home", "")
	# A legion without a province comes from Rome.
	return _at(home) if home != "" else map.ROME_PX


func _receivers() -> Array:
	if _order["place2"] == Consequences.LEGIONS:
		var camps := _legions()
		return camps if not camps.is_empty() else [map.ROME_PX]
	return [_at(_order["place2"])]


func _inspected() -> Array:
	match _order["target"]:
		"Казна":
			return [map.ROME_PX]
		"Запасы":
			return [_at("Египет")]
		"Выпуск":
			return [_at(WORKS)]
	return _legions()


func _sprite(id: String, at: Vector2, color: Color, scale: float):
	var rows: Array = SPRITES[id]
	var origin := _snap(at - Vector2(String(rows[0]).length(), rows.size()) * scale / 2.0)
	for y in rows.size():
		var row := String(rows[y])
		var x := 0
		while x < row.length():
			var run := x
			while run < row.length() and row[run] == row[x]:
				run += 1
			if row[x] != ".":
				var paint := UiStyle.INK if row[x] == "#" else (color if row[x] == "+" else UiStyle.PAPER)
				draw_rect(Rect2(origin + Vector2(x, y) * scale, Vector2(run - x, 1) * scale), paint)
			x = run


## An icon on a pale plate with an edge of its color.
func _icon(id: String, at: Vector2, color: Color, scale: float):
	var texture := _texture(id, color)
	var box := Rect2(_snap(at - texture.get_size() * scale / 2), texture.get_size() * scale)
	draw_rect(box.grow(6), color)
	draw_rect(box.grow(4), UiStyle.PAPER)
	draw_texture_rect(texture, box, false)


static var _textures := {}


func _texture(id: String, color: Color) -> Texture2D:
	var key := id + color.to_html()
	if not _textures.has(key):
		_textures[key] = PixelIcons.texture(id, color)
	return _textures[key]


## Goods on their way: the icon on a card.
func _crate(id: String, at: Vector2):
	var box := Rect2(_snap(at - Vector2(TILE, TILE) / 2), Vector2(TILE, TILE))
	draw_rect(Rect2(box.position + Vector2(4, 4), box.size), UiStyle.WINDOW_SHADOW_COLOR)
	draw_rect(box, UiStyle.INK)
	draw_rect(box.grow(-2), UiStyle.PAPER)
	draw_texture_rect(_texture(id, UiStyle.INK), Rect2(box.position + Vector2(5, 5), Vector2(24, 24)), false)


## An icon with a figure, as in the reports.
func _figure(id: String, text: String, at: Vector2):
	var width := 44.0 + text.length() * 8
	var box := Rect2(_snap(at - Vector2(width / 2, 15)), Vector2(width, 30))
	draw_rect(box, UiStyle.GROWTH)
	draw_rect(box.grow(-2), UiStyle.PAPER)
	draw_texture_rect(_texture(id, UiStyle.INK), Rect2(box.position + Vector2(6, 3), Vector2(24, 24)), false)
	draw_string(_font, box.position + Vector2(36, 7 + _font.get_ascent(UiStyle.TEXT)), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.TEXT, UiStyle.GROWTH)


## Crates one after another; `sound` for each that arrives.
func _stream(id: String, from: Vector2, goal: Vector2, start: float, end: float, count: int, sound: String):
	var gap := (end - start) * 0.55 / count
	for k in count:
		var arrives := end - (count - 1 - k) * gap
		var way := _part(start + k * gap, arrives)
		if way > 0.0 and way < 1.0:
			_crate(id, _arc(from, goal, way))
		elif way >= 1.0 and sound != "":
			_once(arrives, Sfx.play.bind(sound))


func _arc(from: Vector2, goal: Vector2, way: float) -> Vector2:
	return from.lerp(goal, way) - Vector2(0, sin(way * PI) * minf(90.0, from.distance_to(goal) * 0.3))


## A dashed line behind something that moves.
func _trail(from: Vector2, to: Vector2, color: Color):
	var length := from.distance_to(to)
	var way := 0.0
	while way < length - 6.0:
		var a := from.lerp(to, way / length)
		var b := from.lerp(to, minf(1.0, (way + 8.0) / length))
		draw_line(_snap(a), _snap(b), color, 4.0)
		way += 16.0


## A legion: the eagle and its men with their shields. Returns where they stand.
func _legion(at: Vector2, men: int, marching: bool) -> Array:
	var places := []
	for k in men:
		var step := Vector2((k % 3) * 34 - 34 + (k / 3) * 17, (k / 3) * 26 - 4)
		if marching and (_tick + k) % 2 == 0:
			step.y -= 4
		places.append(at + step)
	_sprite("eagle", at - Vector2(0, 52 + (2 if marching and _tick % 2 == 0 else 0)), UiStyle.TITLE_ICON, 4.0)
	for place in places:
		_sprite("shield", place, UiStyle.ROSE_DEEP, 3.0)
	return places


## The defence of a province: full squares fall one after another.
func _pips(at: Vector2, before: int, after: int, part: float):
	if before <= 0:
		return
	var left := before - int(ceilf((before - after) * part))
	var origin := at - Vector2(before * 9, 0)
	draw_rect(Rect2(_snap(origin - Vector2(6, 6)), Vector2(before * 18 + 10, 28)), UiStyle.INK)
	for k in before:
		var box := Rect2(_snap(origin + Vector2(k * 18, 0)), Vector2(14, 16))
		draw_rect(box, UiStyle.ROSE if k < left else UiStyle.INK_HOVER)


func _ring(at: Vector2, radius: float, color: Color):
	for k in 28:
		var turn := TAU * k / 28.0
		draw_rect(Rect2(_snap(at + Vector2(cos(turn), sin(turn) * 0.62) * radius), Vector2(6, 6)), color)


func _burst(at: Vector2, radius: float, color: Color):
	for k in 7:
		var turn := _noise(k + _tick) * TAU
		draw_rect(Rect2(_snap(at + Vector2(cos(turn), sin(turn)) * radius * _noise(k * 3 + _tick)), Vector2(6, 6)), color)


## A gate across the road.
func _barrier(at: Vector2):
	for k in 6:
		draw_rect(Rect2(_snap(at + Vector2(-6, -48 + k * 16)), Vector2(12, 16)), UiStyle.ROSE if k % 2 else Color.WHITE)
	draw_rect(Rect2(_snap(at + Vector2(-6, -48)), Vector2(12, 96)), UiStyle.INK, false, 2.0)


func _no(at: Vector2):
	if t > 0.3:
		_once(0.3, Sfx.play.bind("close"))
		if _part(0.3, 0.6) >= 1.0 or _tick % 4 < 2:
			_sprite("cross", at - Vector2(0, 30), UiStyle.ROSE_DEEP, 7.0)


func _paper_sheet(at: Vector2, scale := 1.0):
	var box := Rect2(_snap(at - Vector2(66, 76) * scale), _snap(Vector2(132, 152) * scale))
	draw_rect(Rect2(box.position + Vector2(6, 6), box.size), UiStyle.WINDOW_SHADOW_COLOR)
	draw_rect(box, UiStyle.INK)
	draw_rect(box.grow(-2), UiStyle.PAPER)
	for k in 7:
		draw_rect(Rect2(_snap(at + Vector2(-52, -55 + k * 17) * scale), Vector2((104 - (k * 37) % 40) * scale, 4)), UiStyle.SHADOW)


func _small_sheet(at: Vector2):
	var box := Rect2(_snap(at - Vector2(11, 14)), Vector2(22, 28))
	draw_rect(box, UiStyle.INK)
	draw_rect(box.grow(-2), UiStyle.PAPER)
	for k in 4:
		draw_rect(Rect2(box.position + Vector2(5, 6 + k * 5), Vector2(12, 2)), UiStyle.SHADOW)


## A word in big letters on a plate.
func _word(text: String, at: Vector2, color: Color):
	var width := text.length() * 16.0 + 24
	var box := Rect2(_snap(at - Vector2(width / 2, 22)), Vector2(width, 44))
	draw_rect(Rect2(box.position + Vector2(6, 6), box.size), UiStyle.WINDOW_SHADOW_COLOR)
	draw_rect(box, color)
	draw_string(_font, box.position + Vector2(12, 6 + _font.get_ascent(UiStyle.TEXT_BIG)), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.TEXT_BIG, Color.WHITE)
