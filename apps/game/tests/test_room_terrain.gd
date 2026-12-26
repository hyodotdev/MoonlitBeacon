extends SceneTree

## Confirm terrain-structure determinism, safe zones, and real movement blocking.

const ACTOR_RADIUS: float = 4.0
const ROOM_SCENE: PackedScene = preload("res://scenes/gameplay/room.tscn")
const KINDS: Array[String] = ["forest", "field", "camp", "frost", "marsh", "ruins"]
## More seeds than one, for the rules a single lucky map could keep by chance.
const PLAN_SEEDS: Array[int] = [70, 4_011, 90_210]
const SAFE_POINTS: Array[Vector2] = [
	Vector2(950, 590),
	Vector2(124, 590), Vector2(1776, 590),
	Vector2(950, 124), Vector2(950, 1056),
	Vector2(160, 160), Vector2(950, 130), Vector2(1740, 160),
	Vector2(130, 590), Vector2(1770, 590),
	Vector2(160, 1020), Vector2(950, 1050), Vector2(1740, 1020),
]
const CHASE_STEP: float = 2.0
const ROUTE_STEP: float = 40.0
const ROUTE_RADIUS: float = 8.0
const ROUTE_TARGETS: Array[Vector2] = [
	Vector2(124, 590), Vector2(1776, 590),
	Vector2(950, 124), Vector2(950, 1056),
]

var _failed: int = 0
var _checked: int = 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var signatures: PackedStringArray = PackedStringArray()
	for id in KINDS:
		var room: Room = ROOM_SCENE.instantiate() as Room
		root.add_child(room)
		var room_kind: RoomKind = load("res://resources/rooms/%s.tres" % id) as RoomKind

		room.build(room_kind, 730_421)
		var first_count: int = room.terrain_obstacle_count()
		var first_signature: String = room.terrain_obstacle_signature()
		signatures.append(first_signature)
		_expect_false(first_signature.is_empty(), "%s structure signature" % id)

		# Rebaking the same node leaves no old structures and coordinates match exactly.
		room.build(room_kind, 730_421)
		_expect_equal(room.terrain_obstacle_count(), first_count,
			"%s rebuild has no duplicate structures" % id)
		_expect_equal(room.terrain_obstacle_signature(), first_signature,
			"%s same-seed determinism" % id)
		room.build(room_kind, 730_422)
		_expect_not_equal(room.terrain_obstacle_signature(), first_signature,
			"%s different seed changes placement" % id)

		for plan_seed in PLAN_SEEDS:
			room.build(room_kind, plan_seed)
			_test_place(room, "%s seed %d" % [id, plan_seed])
		# One map in ten used to hide its beacon or its detour, so this looks at more maps.
		for index in 12:
			room.build(room_kind, 1_000 + index * 37)
			for site in room.beacon_sites():
				_expect_true(room.is_clear(site, 42.0, 10.0) and not room.is_behind(site),
					"%s map %d keeps a beacon site %s open and in sight" % [id, index, site])
		room.build(room_kind, 730_421)
		_test_place(room, id)

		var snapshot: Array[Dictionary] = room.terrain_obstacle_snapshot()
		if not snapshot.is_empty():
			_test_swept_collision(room, snapshot[0], id)
			# The walk needs room to start from: a neighbour there would push it off its line first.
			var walked: bool = false
			for obstacle in snapshot:
				if room.is_clear(_run_up(obstacle), ACTOR_RADIUS):
					_test_collision(room, obstacle, id)
					walked = true
					break
			_expect_true(walked, "%s has a structure to walk at" % id)
			var chase_obstacle: Dictionary = _find_chase_obstacle(room, snapshot)
			_expect_false(chase_obstacle.is_empty(), "%s repeated-chase test structure" % id)
			if not chase_obstacle.is_empty():
				_test_repeated_chase(room, chase_obstacle, id)

		room.queue_free()
		await process_frame

	for index in range(1, signatures.size()):
		_expect_not_equal(signatures[index - 1], signatures[index],
			"%s and %s are laid out differently" % [KINDS[index - 1], KINDS[index]])

	if _failed > 0:
		printerr("terrain-structure test failed — ", _failed, "/", _checked, " case(s)")
		quit(1)
		return
	print("terrain-structure test passed — ", _checked, " case(s)")
	quit(0)


## Everything one built place must keep, whatever its seed.
func _test_place(room: Room, label: String) -> void:
	var snapshot: Array[Dictionary] = room.terrain_obstacle_snapshot()
	_expect_true(snapshot.size() >= room.kind.obstacle_count - 4
			and snapshot.size() <= room.kind.obstacle_count + 18,
		"%s solid piece count (%d)" % [label, snapshot.size()])
	for point in SAFE_POINTS:
		_expect_true(room.is_clear(point, 10.0), "%s start/gate/spawn safety %s" % [label, point])
	_test_pictures_match_collision(room, snapshot, label)
	_test_plan(room, snapshot, label)
	var emptiest: int = 99
	for view in Room.view_samples():
		var inside: int = 0
		for obstacle in snapshot:
			inside += int(view.has_point(obstacle["at"]))
		emptiest = mini(emptiest, inside)
	_expect_true(emptiest >= Room.SOLIDS_PER_VIEW,
		"%s every part of the map has cover (%d)" % [label, emptiest])
	for target in ROUTE_TARGETS:
		_expect_true(_has_safe_route(room, Room.MAP * 0.5, target),
			"%s safe reach from center to gate %s" % [label, target])


## Each collision circle has one picture whose foot stands on it, so invisible walls and
## big things you can walk through do not come back.
func _test_pictures_match_collision(
		room: Room, obstacles: Array[Dictionary], label: String) -> void:
	var structures: Node2D = room.get_node("Structures") as Node2D
	_expect_equal(structures.get_child_count(), obstacles.size(),
		"%s art and collision count 1:1" % label)
	var kit: RoomKit = room.kind.kit
	var aligned: bool = structures.get_child_count() == obstacles.size()
	for index in mini(obstacles.size(), structures.get_child_count()):
		var sprite: Sprite2D = structures.get_child(index) as Sprite2D
		var piece: String = str(obstacles[index]["piece"])
		var foot: Vector2 = kit.foot(piece)
		if sprite.flip_h:
			foot.x = kit.size(piece).x - foot.x
		aligned = aligned \
			and kit.role(piece) in RoomKit.SOLID \
			and kit.radius(piece) > 0.0 \
			and is_equal_approx(float(obstacles[index]["radius"]), kit.radius(piece)) \
			and sprite.position.is_equal_approx(obstacles[index]["at"]) \
			and sprite.texture == kit.atlas \
			and sprite.region_rect == kit.pieces[piece]["region"] \
			and sprite.scale.is_equal_approx(Vector2.ONE * kit.grow(piece) / RoomKit.TEXELS) \
			and (sprite.offset * sprite.scale).is_equal_approx(-foot)
	_expect_true(aligned, "%s art foot matches collision circle" % label)


## The plan keeps its promises: roads reach the gates and the clearings, nothing solid stands
## on a road, in the water or in a clearing, and a beacon has dry open ground to stand on.
func _test_plan(room: Room, obstacles: Array[Dictionary], label: String) -> void:
	var plan: RoomPlan = room.plan
	for gate in ROUTE_TARGETS:
		_expect_true(plan.road_distance(gate) < 20.0, "%s a road leads to gate %s" % [label, gate])
	_expect_equal(plan.clearings.size(), 4, "%s four clearings" % label)
	for clearing in plan.clearings:
		_expect_true(plan.road_distance(clearing) <= 0.0, "%s a road leads to a clearing" % label)
		_expect_true(plan.water_distance(clearing) > 60.0, "%s a clearing is dry" % label)
		_expect_true(room.is_clear(clearing, 60.0), "%s a clearing is open" % label)
	for site in room.beacon_sites():
		_expect_true(room.is_clear(site, 42.0, 10.0), "%s a beacon has room" % label)
		_expect_false(room.is_behind(site), "%s nothing tall hides a beacon %s" % [label, site])
	var landmarks: int = 0
	var in_the_way: int = 0
	for obstacle in obstacles:
		var at: Vector2 = obstacle["at"]
		landmarks += int(room.kind.kit.role(str(obstacle["piece"])) == "landmark")
		in_the_way += int(plan.road_distance(at) < 0.0 or plan.in_water(at))
	_expect_equal(in_the_way, 0, "%s nothing solid on a road or in the water" % label)
	_expect_equal(landmarks, room.kind.landmark_count, "%s landmarks" % label)


## Circle-segment sweep must block long low-FPS moves and must not block segments outside the tangent.
func _test_swept_collision(
		room: Room,
		obstacle: Dictionary,
		display_name: String,
	) -> void:
	var center: Vector2 = obstacle["at"]
	var projectile_radius: float = 8.0
	var expanded: float = float(obstacle["radius"]) + projectile_radius
	var from: Vector2 = center - Vector2(expanded + 10.0, 0.0)
	var to: Vector2 = center + Vector2(expanded + 10.0, 0.0)
	var hit: Dictionary = room.first_terrain_intersection(
		from, to, projectile_radius)
	var repeat: Dictionary = room.first_terrain_intersection(
		from, to, projectile_radius)
	_expect_false(hit.is_empty(), "%s projectile sweep detects structure" % display_name)
	if not hit.is_empty():
		_expect_true(
			is_equal_approx(
				(hit["at"] as Vector2).distance_to(center), expanded),
			"%s projectile sweep hit point" % display_name)
		_expect_true(
			float(hit["fraction"]) > 0.0 and float(hit["fraction"]) < 1.0,
			"%s projectile sweep segment ratio" % display_name)
		_expect_equal(hit, repeat, "%s projectile sweep determinism" % display_name)
	_expect_true(
		room.segment_hits_terrain(from, to, projectile_radius),
		"%s long-segment cover" % display_name)
	var miss_y: float = center.y + expanded + 1.0
	_expect_false(
		room.segment_hits_terrain(
			Vector2(from.x, miss_y), Vector2(to.x, miss_y), projectile_radius),
		"%s segment outside structure passes" % display_name)
	var inside: Dictionary = room.first_terrain_intersection(
		center, center, projectile_radius)
	_expect_equal(
		float(inside.get("fraction", -1.0)),
		0.0,
		"%s resting circle inside structure detected immediately" % display_name)


func _run_up(obstacle: Dictionary) -> Vector2:
	return (obstacle["at"] as Vector2) - Vector2(float(obstacle["radius"]) + ACTOR_RADIUS + 42.0, 0.0)


func _test_collision(room: Room, obstacle: Dictionary, display_name: String) -> void:
	var center: Vector2 = obstacle["at"]
	var obstacle_radius: float = float(obstacle["radius"])
	var actor_radius: float = ACTOR_RADIUS
	var start: Vector2 = _run_up(obstacle)
	var approach: float = center.x - start.x
	var motion: Vector2 = Vector2(approach * 2.0, 0.0)
	var resolved: Vector2 = room.resolve_terrain_motion(start, motion, actor_radius)

	_expect_true(room.is_clear(resolved, actor_radius), "%s no intrusion after move" % display_name)
	_expect_true(
		resolved.x <= center.x - obstacle_radius - actor_radius + 0.5,
		"%s straight move does not tunnel through structures" % display_name)

	var recovered: Vector2 = room.nearest_clear(center, actor_radius)
	_expect_true(room.is_clear(recovered, actor_radius), "%s blocked spawn push-out" % display_name)
	_expect_true(
		recovered.distance_to(center) >= obstacle_radius + actor_radius - 0.1,
		"%s push-out distance" % display_name)


func _find_chase_obstacle(room: Room, obstacles: Array[Dictionary]) -> Dictionary:
	var actor_radius: float = 7.0
	for obstacle in obstacles:
		var center: Vector2 = obstacle["at"]
		var reach: float = float(obstacle["radius"]) + actor_radius + 42.0
		if room.is_clear(center - Vector2(reach, 0.0), actor_radius) \
				and room.is_clear(center + Vector2(reach, 0.0), actor_radius):
			return obstacle
	return {}


## Circle a front-facing collider, for as long as walking round it takes, under live chase that re-aims at the player every tick.
## Do not only look at endpoints; check each move's distance, non-intrusion, and side detour to block teleport-through.
func _test_repeated_chase(
		room: Room,
		obstacle: Dictionary,
		display_name: String,
	) -> void:
	var center: Vector2 = obstacle["at"]
	var actor_radius: float = 7.0
	var clearance: float = float(obstacle["radius"]) + actor_radius
	var reach: float = clearance + 42.0
	var start: Vector2 = center - Vector2(reach, 0.0)
	var target: Vector2 = center + Vector2(reach, 0.0)
	# Half way round, there and off again, and a tenth to spare.
	var ticks: int = ceili((PI * clearance + 84.0) * 1.1 / CHASE_STEP)
	var first_path: PackedVector2Array = _trace_chase(
		room, start, target, actor_radius, ticks)
	var second_path: PackedVector2Array = _trace_chase(
		room, start, target, actor_radius, ticks)

	var all_clear: bool = true
	var bounded_steps: bool = true
	var max_lateral: float = 0.0
	for index in first_path.size():
		var point: Vector2 = first_path[index]
		all_clear = all_clear and room.is_clear(point, actor_radius)
		max_lateral = maxf(max_lateral, absf(point.y - center.y))
		if index > 0:
			bounded_steps = bounded_steps \
				and point.distance_to(first_path[index - 1]) <= CHASE_STEP + 0.01

	var finish: Vector2 = first_path[first_path.size() - 1]
	_expect_true(all_clear, "%s no structure intrusion during repeated chase" % display_name)
	_expect_true(bounded_steps, "%s no teleport during repeated chase" % display_name)
	_expect_true(
		max_lateral >= clearance - 0.5,
		"%s repeated chase detours around structure" % display_name)
	_expect_true(
		finish.x > center.x + clearance,
		"%s repeated chase reaches far side of structure" % display_name)
	_expect_true(
		finish.distance_to(target) <= CHASE_STEP + 0.01,
		"%s repeated chase approaches the target" % display_name)
	_expect_equal(first_path, second_path, "%s repeated chase determinism" % display_name)


## Pathfind from center to the four gates on a 40px grid. Diagonal moves also go through segment sweep so they
## cannot tunnel a corner. Directly confirm an exit remains even if structure density is raised.
func _has_safe_route(room: Room, start: Vector2, target: Vector2) -> bool:
	if not room.is_clear(start, ROUTE_RADIUS) \
			or not room.is_clear(target, ROUTE_RADIUS):
		return false
	var frontier: Array[Vector2i] = [Vector2i.ZERO]
	var visited: Dictionary = {Vector2i.ZERO: true}
	var cursor: int = 0
	var directions: Array[Vector2i] = [
		Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP,
		Vector2i(1, 1), Vector2i(1, -1),
		Vector2i(-1, 1), Vector2i(-1, -1),
	]
	while cursor < frontier.size():
		var cell: Vector2i = frontier[cursor]
		cursor += 1
		var point: Vector2 = start + Vector2(cell) * ROUTE_STEP
		if point.distance_to(target) <= ROUTE_STEP * 1.5 \
				and not room.segment_hits_terrain(
					point, target, ROUTE_RADIUS):
			return true
		for direction in directions:
			var next_cell: Vector2i = cell + direction
			if visited.has(next_cell):
				continue
			var next_point: Vector2 = start + Vector2(next_cell) * ROUTE_STEP
			if not room.is_clear(next_point, ROUTE_RADIUS):
				continue
			if room.segment_hits_terrain(point, next_point, ROUTE_RADIUS):
				continue
			visited[next_cell] = true
			frontier.append(next_cell)
	return false


func _trace_chase(
		room: Room,
		start: Vector2,
		target: Vector2,
		actor_radius: float,
		ticks: int,
	) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array([start])
	var current: Vector2 = start
	for tick in ticks:
		var to_target: Vector2 = target - current
		var motion: Vector2 = to_target.limit_length(CHASE_STEP)
		current = room.resolve_terrain_motion(
			current, motion, actor_radius, true)
		result.append(current)
	return result


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	_checked += 1
	if actual == expected:
		return
	_failed += 1
	printerr("  FAIL ", label, " — expected=", expected, " actual=", actual)


func _expect_not_equal(actual: Variant, expected: Variant, label: String) -> void:
	_checked += 1
	if actual != expected:
		return
	_failed += 1
	printerr("  FAIL ", label, " — both values were ", actual)


func _expect_true(actual: bool, label: String) -> void:
	_expect_equal(actual, true, label)


func _expect_false(actual: bool, label: String) -> void:
	_expect_equal(actual, false, label)
