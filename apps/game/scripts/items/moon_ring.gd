class_name MoonRing
extends Node2D

## Moonlight orbs that orbit the player.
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

## Time before one orb can hit the same spirit again.
## Without it, contact would hit every frame and instakill.
##
## **Each orb has its own timer.** The dictionary used to live on one
## `MoonRing` node, so eight orbs still hit a spirit once per 0.45s —
## `count` made the screen flashy and DPS did not move an inch. The only relic
## pick where nothing happened.
const REHIT_DELAY: float = 0.45

const RADIUS: float = 34.0
const ORB_SIZE: float = 5.0
## Past six the circles overlap, so extras do not look like more — they only
## add distance checks and draws. `count` itself is not reduced. Arena must
## be able to turn overflow stacks into damage.
const MAX_VISIBLE_ORBS: int = 6
const EVOLVED_RADIUS: float = 42.0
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
		count = maxi(value, 1)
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
			queue_redraw()

var _spin: float = 0.0
## Each orb has its own cooldown. See the `REHIT_DELAY` comment above.
var _cooldowns: Array[Dictionary] = []
var _candidates: Array[Node2D] = []



func _ready() -> void:
	z_index = 3
	texture_filter = TEXTURE_FILTER_LINEAR
	# The hero carries the night's tint; light does not.
	self_modulate = WeaponRig.PAINT_TINT
	_rebuild()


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
	return mini(count, MAX_VISIBLE_ORBS)


## Stacks not drawn. Arena can compensate this many as damage.
func overflow_count() -> int:
	return maxi(count - MAX_VISIBLE_ORBS, 0)


func orbit_radius() -> float:
	return EVOLVED_RADIUS if evolved else RADIUS


func orb_size() -> float:
	return EVOLVED_ORB_SIZE if evolved else ORB_SIZE


func _physics_process(delta: float) -> void:
	# More orbs spin faster. Four is already too fast for the eye to follow.
	var shown: int = visible_count()
	var evolution_speed: float = EVOLVED_SPIN if evolved else 1.0
	_spin += delta * (1.9 + 0.22 * float(shown)) * evolution_speed
	# Skip a 30Hz physics tick and a 300px/s charging spirit tunnels between
	# two samples. This is at most 40×6 distance checks instead of a physics
	# server query, so check every tick.
	_probe_hits()
	queue_redraw()


## Sweep once around the player and hit only spirits near a real orb.
## Compare the arena's existing 40-cap list directly to skip a physics-server
## round trip and result Dictionary alloc.
func _probe_hits() -> void:
	var shown: int = visible_count()
	var radius: float = orbit_radius()
	var step: float = TAU / float(shown)
	var now: float = float(Time.get_ticks_msec()) * 0.001
	var orbs: PackedVector2Array = PackedVector2Array()
	for i in shown:
		orbs.append(global_position \
			+ Vector2.RIGHT.rotated(_spin + step * float(i)) * radius)

	for body in _candidates:
		if not is_instance_valid(body) or not body.is_attackable():
			continue
		var center: Vector2 = Impact.body_centre(body)
		var contact: float = orb_size() + PROBE_PADDING \
			+ Impact.body_radius(body)
		# Orbs live only on radius `radius`. A spirit outside that band cannot
		# touch any orb, so skip up to six fine comparisons.
		var center_distance_sq: float = global_position.distance_squared_to(center)
		var inner: float = maxf(radius - contact, 0.0)
		var outer: float = radius + contact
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


## The orbs and the light they pull behind them.
##
## **The trail must remain or "orbiting" does not read** — dots alone look like blinking.
func _draw() -> void:
	var shown: int = visible_count()
	var radius: float = orbit_radius()
	var step: float = TAU / float(shown)
	var trail: Color = Color(0.86, 0.72, 1.0, 0.62) if evolved else Color(0.62, 0.82, 1.0, 0.5)
	# Two tails are enough to say which way it turns; six would close into a hoop.
	for i in mini(shown, 2):
		MoonLight.curl(self, Vector2.ZERO, radius,
			_spin + step * float(i * maxi(shown / 2, 1)), trail)
	var body: Color = Color(1.0, 0.9, 1.0) if evolved else Color.WHITE
	for i in shown:
		MoonLight.orb(self, Vector2.RIGHT.rotated(_spin + step * float(i)) * radius,
			orb_size() * 1.1, body)
