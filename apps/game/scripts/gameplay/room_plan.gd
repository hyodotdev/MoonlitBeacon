class_name RoomPlan
extends RefCounted

## The drawing of one place before anything is built: roads, water and clearings.
##
## The map used to be one floor tile with props scattered evenly over it, so nowhere was
## anywhere. A plan gives a place the things people steer by: a road that joins the
## middle, the four gates and four clearings; water that divides the map; and open ground
## where the fighting happens. It holds only points, so it can be tested without a screen.
##
## The same seed and terrain always give the same plan.

## Radius kept open round a clearing. A beacon stands in the middle of one.
const CLEARING_RADIUS: float = 98.0
const CENTER_RADIUS: float = 118.0
const ROAD_WIDTH: float = 27.0
## Water stays this far from the middle, where every run begins.
const WATER_FROM_CENTER: float = 215.0
const WATER_FROM_CLEARING: float = 112.0
const STEP: float = 9.0
## Distances are read from a grid of this many world pixels, filled once.
const CELL: float = 10.0
## Beyond this a road or a shore is simply far away. More than the widest house needs round it.
const REACH: float = 90.0

## Where the four clearings are looked for, as a share of the playable area.
const CLEARING_SPOTS: Array[Vector2] = [
	Vector2(0.21, 0.25), Vector2(0.79, 0.25),
	Vector2(0.21, 0.75), Vector2(0.79, 0.75),
]

var area: Rect2 = Rect2()
var clearings: Array[Vector2] = []
## Points every `STEP` along each road, with the road's half width.
var roads: Array[PackedVector2Array] = []
## `{at: Vector2, radius: float}` discs that together make the water.
var water: Array[Vector3] = []
## Points where a road runs over water, with the road's direction in `z`.
var crossings: Array[Vector3] = []

var _columns: int = 0
var _rows: int = 0
var _origin: Vector2 = Vector2.ZERO
var _to_road: PackedFloat32Array = PackedFloat32Array()
var _to_water: PackedFloat32Array = PackedFloat32Array()


static func draw(encounter: int, seed_value: int, play: Rect2, gates: Array[Vector2]) -> RoomPlan:
	var plan := RoomPlan.new()
	plan.area = play
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "room-plan", encounter])
	plan._lay_clearings(rng)
	plan._lay_roads(rng, encounter, gates)
	plan._lay_water(rng, encounter)
	plan._measure()
	plan._find_crossings()
	return plan


func center() -> Vector2:
	return area.get_center()


## Distance from `at` to the nearest road point, minus the road's half width.
## Clearings and the middle count as road: they are kept open the same way.
func open_distance(at: Vector2) -> float:
	var best: float = at.distance_to(center()) - CENTER_RADIUS
	for clearing in clearings:
		best = minf(best, at.distance_to(clearing) - CLEARING_RADIUS)
	return minf(best, road_distance(at))


func road_distance(at: Vector2) -> float:
	return _to_road[_cell(at)]


## Distance to the nearest shore: negative inside the water.
func water_distance(at: Vector2) -> float:
	return _to_water[_cell(at)]


func in_water(at: Vector2) -> bool:
	return water_distance(at) < -3.0 and road_distance(at) > 2.0


func _cell(at: Vector2) -> int:
	var cell: Vector2 = (at - _origin) / CELL
	return clampi(int(cell.y), 0, _rows - 1) * _columns + clampi(int(cell.x), 0, _columns - 1)


func _measure() -> void:
	var covered: Rect2 = area.grow(120.0)
	_origin = covered.position
	_columns = ceili(covered.size.x / CELL)
	_rows = ceili(covered.size.y / CELL)
	_to_road.resize(_columns * _rows)
	_to_road.fill(REACH)
	_to_water.resize(_columns * _rows)
	_to_water.fill(REACH)
	for road in roads:
		for index in range(0, road.size(), 2):
			_stamp(_to_road, road[index], ROAD_WIDTH)
		_stamp(_to_road, road[road.size() - 1], ROAD_WIDTH)
	for disc in water:
		_stamp(_to_water, Vector2(disc.x, disc.y), disc.z)


func _stamp(field: PackedFloat32Array, at: Vector2, radius: float) -> void:
	var local: Vector2 = (at - _origin) / CELL - Vector2(0.5, 0.5)
	var span: float = (radius + REACH) / CELL
	for y in range(maxi(ceili(local.y - span), 0), mini(floori(local.y + span) + 1, _rows)):
		var down: float = (float(y) - local.y) * CELL
		for x in range(maxi(ceili(local.x - span), 0), mini(floori(local.x + span) + 1, _columns)):
			var across: float = (float(x) - local.x) * CELL
			var index: int = y * _columns + x
			var distance: float = sqrt(across * across + down * down) - radius
			if distance < field[index]:
				field[index] = distance


func _lay_clearings(rng: RandomNumberGenerator) -> void:
	for spot in CLEARING_SPOTS:
		clearings.append(area.position + spot * area.size + Vector2(
			rng.randf_range(-58.0, 58.0), rng.randf_range(-34.0, 34.0)))


func _lay_roads(rng: RandomNumberGenerator, encounter: int, gates: Array[Vector2]) -> void:
	# How much a road wanders: temple streets run straight, woodland paths do not.
	var wander: float = [64.0, 30.0, 52.0, 58.0, 70.0, 10.0][clampi(encounter, 0, 5)]
	var middle: Vector2 = center()
	var trunk: Array[PackedVector2Array] = []
	for gate in gates:
		var road: PackedVector2Array = _wander(rng, middle, gate, wander)
		trunk.append(road)
		roads.append(road)
	for index in clearings.size():
		var clearing: Vector2 = clearings[index]
		var from: Vector2 = middle
		var best: float = INF
		# Join the road that passes closest, so the network reads as branches.
		for road in trunk:
			for step in range(road.size() / 4, road.size() * 4 / 5):
				var distance: float = road[step].distance_squared_to(clearing)
				if distance < best:
					best = distance
					from = road[step]
		roads.append(_wander(rng, from, clearing, wander * 0.6))
	if encounter == RoomKind.Encounter.CARAVAN or encounter == RoomKind.Encounter.VIGIL:
		# A market street and a temple walk: the clearings are joined into a ring.
		for pair: Array in [[0, 1], [1, 3], [3, 2], [2, 0]]:
			roads.append(_wander(rng, clearings[pair[0]], clearings[pair[1]], wander * 0.7))


## A road from `from` to `to` that sways to both sides of the straight line.
func _wander(
		rng: RandomNumberGenerator, from: Vector2, to: Vector2, sway: float) -> PackedVector2Array:
	var along: Vector2 = to - from
	var side: Vector2 = along.orthogonal().normalized()
	var length: float = along.length()
	var first: float = rng.randf_range(0.45, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	var second: float = -first * rng.randf_range(0.3, 0.9)
	var reach: float = sway * clampf(length / 420.0, 0.25, 1.2)
	var points: PackedVector2Array = PackedVector2Array()
	var count: int = maxi(ceili(length / STEP), 2)
	for index in count + 1:
		var t: float = float(index) / float(count)
		var bend: float = sin(t * PI) * first + sin(t * TAU) * second * 0.6
		points.append(from + along * t + side * bend * reach)
	return points


func _lay_water(rng: RandomNumberGenerator, encounter: int) -> void:
	match encounter:
		RoomKind.Encounter.CROSSFIRE:
			_pond(rng, Vector2(rng.randf_range(0.36, 0.64), 0.13), 84.0)
			_stream(rng, Vector2(-0.06, 0.93), Vector2(1.06, 0.6), 20.0, 40.0)
		RoomKind.Encounter.CARAVAN:
			_pond(rng, Vector2(rng.randf_range(0.3, 0.38), 0.86), 104.0)
			_pond(rng, Vector2(rng.randf_range(0.62, 0.72), 0.12), 62.0)
		RoomKind.Encounter.SQUALL:
			_stream(rng, Vector2(-0.06, 0.3), Vector2(1.06, 0.1), 40.0, 46.0)
			_pond(rng, Vector2(rng.randf_range(0.55, 0.68), 0.9), 90.0)
		RoomKind.Encounter.TIDE:
			_stream(rng, Vector2(0.3, -0.08), Vector2(0.02, 1.08), 40.0, 60.0)
			_stream(rng, Vector2(0.98, -0.08), Vector2(0.7, 1.08), 40.0, 60.0)
			_pond(rng, Vector2(rng.randf_range(0.42, 0.58), 0.9), 92.0)
			_pond(rng, Vector2(rng.randf_range(0.42, 0.58), 0.1), 80.0)
		RoomKind.Encounter.VIGIL:
			_basin(Vector2(0.5, 0.19), Vector2(170.0, 34.0))
			_basin(Vector2(0.5, 0.81), Vector2(170.0, 34.0))
		_:
			_stream(rng, Vector2(0.2, -0.08), Vector2(1.06, 0.92), 27.0, 58.0)


## A stream between two points given as shares of the area. It bends round the middle and
## round each clearing in one smooth arc, always on the side it was already passing.
func _stream(
		rng: RandomNumberGenerator, from: Vector2, to: Vector2, width: float, sway: float) -> void:
	var start: Vector2 = area.position + from * area.size
	var finish: Vector2 = area.position + to * area.size
	var bend: float = rng.randf_range(0.0, TAU)
	var side: Vector2 = (finish - start).orthogonal().normalized()
	var count: int = ceili(start.distance_to(finish) / 14.0)
	var line: PackedVector2Array = PackedVector2Array()
	for index in count + 1:
		var t: float = float(index) / float(count)
		line.append(start.lerp(finish, t)
			+ side * (sin(t * 9.0 + bend) * sway + sin(t * 21.0 + bend * 1.7) * sway * 0.22))
	for clearing in clearings:
		_bend_round(line, clearing, WATER_FROM_CLEARING + width)
	_bend_round(line, center(), WATER_FROM_CENTER + width)
	for index in line.size():
		var broad: float = width * (0.88 + 0.18 * sin(
			float(index) / float(count) * 31.0 + bend))
		water.append(Vector3(line[index].x, line[index].y, broad))
		if index + 1 == line.size():
			break
		# A tight bend spreads the points; fill in so the water never breaks up.
		var gap: float = line[index].distance_to(line[index + 1])
		for extra in range(1, ceili(gap / 14.0)):
			var between: Vector2 = line[index].lerp(line[index + 1], float(extra) * 14.0 / gap)
			water.append(Vector3(between.x, between.y, broad))


func _bend_round(line: PackedVector2Array, spot: Vector2, keep: float) -> void:
	var nearest: Vector2 = line[0]
	for at in line:
		if at.distance_squared_to(spot) < nearest.distance_squared_to(spot):
			nearest = at
	if nearest.distance_to(spot) >= keep:
		return
	var out: Vector2 = nearest - spot
	out = out.normalized() if out.length() > 1.0 else (spot - center()).normalized()
	var along: Vector2 = out.orthogonal()
	# The arc starts a little before the circle and eases in, so there is no corner.
	var reach: float = keep * 1.35
	for index in line.size():
		var from_spot: Vector2 = line[index] - spot
		var across: float = from_spot.dot(along)
		if absf(across) >= reach or from_spot.length() >= reach * 1.3:
			continue
		var share: float = cos(across / reach * PI * 0.5)
		var want: float = keep * pow(share, 0.8)
		line[index] = spot + along * across + out * maxf(from_spot.dot(out), want)


func _pond(rng: RandomNumberGenerator, spot: Vector2, size: float) -> void:
	var at: Vector2 = area.position + spot * area.size
	water.append(Vector3(at.x, at.y, size * 0.72))
	for index in 7:
		var angle: float = TAU * float(index) / 7.0 + rng.randf_range(-0.3, 0.3)
		var out: Vector2 = Vector2(cos(angle) * 1.25, sin(angle) * 0.62) * size * 0.62
		water.append(Vector3(at.x + out.x, at.y + out.y, size * rng.randf_range(0.34, 0.5)))


## A straight-sided pool, for a place people built.
func _basin(spot: Vector2, half: Vector2) -> void:
	var at: Vector2 = area.position + spot * area.size
	var x: float = -half.x
	while x <= half.x:
		water.append(Vector3(at.x + x, at.y, half.y))
		x += 12.0


func _find_crossings() -> void:
	for road in roads:
		var since: float = INF
		for index in range(1, road.size() - 1):
			since += STEP
			var at: Vector2 = road[index]
			if since < 150.0 or water_distance(at) > -12.0:
				continue
			var near: bool = false
			for crossing in crossings:
				near = near or at.distance_to(Vector2(crossing.x, crossing.y)) < 150.0
			if near:
				continue
			crossings.append(Vector3(at.x, at.y, (road[index + 1] - road[index - 1]).angle()))
			since = 0.0
