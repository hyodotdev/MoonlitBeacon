class_name MoonEmber
extends Node2D

## Moon ember left when a spirit scatters.
##
## It pops like loot for a moment. Then whoever touches it has it, and it leans toward a hero nearby.
## Distant embers must not later magnet across the screen.

signal collected(charge: float, at: Vector2)

## The pop is seen before the ember can be taken.
const POP_SECONDS: float = 0.2
const NEAR_SEEK_DELAY: float = 0.5
## About a hero's width. It will not auto-pull from across the field.
const SEEK_RADIUS: float = 30.0

const TOSS_SPEED_MIN: float = 38.0
const TOSS_SPEED_MAX: float = 62.0
const TOSS_FRICTION: float = 92.0
const MAGNET_ACCELERATION: float = 560.0
const MAGNET_SPEED: float = 260.0
const REDRAW_INTERVAL: float = 1.0 / 10.0
const UPDATE_INTERVAL: float = 1.0 / 15.0

## Half as tall as the hero. At two thirds of this people did not see that there was something to take.
const FLAME: Vector2 = Vector2(14.0, 23.0)
## The flame with its white edge, as `_draw()` lays it down.
const DRAWN: Rect2 = Rect2(-9.0, -18.0, 18.0, 27.0)
## It lies in a pool of its own light, and hops now and then so the eye finds it.
const GLOW: Color = Color(0.4, 0.8, 1.0, 0.5)
const GLOW_GOLD: Color = Color(1.0, 0.78, 0.36, 0.55)
const HOP_EVERY: float = 1.7
const HOP: float = 5.0
const HOP_SECONDS: float = 0.34

var charge: float = 1.0
var target: Node2D = null
var elite: bool = false:
	set(value):
		elite = value
		if is_inside_tree():
			queue_redraw()

var _age: float = 0.0
var _velocity: Vector2 = Vector2.ZERO
var _floating_position: Vector2 = Vector2.ZERO
var _taken: bool = false
var _redraw_left: float = 0.0
var _update_left: float = 0.0
var _update_elapsed: float = 0.0
## Where the hero stood at the last look, seen from here.
var _hero_was: Vector2 = Vector2.INF


func _ready() -> void:
	z_index = 4
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_to_group("moon_embers")
	_floating_position = global_position
	_redraw_left = randf() * REDRAW_INTERVAL
	_update_left = randf() * UPDATE_INTERVAL
	_velocity = Vector2.RIGHT.rotated(randf() * TAU) \
		* randf_range(TOSS_SPEED_MIN, TOSS_SPEED_MAX)


func _physics_process(delta: float) -> void:
	if _taken:
		return
	_update_left -= delta
	_update_elapsed += delta
	# Moving can wait for the next look, being touched cannot.
	if _is_touched():
		_collect()
		return
	if _update_left > 0.0:
		return
	while _update_left <= 0.0:
		_update_left += UPDATE_INTERVAL
	var step: float = _update_elapsed
	_update_elapsed = 0.0

	_age += step
	var seeking: bool = false
	var offset: Vector2 = Vector2.ZERO
	var offset_sq: float = 0.0
	if target != null and is_instance_valid(target) and target.is_inside_tree():
		offset = target.global_position + PickupMagnet.BODY_MIDDLE - _floating_position
		offset_sq = offset.length_squared()
		seeking = _age >= NEAR_SEEK_DELAY and PickupMagnet.gap(
			_floating_position, target.global_position) <= SEEK_RADIUS * PickupMagnet.scale

	if seeking:
		var distance: float = sqrt(offset_sq)
		var toward: Vector2 = offset / distance
		_velocity = _velocity.move_toward(
			toward * MAGNET_SPEED, MAGNET_ACCELERATION * step)
	else:
		_velocity = _velocity.move_toward(Vector2.ZERO, TOSS_FRICTION * step)

	var travel: Vector2 = _velocity * step
	if seeking and travel.length_squared() >= offset_sq:
		_floating_position = target.global_position + PickupMagnet.BODY_MIDDLE
		global_position = _floating_position.round()
		_collect()
		return

	_floating_position += travel
	# Snap to integer pixels so nearest-neighbor scale does not jitter the diamond edges.
	global_position = _floating_position.round()
	_redraw_left -= step
	if _redraw_left <= 0.0:
		while _redraw_left <= 0.0:
			_redraw_left += REDRAW_INTERVAL
		queue_redraw()


## It has come down beside the chest it flew out of (`ChestToss`) and lies still.
func landed() -> void:
	_floating_position = global_position
	_velocity = Vector2.ZERO
	_hero_was = Vector2.INF
	_age = maxf(_age, POP_SECONDS)


func _is_touched() -> bool:
	if target == null or not is_instance_valid(target) or not target.is_inside_tree():
		return false
	var hero: Vector2 = target.global_position - _floating_position
	var was: Vector2 = _hero_was if _hero_was.is_finite() else hero
	_hero_was = hero
	return _age + _update_elapsed >= POP_SECONDS and PickupMagnet.touches(
		Rect2(DRAWN.position * _large(), DRAWN.size * _large()), was, hero)


func _large() -> float:
	return 1.3 if elite else 1.0


## Another ember falls into this one: worth more, and golden from the worth of a golden one on.
func feed(more: float, golden_from: float) -> bool:
	if _taken:
		return false
	charge += more
	elite = elite or charge >= golden_from
	return true


## Emit the collect signal first, then puff out and vanish.
func _collect() -> void:
	if _taken:
		return
	_taken = true
	set_physics_process(false)
	set_physics_interpolation_mode(Node.PHYSICS_INTERPOLATION_MODE_OFF)
	remove_from_group("moon_embers")
	collected.emit(charge, global_position)

	var pop: Tween = create_tween()
	pop.set_parallel(true)
	# It leaves for the pot in the corner. Growing as it faded, it covered the whole hero.
	pop.tween_property(self, "scale", Vector2(0.3, 0.3), 0.1)
	pop.tween_property(self, "modulate:a", 0.0, 0.1)
	pop.chain().tween_callback(queue_free)


## On a terrain crossing, settle uneaten embers into the gauge.
func drain_for_transition() -> float:
	if _taken:
		return 0.0
	_taken = true
	set_physics_process(false)
	remove_from_group("moon_embers")
	var amount: float = charge
	queue_free()
	return amount


## A little flame that licks from side to side, cut out of paper like the fire in the pot it goes to.
##
## The spirits are soft blue flames themselves, so a painted one on the ground was taken for another of
## them. The white edge and the ink line say that this is a thing to pick up.
func _draw() -> void:
	var beat: float = sin(_age * (8.0 if elite else 6.0))
	var now: float = fposmod(_age, HOP_EVERY) / HOP_SECONDS
	var foot := Vector2(0.0, 7.0 - (HOP * sin(now * PI) if now < 1.0 else 0.0))
	var size: Vector2 = FLAME * _large()
	MoonLight.glow(self, Vector2(0.0, 3.0), 18.0 + 1.5 * beat, GLOW_GOLD if elite else GLOW)
	var to: RID = get_canvas_item()
	var lick: int = int(_age * 7.0) + int(get_instance_id() % 6)
	Cutout.flame(to, foot + Vector2(0.0, 2.6), size.y + 6.4, size.x + 6.8, lick, Paper.PULP, Paper.PULP)
	Cutout.flame(to, foot + Vector2(0.0, 1.2), size.y + 3.0, size.x + 3.2, lick, Paper.INK, Paper.INK)
	Cutout.flame(to, foot, size.y, size.x, lick, Paper.OCHRE if elite else Cutout.MOONFIRE_OUT,
		Paper.PULP if elite else Cutout.MOONFIRE_IN)
