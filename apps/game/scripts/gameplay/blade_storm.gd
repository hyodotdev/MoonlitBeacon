class_name BladeStorm
extends Node2D

## A finisher going off.
##
## Everything that circled the hero rises over their head, hangs there for a breath, and is thrown.
## How it comes down belongs to the hero: swords rain, fans sweep round and come back, lanterns are
## lobbed, shields push the whole crowd away, black moons swallow it, stars fall from the sky. None of
## it comes back: what was thrown is spent.
##
## The rules stay on the flat floor. Each piece has a place there and a height over it, and only a
## piece that lands or sweeps by hurts anybody. The 3D view (`StageShots.follow_storm`) shows them.

const GROUP: StringName = &"blade_storms"

## Something of it came down hard. `heavy` for the one blow of a push or a gulp.
signal struck(at: Vector2, heavy: bool)

enum Way { FALL, SWEEP, PUSH, WELL }

## Rising, and hanging over the head. The night holds its breath as long.
const RISE: float = 0.34
const HANG: float = 0.2
const CROWN_UP: float = 78.0
## A thrown piece stands in the ground this long before it is gone.
const STAND: float = 0.5
const REACH: float = 310.0
## The sky over a great blow glides from the hero to where it falls, in so many seconds.
const GLIDE: float = 0.4
## The one great piece that ends a rain with `last` takes this long to come down, and hits so many
## times as hard as one of the others. The light of a great blow is seen this long after it.
const LAST_FALL: float = 0.5
const AFTERGLOW: float = 0.4
## However many fall, the last of them starts no later than this after the first.
const FALL_SPAN: float = 1.25
## So many hang side by side over the head; the others make a second row above them.
const ROW: int = 7

## `each`: how many fall for every piece. `step`: seconds between two. `flight`: seconds in the air.
## `apex`: how high the way there bends; `sky`: falls from this high over the mark instead.
## `reach`: how near somebody must be for it to hit them, straight above and below too; `REACH` where it is not said.
## `radius`, `damage`: of one landing, sweep or push, the damage in the measure of a skill.
## `show`: how grand it looks, in the order of what the heroes cost (`StageShots.follow_storm`,
## `FinisherCut`). It is for the eye alone: nobody hits harder for being dearer.
const STYLES: Dictionary = {
	Hero.AttackProfile.WARDEN: {"way": Way.FALL, "each": 2, "step": 0.075, "flight": 0.3, "apex": 0.0,
		"sky": 190.0, "radius": 34.0, "damage": 4.5, "show": 0, "name": "FINISHER_WARDEN"},
	Hero.AttackProfile.DANCER: {"way": Way.SWEEP, "span": 1.7, "far": 142.0, "reach": 118.0, "turns": 2.6,
		"radius": 17.0, "damage": 2.4, "show": 1, "name": "FINISHER_DANCER"},
	Hero.AttackProfile.KEEPER: {"way": Way.FALL, "each": 1, "step": 0.13, "flight": 0.62, "apex": 96.0,
		"sky": 0.0, "radius": 52.0, "damage": 6.5, "show": 2, "name": "FINISHER_KEEPER"},
	Hero.AttackProfile.KNIGHT: {"way": Way.PUSH, "span": 0.62, "far": 172.0, "reach": 132.0,
		"radius": 16.0, "damage": 9.0, "show": 3, "name": "FINISHER_KNIGHT"},
	Hero.AttackProfile.ECLIPSE: {"way": Way.WELL, "span": 1.15, "far": 128.0, "reach": 248.0,
		"radius": 112.0, "damage": 11.0, "show": 4, "name": "FINISHER_ECLIPSE"},
	Hero.AttackProfile.SAGE: {"way": Way.FALL, "each": 3, "step": 0.055, "flight": 0.42, "apex": 0.0,
		"sky": 260.0, "radius": 32.0, "damage": 2.7, "last": 3.0, "last_radius": 92.0, "show": 5, "name": "FINISHER_SAGE"},
}

class Piece:
	var at: Vector2 = Vector2.ZERO
	var up: float = Flight.HEIGHT
	## Which way it looks, and how far its point is turned to the floor: a quarter is straight down.
	var way: Vector2 = Vector2.DOWN
	var dive: float = 0.0
	var size: float = 1.0
	var there: float = 1.0
	var roll: float = 0.0
	var angle: float = 0.0
	var from: Vector2 = Vector2.ZERO
	var from_up: float = 0.0
	var to: Vector2 = Vector2.ZERO
	var target: Node2D = null
	var begins: float = 0.0
	var landed: float = -1.0

var pieces: Array[Piece] = []
var style: Dictionary = {}
var tone: Color = Color.WHITE
var age: float = 0.0
var hits: int = 0

var _hero: Node2D = null
var _spirits: Array[Node2D] = []
var _field: BulletField = null
var _damage: int = 1
var _middle: Vector2 = Vector2.ZERO
## Where the hero stood when the pieces were let go.
var _crown: Vector2 = Vector2.ZERO
var _ends: float = 0.0
var _struck: Dictionary = {}
var _reached: float = 0.0
var _burst: bool = false
## When the last great blow lands; never, for most.
var _last: float = INF


## How much harder one blow is for what was saved up. Where every piece comes down by itself, more
## of them are the greater blow already.
static func force_of(profile: int, saved: int) -> float:
	if int(STYLES[profile]["way"]) == Way.FALL:
		return 1.0
	return 0.5 + 0.5 * float(saved) / float(Finisher.READY)


static func reach_of(profile: int) -> float:
	return float(STYLES[profile].get("reach", REACH))


static func name_of(profile: int) -> String:
	return STYLES[profile]["name"]


## `places` are where the pieces circled, from the middle of the hero; `damage` is that of one landing.
static func throw(parent: Node, hero: Node2D, profile: int, places: PackedVector2Array, damage: int,
		spirits: Array[Node2D], field: BulletField, colour: Color) -> BladeStorm:
	var storm := BladeStorm.new()
	storm.style = STYLES[profile]
	storm.tone = colour
	storm._hero = hero
	storm._spirits = spirits
	storm._field = field
	storm._damage = damage
	storm._middle = hero.global_position
	for place: Vector2 in places:
		var piece := Piece.new()
		piece.from = place
		piece.at = hero.global_position + place
		piece.angle = place.angle()
		storm.pieces.append(piece)
	parent.add_child(storm)
	return storm


func _ready() -> void:
	add_to_group(GROUP)


func show_rank() -> int:
	return int(style["show"])


## The great blow at the end is still to come.
func still_dark() -> bool:
	return not _burst


## Over whom the sky of a great blow stands: the hero, then where it falls.
func heart() -> Vector2:
	if is_rising() and is_instance_valid(_hero):
		return _hero.global_position
	return _crown.lerp(_middle, smoothstep(0.0, 1.0, (age - RISE - HANG) / GLIDE))


## The fans go where the hero goes.
func heart_of_sweep() -> Vector2:
	return _hero.global_position if is_instance_valid(_hero) else _middle


## How far a sweep, a push or a well has come, 0 to 1.
func course() -> float:
	return clampf((age - RISE - HANG) / float(style.get("span", 1.0)), 0.0, 1.0)


## How far the last great piece has come down: below 0 not yet, from 1 on it lies there.
func last_fallen() -> float:
	return (age - _last) / LAST_FALL + 1.0


## Seconds since a gulp shut, or below 0.
func shut_for() -> float:
	return age - RISE - HANG - float(style["span"]) if _burst and style.has("span") else -1.0


## Rising and hanging; nothing has been thrown yet.
func is_rising() -> bool:
	return age < RISE + HANG


func _process(delta: float) -> void:
	if _hero == null or not is_instance_valid(_hero):
		queue_free()
		return
	var before: bool = is_rising()
	age += delta
	if is_rising():
		_rise()
		return
	if before:
		_let_go()
		if int(style["way"]) == Way.PUSH:
			struck.emit(_middle, true)
	match int(style["way"]):
		Way.FALL:
			_fall()
		Way.SWEEP:
			_sweep(delta)
		Way.PUSH:
			_push()
		Way.WELL:
			_swallow(delta)
	if age >= _ends:
		queue_free()


## Up from the circle into a crown over the head, points up.
func _rise() -> void:
	var share: float = clampf(age / RISE, 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - share, 3.0)
	for index in pieces.size():
		var piece: Piece = pieces[index]
		var row: int = index / ROW
		var many: float = float(maxi(mini(pieces.size() - row * ROW, ROW) - 1, 1))
		var side: float = float(index % ROW) / many * 2.0 - 1.0
		var crown := Vector2(side * (56.0 + 16.0 * float(row)), 0.0)
		piece.at = _hero.global_position + piece.from.lerp(crown, eased)
		piece.up = lerpf(Flight.HEIGHT, CROWN_UP + 24.0 * float(row) - 16.0 * side * side, eased)
		piece.way = piece.from.normalized().lerp(Vector2.DOWN, eased)
		piece.dive = -PI * 0.5 * eased
		piece.roll = side * 0.5 * eased
		piece.size = 1.0 + 0.45 * eased


func _let_go() -> void:
	_middle = _hero.global_position
	_crown = _middle
	var begins: float = RISE + HANG
	match int(style["way"]):
		Way.FALL:
			_aim_falls(begins)
		Way.SWEEP, Way.PUSH:
			_ends = begins + float(style["span"])
		Way.WELL:
			_middle = _thickest()
			_ends = begins + float(style["span"]) + AFTERGLOW
			for piece: Piece in pieces:
				piece.from = piece.at
				piece.from_up = piece.up


## Who is to be hit: everybody near once before anybody twice, and a guardian more often than the rest.
func _aim_falls(begins: float) -> void:
	var near: Array[Node2D] = _near(_hero.global_position, REACH)
	near.shuffle()
	var crown: Array[Piece] = pieces
	pieces = []
	var step: float = minf(style["step"], FALL_SPAN / float(crown.size() * int(style["each"])))
	for round_of in int(style["each"]):
		for index in crown.size():
			var piece := Piece.new()
			var hung: Piece = crown[index]
			piece.from = hung.at
			piece.at = hung.at
			piece.up = hung.up
			piece.from_up = hung.up
			piece.dive = hung.dive
			piece.roll = hung.roll
			piece.size = hung.size
			piece.there = 1.0 if round_of == 0 else 0.0
			var number: int = pieces.size()
			piece.begins = begins + step * float(number)
			if near.is_empty():
				piece.to = _middle + Vector2.from_angle(TAU * float(number) / 6.0) * 74.0
			else:
				piece.target = near[number % near.size()]
				# The second to one body lands beside it, so that a crowd is covered and not one spot.
				piece.to = _on_floor(piece.target) + (Vector2.ZERO if number < near.size()
					else Vector2.from_angle(randf() * TAU) * randf_range(8.0, 26.0))
			pieces.append(piece)
	_ends = begins + step * float(pieces.size()) + float(style["flight"]) + STAND
	if style.has("last"):
		_middle = _thickest()
		_last = _ends - STAND + 0.12
		_ends = _last + AFTERGLOW


func _fall() -> void:
	var flight: float = style["flight"]
	var sky: float = style["sky"]
	if age >= _last and not _burst:
		_burst = true
		_shut(float(style["last_radius"]), maxi(roundi(float(_damage) * float(style["last"])), 1))
	for piece: Piece in pieces:
		if piece.landed >= 0.0:
			var gone: float = (age - piece.landed) / STAND
			piece.there = clampf((1.0 - gone) * 2.0, 0.0, 1.0)
			continue
		var share: float = (age - piece.begins) / flight
		if share < 0.0:
			# Still in the crown, which goes where the hero goes.
			piece.at = _hero.global_position + piece.from - _crown
			continue
		piece.there = 1.0
		if share < 0.6 and piece.target != null and is_instance_valid(piece.target) \
				and int(style["each"]) == 1:
			piece.to = _on_floor(piece.target)
		if sky > 0.0:
			# Straight down out of the sky, a little slanted, faster and faster.
			var drop: float = 1.0 - clampf(share, 0.0, 1.0) * clampf(share, 0.0, 1.0)
			piece.at = piece.to + Vector2(34.0, 0.0) * drop
			piece.up = 8.0 + sky * drop
			piece.dive = PI * 0.5
			piece.way = Vector2.DOWN
			piece.roll = -0.2
		else:
			var along: float = clampf(share, 0.0, 1.0)
			piece.at = piece.from.lerp(piece.to, along)
			piece.up = lerpf(piece.from_up, 6.0, along) + 4.0 * float(style["apex"]) * along * (1.0 - along) * 0.5
			piece.dive = 0.0
			piece.roll = along * 5.0
		if share >= 1.0:
			piece.landed = age
			piece.up = 8.0
			_land(piece.to, float(style["radius"]))


func _land(at: Vector2, radius: float) -> void:
	struck.emit(at, false)
	for spirit: Node2D in _near(at, radius + 40.0):
		var off: Vector2 = _on_floor(spirit) - at
		off.y /= GroundBurst.SQUASH
		if off.length() <= radius + Impact.body_radius(spirit):
			_blow(spirit, at, Impact.Weight.SOLID)
	_clear_bullets(at, radius)
	GroundBurst.call_off_near(get_tree(), at, radius)
	get_tree().call_group(KillSparks.GROUP, "ring", at, radius, tone, 0.32, 5.0)
	get_tree().call_group(KillSparks.GROUP, "puff", at)


## Fans: out, round, and back, through whoever is there and whatever is in the air.
func _sweep(delta: float) -> void:
	var share: float = clampf((age - RISE - HANG) / float(style["span"]), 0.0, 1.0)
	var out: float = 30.0 + float(style["far"]) * sin(PI * share)
	var turned: float = TAU * float(style["turns"]) * share
	for index in pieces.size():
		var piece: Piece = pieces[index]
		var angle: float = turned + TAU * float(index) / float(pieces.size())
		piece.at = _hero.global_position + Vector2(cos(angle), sin(angle) * MoonRing.SLANT) * out
		piece.up = move_toward(piece.up, Flight.HEIGHT, delta * 420.0)
		piece.dive = 0.0
		piece.way = Vector2.from_angle(angle)
		piece.roll = age * 17.0
		piece.size = 1.45
		piece.there = clampf((1.0 - share) * 8.0, 0.0, 1.0)
	var reach: float = float(style["radius"])
	for spirit: Node2D in _near(_hero.global_position, float(style["far"]) + 70.0):
		var body: Vector2 = Impact.body_centre(spirit)
		for index in pieces.size():
			if pieces[index].at.distance_to(body) <= reach + Impact.body_radius(spirit):
				var key: int = spirit.get_instance_id()
				if age - float(_struck.get(key, -1.0)) >= 0.2:
					_struck[key] = age
					_blow(spirit, pieces[index].at, Impact.Weight.SOLID)
				break
	if _field != null and is_instance_valid(_field):
		_field.cut_down(func(at: Vector2) -> bool:
			for piece: Piece in pieces:
				if piece.at.distance_squared_to(at) < 484.0:
					return true
			return false, 12)


## Shields: one wall that runs outwards and takes everything along.
func _push() -> void:
	var share: float = clampf((age - RISE - HANG) / float(style["span"]), 0.0, 1.0)
	var out: float = lerpf(24.0, float(style["far"]), 1.0 - pow(1.0 - share, 2.0))
	for index in pieces.size():
		var piece: Piece = pieces[index]
		var way: Vector2 = Vector2.from_angle(TAU * float(index) / float(pieces.size()) + 0.3)
		piece.at = _middle + Vector2(way.x, way.y * GroundBurst.SQUASH) * out
		piece.up = lerpf(CROWN_UP * 0.6, Flight.HEIGHT, minf(share * 4.0, 1.0))
		piece.way = way
		piece.dive = 0.0
		piece.roll = 0.0
		piece.size = 1.5 + 0.9 * share
		piece.there = clampf((1.0 - share) * 4.0, 0.0, 1.0)
	for spirit: Node2D in _near(_middle, out + 30.0):
		if _struck.has(spirit.get_instance_id()):
			continue
		var off: Vector2 = _on_floor(spirit) - _middle
		off.y /= GroundBurst.SQUASH
		# A guardian is met at the edge of its body, not at its feet.
		var inside: float = spirit.global_position.distance_to(_middle) - Impact.apart(spirit, _middle)
		if off.length() - inside <= out + float(style["radius"]):
			_struck[spirit.get_instance_id()] = age
			_blow(spirit, _middle, Impact.Weight.HEAVY)
	_clear_bullets(_middle, out)
	GroundBurst.call_off_near(get_tree(), _middle, out)
	if out - _reached > 42.0:
		_reached = out
		get_tree().call_group(KillSparks.GROUP, "ring", _middle, out, tone, 0.3, 7.0)


## Black moons: they gather where the crowd is thickest, drag it in, and shut.
func _swallow(delta: float) -> void:
	var share: float = clampf((age - RISE - HANG) / float(style["span"]), 0.0, 1.0)
	var arrive: float = clampf(share / 0.3, 0.0, 1.0)
	var out: float = 58.0 * (1.0 - pow(maxf(share - 0.3, 0.0) / 0.7, 2.0))
	for index in pieces.size():
		var piece: Piece = pieces[index]
		var angle: float = age * 7.5 + TAU * float(index) / float(pieces.size())
		var round_it: Vector2 = _middle + Vector2(cos(angle), sin(angle) * MoonRing.SLANT) * out
		piece.at = piece.from.lerp(round_it, arrive)
		piece.up = lerpf(piece.from_up, Flight.HEIGHT, arrive) + 60.0 * arrive * (1.0 - arrive)
		piece.dive = 0.0
		piece.way = Vector2.DOWN
		piece.size = 1.45 + 0.6 * share
		piece.there = 0.0 if _burst else 1.0
	if share < 1.0:
		if arrive >= 1.0:
			for spirit: Node2D in _near(_middle, float(style["far"])):
				if spirit.has_method(&"drag"):
					spirit.call(&"drag", _middle, 135.0 * delta)
		_clear_bullets(_middle, 58.0 * arrive)
		return
	if _burst:
		return
	_burst = true
	_shut(float(style["radius"]), _damage)


## One great blow in the middle.
func _shut(radius: float, damage: int) -> void:
	struck.emit(_middle, true)
	for spirit: Node2D in _near(_middle, radius):
		hits += 1
		Impact.strike(spirit, damage, _middle, Impact.Weight.HEAVY)
	_clear_bullets(_middle, radius)
	GroundBurst.call_off_near(get_tree(), _middle, radius)
	get_tree().call_group(KillSparks.GROUP, "ring", _middle, radius, tone, 0.5, 10.0)
	get_tree().call_group(KillSparks.GROUP, "ring", _middle, radius * 0.6, Color.WHITE, 0.36, 5.0)
	get_tree().call_group(KillSparks.GROUP, "burst", _middle, tone, true)


func _blow(spirit: Node2D, from: Vector2, weight: Impact.Weight) -> void:
	hits += 1
	Impact.strike(spirit, _damage, from, weight)


func _clear_bullets(at: Vector2, radius: float) -> void:
	if _field != null and is_instance_valid(_field):
		_field.dissolve_near(at, radius)


static func _on_floor(body: Node2D) -> Vector2:
	return body.global_position


func _near(at: Vector2, reach: float) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for body in _spirits:
		if is_instance_valid(body) and Impact.can_hurt(body) \
				and Impact.apart(body, at) <= reach:
			found.append(body)
	return found


## The spot with the most spirits round it.
func _thickest() -> Vector2:
	var best: Vector2 = _hero.global_position
	var most: int = 0
	var near: Array[Node2D] = _near(_hero.global_position, float(style.get("reach", REACH)))
	for body: Node2D in near:
		var many: int = 0
		for other: Node2D in near:
			if other.global_position.distance_squared_to(body.global_position) < 90.0 * 90.0:
				many += 1
		if many > most:
			most = many
			best = body.global_position
	return best
