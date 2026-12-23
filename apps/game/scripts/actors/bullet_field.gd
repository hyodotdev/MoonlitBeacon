class_name BulletField
extends Node2D

## Every small enemy bullet in the field, in one node.
##
## The big volleys of a guardian (a fan, a ring, a cross) are `MoonBolt` nodes, capped at two dozen because each
## one is two nodes and the late-game budget is twelve hundred. The bullets you *weave through* (a spiral
## turning slowly, a stream that sways, a ring that drifts) cannot be nodes: a shooter needs a hundred of them
## at once. Here they are rows in packed arrays, moved, tested against the player and drawn by this one node,
## so a hundred and fifty cost one node, one texture and a few dozen microseconds a tick.
##
## They are meant to be dodged, not to be unfair. They come at about a hero's own pace, they hit only where the
## picture shows them inside the hero (`Flight`), they stop on structures (so cover is cover) and fade out over the
## last stretch of their range, and a hit only asks the arena the same question a touch does: it has its own
## invulnerable time.
##
## A **missile** is a bullet that turns after the hero. It turns slower than a hero sidesteps, and it goes off on
## whatever it meets first: a tree, or a spirit it was led into.

const GROUP: StringName = &"bullet_field"
## Alive at once. Past this a barrage simply skips the shots it cannot place: it never deletes one already flying.
const LIMIT: int = 240
## How wide a small bullet is drawn.
const DRAW_SIZE: float = 13.0
## Missiles in the air at once, and how one flies.
const MISSILE_LIMIT: int = 8
const MISSILE_TURN: float = 1.55
const MISSILE_SPEED: float = 104.0
const MISSILE_RANGE: float = 420.0
## A missile looks where it is going for this long before it turns after anybody.
const MISSILE_BLIND: float = 0.35
## And past this it only flies on: it has lost you.
const MISSILE_TIRED: float = 3.0
## This near it has made up its mind and flies straight on, so a step to the side, early or late, is an answer.
## Whoever it has flown past it has lost: it does not come round again.
const MISSILE_COMMITS: float = 72.0
const MISSILE_LOST: float = 1.5
const MISSILE_BLAST: float = 34.0
const MISSILE_TOUCH: float = 9.0
## Seconds between two last breaths of felled spirits.
const PARTING_GAP: float = 0.3
## A bullet fades over its last stretch and is gone, so nothing hangs in the air at the far end of the map.
const FADE_DISTANCE: float = 40.0
## Bullets test the structures every few ticks: at their speeds that is a pixel or two.
const TERRAIN_EVERY: int = 3
const TERRAIN_RADIUS: float = 3.0
const SPARK_LIMIT: int = 28
const SPARK_SECONDS: float = 0.3

const TEXTURE: Texture2D = preload("res://assets/custom/items/projectiles/hostile_moon_bolt.png")

## Whose a bullet is: only for the tests and the play bot, so a hit can say what threw it.
enum Source { NONE, CASTER, WEAVER, WISP, AURA, STREAM, MOB, SOLO, MISSILE }

## The colours of the night's bullets: one family, hot pink, and nothing else in the game is in it. Blue is water,
## embers and the Warden's own light; gold is loot; mint is safe. A bullet in one of those was taken for the thing.
enum Tint { PINK, CORAL, ROSE, MAGENTA, BERRY }
const TINTS: Array[Color] = [
	Color(1.0, 0.38, 0.56, 1.0),
	Color(1.0, 0.45, 0.4, 1.0),
	Color(1.0, 0.42, 0.72, 1.0),
	Color(0.92, 0.42, 1.0, 1.0),
	Color(1.0, 0.34, 0.48, 1.0),
]
## The sheet has one orb for each tint, side by side.
const ORB_TEXELS: float = 64.0

## Sent with where the bullet was when it hit. The arena answers it as it answers a touch.
signal struck(at: Vector2)
## A bullet has just brushed past the hero, once for each bullet.
signal grazed(at: Vector2, missile: bool)
## A missile went off: it was shot down, or it flew against a tree or a spirit, or has burnt out.
signal went_off(at: Vector2)

var _pos: PackedVector2Array = PackedVector2Array()
var _vel: PackedVector2Array = PackedVector2Array()
var _accel: PackedFloat32Array = PackedFloat32Array()
var _turn: PackedFloat32Array = PackedFloat32Array()
var _tint: PackedInt32Array = PackedInt32Array()
var _source: PackedInt32Array = PackedInt32Array()
var _range_left: PackedFloat32Array = PackedFloat32Array()
var _age: PackedFloat32Array = PackedFloat32Array()
## 1 for a missile, 0 for the rest.
var _missile: PackedByteArray = PackedByteArray()
var _brushed: PackedByteArray = PackedByteArray()
## Instance id of who threw it, so what it threw can go with it.
var _owner: PackedInt64Array = PackedInt64Array()
## Whom a missile can be led into.
var _crowd: Array[Node2D] = []
var _spark_pos: PackedVector2Array = PackedVector2Array()
var _spark_age: PackedFloat32Array = PackedFloat32Array()
var _spark_tint: PackedInt32Array = PackedInt32Array()
var _target: Node2D = null
var _centers: PackedVector2Array = PackedVector2Array()
var _radii: PackedFloat32Array = PackedFloat32Array()
var _tick: int = 0
var _quiet_left: float = 0.0
var _volley_wait: float = 0.0
var _parting_wait: float = 0.0
## Shots that could not be placed because the field was full, for the tests and the play bot to read.
var refused: int = 0
var _texture_half: Vector2 = Vector2.ONE * DRAW_SIZE * 0.5


func _ready() -> void:
	add_to_group(GROUP)
	# Above the y-sorted actors: a bullet is drawn over whoever it is flying past.
	z_index = 20
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


static func of(node: Node) -> BulletField:
	if node == null or not node.is_inside_tree():
		return null
	return node.get_tree().get_first_node_in_group(GROUP) as BulletField


## Ordinary spirits stop throwing for this long: the first moments in a new place are for looking round.
func quiet_for(seconds: float) -> void:
	_quiet_left = maxf(_quiet_left, seconds)


func is_quiet() -> bool:
	return _quiet_left > 0.0


## The shooters on the screen take turns: one may start a volley only when `gap` seconds have passed since the last
## one started, so a room of casters is a rhythm and not a wall. Returns whether this one may.
func claim_volley(gap: float) -> bool:
	if _volley_wait > 0.0:
		return false
	_volley_wait = gap
	return true


## Last breaths take turns as well: a burst that fells ten spirits is answered by one.
func claim_parting() -> bool:
	if _parting_wait > 0.0:
		return false
	_parting_wait = PARTING_GAP
	return true


## The one whose bullets hurt.
func set_target(target: Node2D) -> void:
	_target = target


## Spirits a missile goes off on. The array is the arena's own, so it is always the living ones.
func set_crowd(crowd: Array[Node2D]) -> void:
	_crowd = crowd


## The structures bullets stop on. Taken once from the room, which does not change while it stands.
func set_terrain_room(room: Room) -> void:
	_centers.clear()
	_radii.clear()
	if room == null or not is_instance_valid(room):
		return
	for obstacle in room.terrain_obstacle_snapshot():
		_centers.append(room.to_global(obstacle["at"] as Vector2))
		_radii.append(float(obstacle["radius"]) + TERRAIN_RADIUS)


func count() -> int:
	return _pos.size()


func is_full() -> bool:
	return _pos.size() >= LIMIT


func positions() -> PackedVector2Array:
	return _pos


func velocities() -> PackedVector2Array:
	return _vel


func missile_count() -> int:
	return _missile.count(1)


## Fire one bullet. `advance` is how long ago it should have left, so a barrage that ticks at a fixed rate still
## spaces its bullets evenly. Returns false, and places nothing, when the field is full.
func spawn(at: Vector2, angle: float, speed: float, tint: int = Tint.PINK, range_px: float = 300.0,
		accel: float = 0.0, turn: float = 0.0, advance: float = 0.0, source: int = Source.NONE,
		owner_id: int = 0) -> bool:
	if _pos.size() >= LIMIT:
		refused += 1
		return false
	var direction: Vector2 = Vector2.RIGHT.rotated(angle)
	_pos.append(at + direction * speed * advance)
	_vel.append(direction * speed)
	_accel.append(accel)
	_turn.append(turn)
	_tint.append(clampi(tint, 0, TINTS.size() - 1))
	_source.append(source)
	_range_left.append(range_px - speed * advance)
	_age.append(advance)
	_missile.append(0)
	_brushed.append(0)
	_owner.append(owner_id)
	return true


## Send a missile off. It is refused when enough of them are in the air.
func send_missile(at: Vector2, angle: float, haste: float = 1.0, owner_id: int = 0) -> bool:
	if missile_count() >= MISSILE_LIMIT:
		refused += 1
		return false
	if not spawn(at, angle, MISSILE_SPEED * haste, Tint.PINK, MISSILE_RANGE * haste, 0.0, 0.0, 0.0,
			Source.MISSILE, owner_id):
		return false
	_missile[-1] = 1
	return true


## A fan of `count` bullets around `angle`, `spread` radians wide in all.
func fan(at: Vector2, angle: float, count: int, spread: float, speed: float, tint: int = Tint.PINK,
		range_px: float = 300.0, advance: float = 0.0, source: int = Source.NONE) -> int:
	var placed: int = 0
	for index in count:
		var t: float = 0.0 if count == 1 else float(index) / float(count - 1) - 0.5
		if spawn(at, angle + spread * t, speed, tint, range_px, 0.0, 0.0, advance, source):
			placed += 1
	return placed


## `count` bullets round a circle, the first at `first_angle`.
func ring(at: Vector2, count: int, first_angle: float, speed: float, tint: int = Tint.PINK,
		range_px: float = 300.0, advance: float = 0.0, source: int = Source.NONE, owner_id: int = 0) -> int:
	var placed: int = 0
	for index in count:
		if spawn(at, first_angle + TAU * float(index) / float(count), speed, tint, range_px, 0.0, 0.0, advance, source,
				owner_id):
			placed += 1
	return placed


## How many bullets are within `radius` of `at`.
func count_near(at: Vector2, radius: float) -> int:
	var found: int = 0
	var limit: float = radius * radius
	for index in _pos.size():
		if _pos[index].distance_squared_to(at) <= limit:
			found += 1
	return found


func _empty() -> void:
	_pos.clear()
	_vel.clear()
	_accel.clear()
	_turn.clear()
	_tint.clear()
	_source.clear()
	_range_left.clear()
	_age.clear()
	_missile.clear()
	_brushed.clear()
	_owner.clear()


## Everything gone, silently.
func clear() -> void:
	_empty()
	_spark_pos.clear()
	_spark_age.clear()
	_spark_tint.clear()
	queue_redraw()


## Everything turns to sparks and is gone: what a guardian's bullets do when it falls.
func dissolve() -> void:
	var step: int = maxi(_pos.size() / SPARK_LIMIT, 1)
	for index in range(0, _pos.size(), step):
		_add_spark(_pos[index], _tint[index])
	_empty()
	queue_redraw()


## Only those within `radius` of `at` turn to sparks. Returns how many.
func dissolve_near(at: Vector2, radius: float) -> int:
	var gone: int = 0
	var reach: float = radius * radius
	for index in range(_pos.size() - 1, -1, -1):
		if _pos[index].distance_squared_to(at) > reach:
			continue
		_add_spark(_pos[index], _tint[index])
		_remove(index)
		gone += 1
	if gone > 0:
		queue_redraw()
	return gone


## Missiles that `meets` (a place on the floor -> bool) finds go off where they are. Returns how many.
func burst_missiles(meets: Callable) -> int:
	var gone: PackedVector2Array = PackedVector2Array()
	for index in range(_pos.size() - 1, -1, -1):
		if _missile[index] == 1 and meets.call(_pos[index]):
			gone.append(_pos[index])
			_add_spark(_pos[index], _tint[index])
			_remove(index)
	for at in gone:
		went_off.emit(at)
	return gone.size()


## Small bullets that `meets` (a place on the floor -> bool) finds are cut out of the air, at most
## `most` of them. Missiles have a way of their own to end. Says where they were.
func cut_down(meets: Callable, most: int) -> PackedVector2Array:
	var cut: PackedVector2Array = PackedVector2Array()
	for index in range(_pos.size() - 1, -1, -1):
		if cut.size() >= most:
			break
		if _missile[index] == 0 and meets.call(_pos[index]):
			cut.append(_pos[index])
			_add_spark(_pos[index], _tint[index])
			_remove(index)
	return cut


## Take everything within `radius` of `at` out of the air and say where it was: the hero sends it back.
func take_near(at: Vector2, radius: float, most: int = LIMIT) -> PackedVector2Array:
	var taken: PackedVector2Array = PackedVector2Array()
	var reach: float = radius * radius
	for index in range(_pos.size() - 1, -1, -1):
		if _pos[index].distance_squared_to(at) > reach:
			continue
		if taken.size() < most:
			taken.append(_pos[index])
		else:
			_add_spark(_pos[index], _tint[index])
		_remove(index)
	return taken


## A larger bolt that flies by itself has brushed past the hero.
func brush(at: Vector2) -> void:
	grazed.emit(at, false)


## What `owner_id` threw goes out with it. Returns how many.
func dissolve_from(owner_id: int) -> int:
	var gone: int = 0
	for index in range(_pos.size() - 1, -1, -1):
		if _owner[index] != owner_id:
			continue
		_add_spark(_pos[index], _tint[index])
		_remove(index)
		gone += 1
	return gone


func _add_spark(at: Vector2, tint: int) -> void:
	if _spark_pos.size() >= SPARK_LIMIT:
		return
	_spark_pos.append(at)
	_spark_age.append(0.0)
	_spark_tint.append(tint)


func _remove(index: int) -> void:
	var last: int = _pos.size() - 1
	if index != last:
		_pos[index] = _pos[last]
		_vel[index] = _vel[last]
		_accel[index] = _accel[last]
		_turn[index] = _turn[last]
		_tint[index] = _tint[last]
		_source[index] = _source[last]
		_range_left[index] = _range_left[last]
		_age[index] = _age[last]
		_missile[index] = _missile[last]
		_brushed[index] = _brushed[last]
		_owner[index] = _owner[last]
	_pos.resize(last)
	_vel.resize(last)
	_accel.resize(last)
	_turn.resize(last)
	_tint.resize(last)
	_source.resize(last)
	_range_left.resize(last)
	_age.resize(last)
	_missile.resize(last)
	_brushed.resize(last)
	_owner.resize(last)


func _physics_process(real_delta: float) -> void:
	var delta: float = real_delta * HostilePace.value
	_tick += 1
	_quiet_left = maxf(_quiet_left - delta, 0.0)
	_volley_wait = maxf(_volley_wait - delta, 0.0)
	_parting_wait = maxf(_parting_wait - delta, 0.0)
	var chest: Vector2 = Vector2.ZERO
	var can_hit: bool = _target != null and is_instance_valid(_target)
	if can_hit:
		chest = _target.global_position
	var brush: Vector2 = Flight.HERO_REACH + Flight.GRAZE
	# Told only after the last one has moved: whoever listens may take bullets out of the air.
	var hit_at: PackedVector2Array = PackedVector2Array()
	var brushed_at: PackedVector2Array = PackedVector2Array()
	var brushed_missiles: PackedVector2Array = PackedVector2Array()
	var bursts: PackedVector2Array = PackedVector2Array()
	var index: int = 0
	while index < _pos.size():
		var velocity: Vector2 = _vel[index]
		var speed_up: float = _accel[index]
		if speed_up != 0.0:
			var length: float = velocity.length()
			if length > 0.001:
				velocity = velocity / length * maxf(length + speed_up * delta, 0.0)
		var turn: float = _turn[index]
		if turn != 0.0:
			velocity = velocity.rotated(turn * delta)
		_age[index] += delta
		var missile: bool = _missile[index] == 1
		if missile and can_hit and _age[index] > MISSILE_BLIND and _age[index] < MISSILE_TIRED:
			var way: Vector2 = chest - _pos[index]
			var off: float = velocity.angle_to(way)
			if absf(off) > MISSILE_LOST or way.length_squared() < MISSILE_COMMITS * MISSILE_COMMITS:
				_age[index] = MISSILE_TIRED
			else:
				velocity = velocity.rotated(clampf(off, -MISSILE_TURN * delta, MISSILE_TURN * delta))
		_vel[index] = velocity
		var from: Vector2 = _pos[index]
		var to: Vector2 = from + velocity * delta
		if can_hit and absf(to.x - chest.x) < 40.0 and absf(to.y - chest.y) < 48.0:
			if Flight.meets(from, to, chest, Flight.HERO_REACH):
				_add_spark(to, _tint[index])
				_remove(index)
				hit_at.append(to)
				continue
			# Only once it is on its way out: until then it may still hit.
			if _brushed[index] == 0 and velocity.dot(to - chest) > 0.0 and Flight.inside(to, chest, brush):
				_brushed[index] = 1
				if missile:
					brushed_missiles.append(to)
				else:
					brushed_at.append(to)
		if (_tick + index) % TERRAIN_EVERY == 0 and (_blocked(to) or missile and _led_into(to, index)):
			_add_spark(to, _tint[index])
			_remove(index)
			if missile:
				bursts.append(to)
			continue
		_pos[index] = to
		var left: float = _range_left[index] - from.distance_to(to)
		_range_left[index] = left
		if left <= 0.0:
			_remove(index)
			if missile:
				bursts.append(to)
			continue
		index += 1
	var spark: int = 0
	while spark < _spark_pos.size():
		_spark_age[spark] += delta
		if _spark_age[spark] >= SPARK_SECONDS:
			var last: int = _spark_pos.size() - 1
			_spark_pos[spark] = _spark_pos[last]
			_spark_age[spark] = _spark_age[last]
			_spark_tint[spark] = _spark_tint[last]
			_spark_pos.resize(last)
			_spark_age.resize(last)
			_spark_tint.resize(last)
			continue
		spark += 1
	for at in hit_at:
		struck.emit(at)
	for at in brushed_at:
		grazed.emit(at, false)
	for at in brushed_missiles:
		grazed.emit(at, true)
	for at in bursts:
		went_off.emit(at)


func _blocked(at: Vector2) -> bool:
	for index in _centers.size():
		var reach: float = _radii[index]
		if at.distance_squared_to(_centers[index]) < reach * reach:
			return true
	return false


## Has the missile met a spirit, other than the one that has only just sent it?
func _led_into(at: Vector2, index: int) -> bool:
	if _age[index] < 0.7:
		return false
	for body in _crowd:
		if is_instance_valid(body) and body.call("is_attackable") and Flight.inside(at,
				Impact.body_centre(body), Impact.body_reach(body) + Vector2.ONE * MISSILE_TOUCH):
			return true
	return false


func _process(_delta: float) -> void:
	if not _pos.is_empty() or not _spark_pos.is_empty():
		queue_redraw()


func _draw() -> void:
	# Drawn a fraction of a tick ahead of where the last tick left it, so a hundred and twenty hertz screen sees
	# smooth flight from a sixty hertz simulation.
	var lead: float = Engine.get_physics_interpolation_fraction() \
		/ float(Engine.physics_ticks_per_second) * HostilePace.value
	var size: Vector2 = Vector2.ONE * DRAW_SIZE
	draw_set_transform(Vector2(0.0, -Flight.HEIGHT))
	for index in 0 if Flight.staged else _pos.size():
		var fade: float = clampf(_range_left[index] / FADE_DISTANCE, 0.0, 1.0)
		var at: Vector2 = _pos[index] + _vel[index] * lead
		draw_texture_rect_region(TEXTURE, Rect2(at - _texture_half, size),
			Rect2(_tint[index] * ORB_TEXELS, 0.0, ORB_TEXELS, ORB_TEXELS),
			Color(1.0, 1.0, 1.0, fade))
	for index in _spark_pos.size():
		var t: float = _spark_age[index] / SPARK_SECONDS
		var color: Color = TINTS[_spark_tint[index]]
		color.a = (1.0 - t) * 0.8
		MoonLight.ring(self, _spark_pos[index], 3.0 + 10.0 * t, color)
