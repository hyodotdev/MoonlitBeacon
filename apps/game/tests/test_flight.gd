extends Node

## What a shot can hit is what is seen.
##
## The rules are flat and the picture is not. This holds the two together: the ovals of `Flight` against the
## models that are really drawn, how a shot from above, below and beside meets a hero, that a near miss is told
## from a hit, that a missile can be walked away from and led into a spirit, and that a full ring sends the
## bullets back.

const STEP: float = 1.0 / 60.0

var _failed: int = 0
var _checked: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_bodies_match_the_models()
	_test_hero_is_hit_where_it_is_seen()
	_test_grazes()
	_test_missiles_can_be_dodged()
	_test_missiles_can_be_led_and_shot()
	_test_bullets_are_taken_and_silenced()
	_test_weave()
	_test_solos_leave_a_way()
	print("flight: %d checks, %d failed" % [_checked, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


## Every corner of a model as the camera sees it, in map pixels from its feet.
func _seen_box(meshes: Array, figure: Node3D, scale_of: Basis) -> Rect2:
	var box := Rect2()
	var first: bool = true
	for mesh: Mesh in meshes:
		for surface in mesh.get_surface_count():
			for corner: Vector3 in mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var at: Vector2 = StageSpace.seen(figure.transform * (scale_of * corner))
				if first:
					box = Rect2(at, Vector2.ZERO)
					first = false
				box = box.expand(at)
	return box


func _test_bodies_match_the_models() -> void:
	for sheet: String in Flight.BODIES:
		var entry: Array = StageCast.SPIRITS.get(sheet, StageCast.GUARDIANS.get(sheet, []))
		_expect(not entry.is_empty(), "%s is somebody" % sheet)
		if entry.is_empty():
			continue
		var scene := (load(StageModel.FOLDER + str(entry[0]) + ".glb") as PackedScene).instantiate()
		var meshes: Array = []
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			meshes.append((node as MeshInstance3D).mesh)
		var holder := Node3D.new()
		var small: bool = StageCast.SPIRITS.has(sheet)
		holder.basis = Basis(Vector3.RIGHT, -(0.42 if small else StageCast.GUARDIAN_LEAN))
		var box: Rect2 = _seen_box(meshes, holder, Basis.from_scale(Vector3.ONE * float(entry[1])))
		var lift: float = float(entry[3]) if small else 0.0
		var told: Array = Flight.BODIES[sheet]
		var top: float = -box.position.y + lift
		_expect(absf(top - float(told[2])) <= maxf(top * 0.22, 4.0),
			"%s is as tall as it is drawn (%.0f, drawn %.0f)" % [sheet, told[2], top])
		_expect(float(told[0]) <= box.size.x * 0.5 * 1.25 and float(told[0]) >= box.size.x * 0.5 * 0.5,
			"%s is as wide as it is drawn (%.0f, drawn %.0f)" % [sheet, told[0], box.size.x * 0.5])
		holder.free()
		scene.free()


func _field(hero: Vector2) -> Array:
	var field := BulletField.new()
	add_child(field)
	field.set_physics_process(false)
	var player := Node2D.new()
	player.position = hero
	add_child(player)
	field.set_target(player)
	return [field, player]


## Fly one bullet at a hero at the middle, `off` beside the straight way. Returns `[hits, grazes]`.
func _fly(way: Vector2, off: float) -> Array[int]:
	var made: Array = _field(Vector2.ZERO)
	var field: BulletField = made[0]
	var told: Array[int] = [0, 0]
	field.struck.connect(func(_at: Vector2) -> void: told[0] += 1)
	field.grazed.connect(func(_at: Vector2, _missile: bool) -> void: told[1] += 1)
	field.spawn(-way * 90.0 + way.orthogonal() * off, way.angle(), 90.0, 0, 400.0)
	for _tick in 130:
		field._physics_process(STEP)
	field.free()
	made[1].free()
	return told


func _test_hero_is_hit_where_it_is_seen() -> void:
	for way: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT, Vector2(1, 1).normalized()]:
		var half: float = Flight.lane(way)
		_expect(_fly(way, 0.0)[0] == 1, "a bullet straight at the hero hits (%s)" % way)
		_expect(_fly(way, half - 0.8)[0] == 1, "and one just inside the lane that is painted (%s)" % way)
		_expect(_fly(way, half + 0.8)[0] == 0, "but not one just outside it (%s)" % way)
	# Seen on the screen the bullet is `HEIGHT` above its place on the floor. From above it must count while it
	# is still at the head, not when it has crossed the whole body.
	var made: Array = _field(Vector2.ZERO)
	var field: BulletField = made[0]
	var seen: Array[float] = []
	field.struck.connect(func(at: Vector2) -> void: seen.append(at.y - Flight.HEIGHT))
	field.spawn(Vector2(0, -90), PI * 0.5, 90.0, 0, 400.0)
	for _tick in 130:
		field._physics_process(STEP)
	_expect(seen.size() == 1 and seen[0] < -36.0 and seen[0] > -52.0,
		"a bullet from above counts at the head (%s)" % [seen])
	field.free()
	made[1].free()


func _test_grazes() -> void:
	for way: Vector2 in [Vector2.DOWN, Vector2.RIGHT]:
		var near: Array[int] = _fly(way, Flight.lane(way) + 6.0)
		_expect(near[0] == 0 and near[1] == 1, "a bullet that brushes past is one graze (%s)" % [near])
		var far: Array[int] = _fly(way, Flight.lane(way) + 30.0)
		_expect(far[0] == 0 and far[1] == 0, "one that goes wide is none (%s)" % [far])
		_expect(_fly(way, 0.0)[1] == 0, "and a hit is no graze")


func _slowest_hero() -> float:
	var slowest: float = INF
	for file in DirAccess.get_files_at("res://resources/heroes"):
		var hero := load("res://resources/heroes/" + file) as Hero if file.ends_with(".tres") else null
		if hero != null:
			slowest = minf(slowest, Player.DEFAULT_SPEED * hero.speed_scale)
	return slowest


func _test_missiles_can_be_dodged() -> void:
	# The slowest hero waits until it is this near and then only walks to the side.
	for near: float in [60.0, 75.0, 95.0]:
		var hits: int = _missiles_that_find(_slowest_hero(), near)
		_expect(hits == 0, "the slowest hero steps out of the way of a missile %.0f px away (%d of 32 hit)" % [near, hits])
	var made: Array = _field(Vector2.ZERO)
	var struck: Array[int] = [0]
	(made[0] as BulletField).struck.connect(func(_at: Vector2) -> void: struck[0] += 1)
	(made[0] as BulletField).send_missile(Vector2(160, 40), PI, 1.0)
	for _tick in 300:
		made[0]._physics_process(STEP)
	_expect(struck[0] == 1, "but whoever stands still is found")
	var placed: int = 0
	for _i in 20:
		placed += int((made[0] as BulletField).send_missile(Vector2(300, 0), 0.0))
	_expect(placed == BulletField.MISSILE_LIMIT, "never more than %d missiles at once" % BulletField.MISSILE_LIMIT)
	made[0].free()
	made[1].free()


func _missiles_that_find(speed: float, near: float) -> int:
	var hits: Array[int] = [0]
	for index in 16:
		var from: Vector2 = Vector2.from_angle(TAU * float(index) / 16.0) * 170.0
		for side: float in [-1.0, 1.0]:
			var made: Array = _field(Vector2.ZERO)
			var field: BulletField = made[0]
			var player: Node2D = made[1]
			field.struck.connect(func(_at: Vector2) -> void: hits[0] += 1)
			field.send_missile(from, (-from).angle(), 1.16)
			var walk: Vector2 = Vector2.ZERO
			for _tick in 420:
				if field.count() == 0:
					break
				var gap: Vector2 = player.position - field.positions()[0]
				if walk == Vector2.ZERO and gap.length() < near:
					walk = gap.normalized().orthogonal() * side
				player.position += walk * speed * STEP
				field._physics_process(STEP)
			field.free()
			player.free()
	return hits[0]


class Dummy:
	extends Node2D

	func is_attackable() -> bool:
		return true


func _test_missiles_can_be_led_and_shot() -> void:
	var made: Array = _field(Vector2.ZERO)
	var field: BulletField = made[0]
	var burst: Array[Vector2] = []
	field.went_off.connect(func(at: Vector2) -> void: burst.append(at))
	var body := Dummy.new()
	body.position = Vector2(60, 0)
	add_child(body)
	var crowd: Array[Node2D] = [body]
	field.set_crowd(crowd)
	field.send_missile(Vector2(200, 0), PI)
	for _tick in 200:
		field._physics_process(STEP)
	_expect(burst.size() == 1 and burst[0].x > 50.0, "a missile goes off on a spirit in its way (%s)" % [burst])
	burst.clear()
	field.send_missile(Vector2(200, 0), PI)
	field.spawn(Vector2(200, 0), PI, 50.0)
	var gone: int = field.burst_missiles(func(_at: Vector2) -> bool: return true)
	_expect(gone == 1 and burst.size() == 1 and field.count() == 1, "a shot bursts missiles and not bullets")
	field.free()
	body.free()
	made[1].free()


func _test_bullets_are_taken_and_silenced() -> void:
	var made: Array = _field(Vector2(900, 900))
	var field: BulletField = made[0]
	for index in 10:
		field.spawn(Vector2(20.0 * index, 0.0), 0.0, 1.0, 0, 300.0, 0.0, 0.0, 0.0, 0, 7 if index % 2 == 0 else 8)
	_expect(field.dissolve_from(7) == 5 and field.count() == 5, "a tune goes out with whoever played it")
	var taken: PackedVector2Array = field.take_near(Vector2.ZERO, 100.0)
	_expect(taken.size() == 3 and field.count() == 2, "what is near is taken, what is far flies on (%d, %d)" % [
		taken.size(), field.count()])
	# Whoever listens may take bullets out of the air while others are still being moved.
	field.clear()
	made[1].position = Vector2.ZERO
	field.grazed.connect(func(_at: Vector2, _missile: bool) -> void: field.take_near(Vector2.ZERO, 500.0))
	for index in 30:
		field.spawn(Vector2(-40.0 - index, Flight.lane(Vector2.RIGHT) + 5.0), 0.0, 90.0, 0, 400.0)
	for _tick in 80:
		field._physics_process(STEP)
	_expect(field.count() == 0, "a full ring may empty the air in the middle of a tick")
	field.free()
	made[1].free()


func _test_weave() -> void:
	var weave := Weave.new()
	var needed: int = 0
	while not weave.graze() and needed < 100:
		needed += 1
	_expect(needed + 1 == int(Weave.FULL), "%d grazes fill the ring (%d)" % [int(Weave.FULL), needed + 1])
	_expect(weave.haste() < 1.0 and weave.haste() >= 0.7, "near misses quicken the hands, within reason")
	_expect(weave.tick(Weave.HEAT_SECONDS + 0.1) and weave.haste() == 1.0, "and that passes")
	weave.spill()
	_expect(is_equal_approx(weave.filled, 0.5), "a hit spills half of the ring")
	weave.spend()
	_expect(weave.filled == 0.0 and weave.returns == 1, "an answer empties it")


## Whatever a solo plays, some place a hero can walk to in time stays free of it. The hero here is a plain one:
## ten times a second it looks where the bullets are going and steps to where none will be.
func _test_solos_leave_a_way() -> void:
	var speed: float = _slowest_hero()
	seed(77)
	for night: int in [1, 4, 9, 30, 100]:
		_expect(SpiritSolo.pace(night) <= speed * 1.12, "night %d plays no faster than a hero can answer" % night)
		_expect(SpiritSolo.gap(night) >= SpiritSolo.GAP_LEAST, "night %d still draws breath between two" % night)
		for tune: int in SpiritSolo.Tune.values():
			var hits: Array[int] = [0]
			for start in 6:
				var made: Array = _field(Vector2.from_angle(float(start)) * 140.0)
				var field: BulletField = made[0]
				var player: Node2D = made[1]
				field.struck.connect(func(_at: Vector2) -> void: hits[0] += 1)
				var solo := SpiritSolo.new(tune, night, 1)
				var walk: Vector2 = Vector2.ZERO
				for tick in 420:
					if tick % 6 == 0:
						walk = _way_out(field, player.position, speed)
					player.position += walk * speed * STEP
					solo.tick(STEP, Vector2.ZERO, player.position.angle(), field)
					field._physics_process(STEP)
				field.free()
				player.free()
			_expect(hits[0] <= 1, "night %d leaves a way through tune %s (%d hits in 6)" % [
				night, SpiritSolo.Tune.keys()[tune], hits[0]])


func _way_out(field: BulletField, at: Vector2, speed: float) -> Vector2:
	var best: Vector2 = Vector2.ZERO
	var least: float = INF
	var room: Vector2 = Flight.HERO_REACH + Vector2(4.0, 4.0)
	for index in 17:
		var way: Vector2 = Vector2.ZERO if index == 16 else Vector2.from_angle(TAU * float(index) / 16.0)
		var cost: float = 0.5 if index < 16 else 0.0
		cost += absf((at + way * speed * 0.6).length() - 140.0) * 0.02
		for bullet in field.count():
			var gap: Vector2 = field.positions()[bullet] - at
			if gap.length() > 260.0:
				continue
			var way_there: Vector2 = field.velocities()[bullet] - way * speed
			for span: Array in [[0.0, 0.5, 60.0], [0.5, 1.1, 25.0]]:
				if Flight.meets(gap + way_there * float(span[0]), gap + way_there * float(span[1]), Vector2.ZERO, room):
					cost += float(span[2])
					break
		if cost < least:
			least = cost
			best = way
	return best


func _expect(actual: bool, label: String) -> void:
	_checked += 1
	if actual:
		return
	_failed += 1
	printerr("  FAIL ", label)
