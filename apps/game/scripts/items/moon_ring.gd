class_name MoonRing
extends Node2D

## What circles the hero and strikes whoever comes near.
##
## Every hero has something else going round: swords, fans, lanterns, shields, small black moons,
## stars. White orbs for all six said nothing about who was playing. The rules are here and the same
## for everybody; the 3D view (`StageShots.follow_guards`) shows them.
##
## **If a relic only changes a number, the screen looks the same no matter how
## strong you get.** People actually said "the attack always looks the same,
## so it feels boring." Damage going from 1 to 6 still shows one slash. Of
## course it does.
##
## Survivors solve this by **adding weapons.** A bible orbits, garlic spreads,
## lightning drops. Strength is read as **the screen getting louder**, not a
## number. These orbs are the first of that — once you have them they stay
## visible until death.
##
## Stack them and more orbs spin faster. Around four, they become a wall.

const GROUP: StringName = &"hero_guards"

## One of the saved ones has left the circle for somebody who came near, and is spent.
signal sent(dart: Dart)
## It found nobody any more. Nothing is lost.
signal came_back

## A saved piece on its way. Going round for nothing would be an ornament, so whoever comes within
## `dart_reach` gets one of them, one every `DART_REST` seconds. As soon as there are enough for the
## finisher those are kept, and only what is gathered on top goes out: ready stays ready.
class Dart:
	var at: Vector2 = Vector2.ZERO
	var way: Vector2 = Vector2.RIGHT
	var target: Node2D = null
	var damage: int = 1
	var age: float = 0.0

const DART_REACH: float = 150.0
## Hardly anybody gets that near to the Sage, whose stars fly out further instead of going round for nothing.
const DART_FAR: float = 250.0
## It goes for who is on the way here before who is here already: those the circle touches by itself, and
## a piece that flies is seen to do something.
const DART_LEAST: float = 66.0
const DART_REST: float = 4.2
const DART_SPEED: float = 400.0
const DART_LIFE: float = 1.2
## Where it strikes, whoever stands this near is struck too.
const DART_BURST: float = 26.0

## Time before one orb can hit the same spirit again.
## Without it, contact would hit every frame and instakill.
##
## **Each orb has its own timer.** The dictionary used to live on one
## `MoonRing` node, so eight orbs still hit a spirit once per 0.45s —
## `count` made the screen flashy and DPS did not move an inch. The only relic
## pick where nothing happened.
const REHIT_DELAY: float = 0.45

## They go round on a circle that lies on the floor, so it is seen from above at a slant. A round one
## stood upright round the hero like a hoop.
const SLANT: float = 0.62
const RADIUS: float = 38.0
const ORB_SIZE: float = 5.0
## Past six of a relic the circles overlap, so extras do not look like more — they only
## add distance checks and draws. `count` itself is not reduced. Arena must
## be able to turn overflow stacks into damage.
const MAX_VISIBLE_ORBS: int = 6
## Those that are saved up fill the same circle first and then a wider one, which goes round the
## other way.
const INNER: int = 6
const OUTER: int = 8
const OUTER_MORE: float = 21.0
const OUTER_PACE: float = -0.72
const EVOLVED_RADIUS: float = 47.0
const EVOLVED_ORB_SIZE: float = 6.0
const EVOLVED_SPIN: float = 1.22
## The 1px orb padding and spirit body-circle radius the old physics query used.
## Manual distance checks must use the same sum or swapping weapons would
## quietly widen range.
const PROBE_PADDING: float = 1.0

var damage: int = 10
## How many orbit. One more per stack.
var count: int = 1:
	set(value):
		count = maxi(value, 0)
		if is_inside_tree():
			_rebuild()
## Those the finisher's gauge has made (`Finisher`). They circle and strike like the others until the
## player throws them.
var forged: int = 0:
	set(value):
		if forged == maxi(value, 0):
			return
		if value > forged:
			_newest = 0.0
		forged = maxi(value, 0)
		if is_inside_tree():
			_rebuild()
## Thrown: nothing goes round until this is over.
var away: bool = false:
	set(value):
		if away == value:
			return
		away = value
		_newest = 0.0
		if is_inside_tree():
			_rebuild()

## Whether ring and ripple together became Moon Dance.
##
## The orbit widens and brightens the instant this is set. If the change waited
## until the next hit, picking the evolution card would have no reward.
var evolved: bool = false:
	set(value):
		if evolved == value:
			return
		evolved = value
		if is_inside_tree():
			_rebuild()

var _spin: float = 0.0
## Seconds since the last one came, and the angle between two: they make room for a new one.
var _newest: float = 1.0
var _apart: float = TAU
var _apart_outer: float = TAU
## Each orb has its own cooldown. See the `REHIT_DELAY` comment above.
var _cooldowns: Array[Dictionary] = []
var _candidates: Array[Node2D] = []
var darts: Array[Dart] = []
var dart_reach: float = DART_REACH
var _rest: float = DART_REST


func _ready() -> void:
	add_to_group(GROUP)
	_rebuild()


## Where one of them is, from the middle of the hero. `turned` looks a little ahead of the last tick.
func spot(index: int, turned: float = 0.0) -> Vector2:
	var outer: bool = index >= INNER
	var angle: float = (_spin + turned) * OUTER_PACE + _apart_outer * float(index - INNER) if outer \
		else _spin + turned + _apart * float(index)
	return Vector2(cos(angle), sin(angle) * SLANT) * (orbit_radius() + (OUTER_MORE if outer else 0.0))


## How fast they go round.
func pace() -> float:
	# More of them turn faster. Four is already too fast for the eye to follow.
	return (1.9 + 0.22 * float(mini(visible_count(), INNER))) * (EVOLVED_SPIN if evolved else 1.0)


## How far the one with this number has come into being, 0 to 1. Only the newest is still growing.
func grown(index: int) -> float:
	return clampf(_newest / 0.3, 0.0, 1.0) if away == false and index == visible_count() - 1 else 1.0


func set_candidates(candidates: Array[Node2D]) -> void:
	_candidates = candidates


## Rebuild the cooldown table when orb count changes.
##
## **Orbs are not nodes.** Used to spawn an `Area2D` per orb and call
## `get_overlapping_bodies()` every physics frame. Eight orbs meant eight
## queries, while physics kept pairing them with forty spirits. Orbs only need
## to draw; hits are asked once when they fire.
func _rebuild() -> void:
	_cooldowns.clear()
	for i in visible_count():
		_cooldowns.append({})


func visible_count() -> int:
	return 0 if away else mini(mini(count, MAX_VISIBLE_ORBS) + forged, INNER + OUTER)


## Stacks not drawn. Arena can compensate this many as damage.
func overflow_count() -> int:
	return maxi(count - MAX_VISIBLE_ORBS, 0)


func orbit_radius() -> float:
	return EVOLVED_RADIUS if evolved else RADIUS


func orb_size() -> float:
	return EVOLVED_ORB_SIZE if evolved else ORB_SIZE


func _physics_process(delta: float) -> void:
	_spin += delta * pace()
	_newest += delta
	if visible_count() > 0:
		var outer: int = visible_count() - INNER
		_apart = lerpf(_apart, TAU / float(mini(visible_count(), INNER)), minf(delta * 7.0, 1.0))
		_apart_outer = lerpf(_apart_outer, TAU / float(maxi(outer, 1)), minf(delta * 7.0, 1.0))
	# Skip a 30Hz physics tick and a 300px/s charging spirit tunnels between
	# two samples. This is at most 40×14 distance checks instead of a physics
	# server query, so check every tick.
	_probe_hits()
	_send(delta)
	_fly(delta)


func _send(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	if _rest > 0.0 or away or forged <= 0 or forged == Finisher.READY:
		return
	var target: Node2D = _closest(global_position, dart_reach, DART_LEAST)
	if target == null:
		target = _closest(global_position, DART_LEAST)
	if target == null:
		return
	_rest = DART_REST
	# The last one leaves: the others only close up and none of them jumps.
	var dart := Dart.new()
	dart.at = global_position + spot(visible_count() - 1)
	dart.target = target
	dart.way = dart.at.direction_to(Impact.body_centre(target))
	dart.damage = damage
	darts.append(dart)
	sent.emit(dart)


func _fly(delta: float) -> void:
	for index in range(darts.size() - 1, -1, -1):
		var dart: Dart = darts[index]
		dart.age += delta
		if not is_instance_valid(dart.target) or not dart.target.is_attackable():
			dart.target = _closest(dart.at, DART_REACH)
		if dart.target == null or dart.age > DART_LIFE:
			darts.remove_at(index)
			came_back.emit()
			continue
		var goal: Vector2 = Impact.body_centre(dart.target)
		var step: float = DART_SPEED * delta
		if dart.at.distance_to(goal) > step + Impact.body_radius(dart.target):
			dart.way = dart.at.direction_to(goal)
			dart.at += dart.way * step
			continue
		darts.remove_at(index)
		for body in _candidates.duplicate():
			if is_instance_valid(body) and body.is_attackable() and (body == dart.target
					or Impact.body_centre(body).distance_to(goal) <= DART_BURST + Impact.body_radius(body)):
				Impact.strike(body, dart.damage, dart.at, Impact.Weight.SOLID)
		get_tree().call_group(KillSparks.GROUP, "ring", goal, DART_BURST, Color.WHITE, 0.24, 4.0)


func _closest(from: Vector2, reach: float, beyond: float = 0.0) -> Node2D:
	var best: Node2D = null
	var least: float = reach
	for body in _candidates:
		if not is_instance_valid(body) or not body.is_attackable():
			continue
		var far: float = from.distance_to(body.global_position)
		if far >= beyond and far < least:
			least = far
			best = body
	return best


## Sweep once around the player and hit only spirits near a real orb.
## Compare the arena's existing 40-cap list directly to skip a physics-server
## round trip and result Dictionary alloc.
func _probe_hits() -> void:
	var shown: int = visible_count()
	var radius: float = orbit_radius()
	var now: float = float(Time.get_ticks_msec()) * 0.001
	var orbs: PackedVector2Array = PackedVector2Array()
	for i in shown:
		orbs.append(global_position + spot(i))

	for body in _candidates:
		if not is_instance_valid(body) or not body.is_attackable():
			continue
		var center: Vector2 = Impact.body_centre(body)
		var contact: float = orb_size() + PROBE_PADDING \
			+ Impact.body_radius(body)
		# They stay between the short side of the inner circle and the long side of the outer one. A
		# spirit outside that band cannot touch any, so skip all the fine comparisons.
		var center_distance_sq: float = global_position.distance_squared_to(center)
		var inner: float = maxf(radius * SLANT - contact, 0.0)
		var outer: float = radius + (OUTER_MORE if shown > INNER else 0.0) + contact
		if center_distance_sq < inner * inner or center_distance_sq > outer * outer:
			continue
		for i in orbs.size():
			var at: Vector2 = orbs[i]
			if at.distance_squared_to(center) <= contact * contact:
				_strike(i, body, at, now)


func _strike(orb: int, spirit: Object, at: Vector2, now: float) -> void:
	if spirit == null or not spirit.has_method("take_damage"):
		return
	if not spirit.is_attackable():
		return
	if orb >= _cooldowns.size():
		return
	var cooldown: Dictionary = _cooldowns[orb]
	var id: int = spirit.get_instance_id()
	if float(cooldown.get(id, 0.0)) > now:
		return
	cooldown[id] = now + REHIT_DELAY
	Impact.strike(spirit, damage, at, Impact.Weight.LIGHT)
