class_name SpiritSolo
extends RefCounted

## One spirit steps out of the crowd, takes a breath and plays a whole pattern of bullets.
##
## Chasing spirits alone ask only for running away. A solo asks for the other thing: find the gaps,
## go in through them and strike the player of the tune, because when it falls all its bullets go
## out. The arena says who and when (`due`); this says what is played, and `Spirit` stands still for it.

enum Tune {
	RIPPLE,   ## rings one inside the other, each turned by half a gap
	WHIRL,    ## arms that turn: walk round with them
	CURTAIN,  ## a wide fan with one door in it, and the door moves
	ROCKETS,  ## missiles that turn after the hero
}

const BREATH: float = 0.85
## Seconds each tune lasts after the breath.
const LENGTH: Array[float] = [2.4, 3.0, 2.7, 1.7]
const RANGE: float = 330.0
## Between two solos at the start and at the thickest of the night, in seconds.
const GAP_FIRST: float = 8.0
const GAP_LEAST: float = 4.5
## The first solo of a journey waits until the hands have learned to walk.
const FIRST_AT: float = 15.0

var tune: Tune = Tune.RIPPLE
var cycle: int = 1
var age: float = 0.0

var _next: float = 0.0
var _played: int = 0
var _owner_id: int = 0
var _angle: float = 0.0


func _init(what: Tune, night: int, owner_id: int) -> void:
	tune = what
	cycle = maxi(night, 1)
	_owner_id = owner_id
	_angle = randf() * TAU


## Which tunes a night knows. The first one only ripples and whirls.
static func pick(night: int) -> Tune:
	if night <= 1:
		return [Tune.RIPPLE, Tune.WHIRL, Tune.ROCKETS].pick_random()
	return [Tune.RIPPLE, Tune.WHIRL, Tune.CURTAIN, Tune.ROCKETS].pick_random()


static func gap(night: int) -> float:
	return maxf(GAP_FIRST - 0.5 * float(maxi(night, 1) - 1), GAP_LEAST)


## A little faster every cycle, and never past what a hero can walk away from.
static func pace(night: int) -> float:
	return minf(74.0 + 2.5 * float(maxi(night, 1) - 1), 96.0)


## How far the breath has come, 0 to 1. At 1 it plays.
func breath() -> float:
	return clampf(age / BREATH, 0.0, 1.0)


func is_over() -> bool:
	return age >= BREATH + LENGTH[tune]


## Colour of a tune, for the breath on the floor and for its bullets.
func tint() -> int:
	match tune:
		Tune.RIPPLE:
			return BulletField.Tint.MAGENTA
		Tune.WHIRL:
			return BulletField.Tint.BERRY
		Tune.CURTAIN:
			return BulletField.Tint.ROSE
		_:
			return BulletField.Tint.PINK


## How many more a later night plays.
func _more(every: int, most: int) -> int:
	return mini((cycle - 1) / every, most)


func tick(delta: float, origin: Vector2, aim: float, field: BulletField) -> void:
	age += delta
	if age < BREATH or is_over():
		return
	_next -= delta
	while _next <= 0.0:
		_play(origin, aim, field)


func _play(origin: Vector2, aim: float, field: BulletField) -> void:
	var speed: float = pace(cycle)
	match tune:
		Tune.RIPPLE:
			var count: int = 11 + _more(2, 5)
			field.ring(origin, count, _angle + PI / float(count) * float(_played % 2), speed * 0.9,
				tint(), RANGE, 0.0, BulletField.Source.SOLO, _owner_id)
			_next += 0.72
		Tune.WHIRL:
			var arms: int = 3 + _more(3, 2)
			for arm in arms:
				field.spawn(origin, _angle + TAU * float(arm) / float(arms), speed, tint(), RANGE,
					0.0, 0.0, 0.0, BulletField.Source.SOLO, _owner_id)
			_angle += 0.3
			_next += 0.17
		Tune.CURTAIN:
			# Eleven lanes, of which two beside each other stay open: that is the door.
			var lanes: int = 11
			var door: int = 3 + (_played * 3 + int(_angle * 10.0)) % 5
			for lane in lanes:
				if lane == door or lane == door + 1:
					continue
				field.spawn(origin, aim + (float(lane) / float(lanes - 1) - 0.5) * 2.0, speed, tint(),
					RANGE, 0.0, 0.0, 0.0, BulletField.Source.SOLO, _owner_id)
			_next += 0.85 - 0.05 * float(_more(3, 4))
		Tune.ROCKETS:
			var side: float = 1.0 if _played % 2 == 0 else -1.0
			field.send_missile(origin, aim + side * 1.0, 1.0 + 0.02 * float(mini(cycle - 1, 8)), _owner_id)
			_next += 0.8 if cycle < 3 else 0.55 if cycle < 7 else 0.42
	_played += 1
