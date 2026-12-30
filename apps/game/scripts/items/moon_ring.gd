class_name MoonRing
extends Node2D

## What circles the hero and strikes whoever comes near. What was saved up for the finisher (`forged`) is
## used up by it: one for each spirit that runs into the circle.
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

## Somebody has run into a saved piece. It is used up on them, and whoever holds the ring strikes the blow.
signal bumped(body: Node2D, at: Vector2)

## A used-up piece for the moment it is still seen: it goes on the way it struck and breaks.
class Shard:
	var at: Vector2 = Vector2.ZERO
	var way: Vector2 = Vector2.RIGHT
	var age: float = 0.0

const SHARD_LIFE: float = 0.3
const SHARD_SPEED: float = 210.0
## Between two of them. A pack that arrives at once does not take the whole circle with it.
const BUMP_REST: float = 0.9
## Those a chest gave fly from it to their places, one after the other.
const GIFT_SECONDS: float = 0.44
const GIFT_APART: float = 0.09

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
var shards: Array[Shard] = []
var _rest: float = 0.0
var gift_from: Vector2 = Vector2.ZERO
var _gifts: int = 0
var _gift_age: float = 0.0
## Where the first of each circle is, apart from the turning: when one goes, the others stay where they are.
var _shift: float = 0.0
var _shift_outer: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_rebuild()


## Where one of them is, from the middle of the hero. `turned` looks a little ahead of the last tick.
func spot(index: int, turned: float = 0.0) -> Vector2:
	var outer: bool = index >= INNER
	var angle: float = (_spin + turned) * OUTER_PACE + _shift_outer + _apart_outer * float(index - INNER) if outer \
		else _spin + turned + _shift + _apart * float(index)
	return Vector2(cos(angle), sin(angle) * SLANT) * (orbit_radius() + (OUTER_MORE if outer else 0.0))


## How fast they go round.
func pace() -> float:
	# More of them turn faster. Four is already too fast for the eye to follow.
	return (1.9 + 0.22 * float(mini(visible_count(), INNER))) * (EVOLVED_SPIN if evolved else 1.0)


## How far the one with this number has come into being, 0 to 1. Only the newest is still growing.
func grown(index: int) -> float:
	return clampf(_newest / 0.3, 0.0, 1.0) if away == false and index == visible_count() - 1 else 1.0


## The last `many` of them have just come out of a chest there.
func bring(many: int, from: Vector2) -> void:
	_gifts = mini(many, visible_count())
	_gift_age = 0.0
	gift_from = from


## How far the one with this number has flown from the chest to its place, 0 to 1. Until then it strikes nobody.
func arrived(index: int) -> float:
	var turn: int = index - (visible_count() - _gifts)
	if _gifts == 0 or turn < 0:
		return 1.0
	return clampf((_gift_age - ChestToss.LID - GIFT_APART * float(turn)) / GIFT_SECONDS, 0.0, 1.0)


func set_candidates(candidates: Array[Node2D]) -> void:
	_candidates = candidates


## Rebuild the cooldown table when orb count changes.
##
## **Orbs are not nodes.** Used to spawn an `Area2D` per orb and call
## `get_overlapping_bodies()` every physics frame. Eight orbs meant eight
## queries, while physics kept pairing them with forty spirits. Orbs only need
## to draw; hits are asked once when they fire.
func _rebuild() -> void:
	# Those that stay remember whom they have just struck: one more or one less must not strike again at once.
	while _cooldowns.size() > visible_count():
		_cooldowns.pop_back()
	while _cooldowns.size() < visible_count():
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
	_gift_age += delta
	if _gifts > 0 and arrived(visible_count() - 1) >= 1.0:
		_gifts = 0
	if visible_count() > 0:
		var outer: int = visible_count() - INNER
		_apart = lerpf(_apart, TAU / float(mini(visible_count(), INNER)), minf(delta * 7.0, 1.0))
		_apart_outer = lerpf(_apart_outer, TAU / float(maxi(outer, 1)), minf(delta * 7.0, 1.0))
	# Skip a 30Hz physics tick and a 300px/s charging spirit tunnels between
	# two samples. This is at most 40×14 distance checks instead of a physics
	# server query, so check every tick.
	_rest = maxf(_rest - delta, 0.0)
	_probe_hits()
	for index in range(shards.size() - 1, -1, -1):
		shards[index].age += delta
		shards[index].at += shards[index].way * SHARD_SPEED * delta
		if shards[index].age >= SHARD_LIFE:
			shards.remove_at(index)


## Whether a saved piece is used up when somebody runs into it. As soon as there are enough for the
## finisher those are kept, and only what is gathered on top is used up: ready stays ready.
func spends() -> bool:
	return forged > 0 and forged != Finisher.READY and not away and _rest <= 0.0


## The piece with this number, or the nearest of the outer circle while there is one, is gone. The rest go
## on from where they are and only then close up.
func _use_up(index: int, body: Node2D) -> void:
	_rest = BUMP_REST
	var centre: Vector2 = Impact.body_centre(body)
	var leaves: int = index
	if visible_count() > INNER and index < INNER:
		for other in range(INNER, visible_count()):
			if leaves < INNER or (global_position + spot(other)).distance_squared_to(centre) \
					< (global_position + spot(leaves)).distance_squared_to(centre):
				leaves = other
	var shard := Shard.new()
	shard.at = global_position + spot(leaves)
	shard.way = global_position.direction_to(centre)
	shards.append(shard)
	if leaves >= INNER:
		_shift_outer = fposmod(_shift_outer + _apart_outer * float(leaves - INNER + 1), TAU)
	else:
		_shift = fposmod(_shift + _apart * float(leaves + 1), TAU)
	bumped.emit(body, shard.at)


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
		if not is_instance_valid(body) or not Impact.can_hurt(body):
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
			if arrived(i) < 1.0:
				continue
			var at: Vector2 = orbs[i]
			if at.distance_squared_to(center) <= contact * contact:
				if spends():
					_use_up(i, body)
					return
				_strike(i, body, at, now)


func _strike(orb: int, spirit: Object, at: Vector2, now: float) -> void:
	if spirit == null or not spirit.has_method("take_damage"):
		return
	if not Impact.can_hurt(spirit):
		return
	if orb >= _cooldowns.size():
		return
	var cooldown: Dictionary = _cooldowns[orb]
	var id: int = spirit.get_instance_id()
	if float(cooldown.get(id, 0.0)) > now:
		return
	cooldown[id] = now + REHIT_DELAY
	Impact.strike(spirit, damage, at, Impact.Weight.LIGHT)
