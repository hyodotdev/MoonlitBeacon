class_name ChestToss
extends Node2D

## Something that comes out of a chest: it flies up in a bow, falls beside it and hops once.
##
## Hang it on the pick-up before that enters the tree. The pick-up stands where it will lie and is moved
## by steps, so whatever else shifts it on the way (a gate) is not undone. It cannot be taken in the air.
## Its shadow stays on the ground.

const FLIGHT: float = 0.46
const HOP: float = 0.2
## The rim of the chest over the spot it stands on, and how far above the straight way the bow goes.
const RIM: float = 20.0
const BOW: float = 30.0
const HOP_HEIGHT: float = 6.0
## The lid has to be out of the way first.
const LID: float = 0.1

var from: Vector2 = Vector2.ZERO
var to: Vector2 = Vector2.ZERO
var wait: float = LID

var _age: float = 0.0
var _moved: Vector2 = Vector2.ZERO
var _up: float = 0.0


static func throw(what: Node2D, out_of: Vector2, later: float = 0.0) -> void:
	var toss := ChestToss.new()
	toss.from = out_of
	toss.to = what.position
	toss.wait = LID + later
	what.add_child(toss)


## Whether this pick-up is still on its way.
static func is_flying(what: Node) -> bool:
	for child in what.get_children():
		if child is ChestToss and not child.is_queued_for_deletion():
			return true
	return false


## Where it is over the ground and how high, so many seconds after it left.
static func way(out_of: Vector2, lands: Vector2, age: float) -> Vector3:
	if age >= FLIGHT:
		var part: float = clampf((age - FLIGHT) / HOP, 0.0, 1.0)
		return Vector3(lands.x, lands.y, HOP_HEIGHT * 4.0 * part * (1.0 - part))
	var over: float = clampf(age / FLIGHT, 0.0, 1.0)
	var ground: Vector2 = out_of.lerp(lands, over)
	return Vector3(ground.x, ground.y, RIM * (1.0 - over) + BOW * 4.0 * over * (1.0 - over))


func _ready() -> void:
	show_behind_parent = true
	# After the pick-up's own `_ready()`, which turns these on.
	_hold.call_deferred(true)
	_place()


func _process(delta: float) -> void:
	_age += delta
	_place()
	if _age >= wait + FLIGHT + HOP:
		_hold(false)
		queue_free()


func _place() -> void:
	var what: Node2D = get_parent() as Node2D
	var age: float = _age - wait
	what.visible = age >= 0.0
	var now: Vector3 = way(from, to, maxf(age, 0.0))
	_up = now.z
	var off: Vector2 = Vector2(now.x, now.y - now.z) - to
	what.position += off - _moved
	# It would not have fitted into the box at its full size.
	what.scale = Vector2.ONE * lerpf(0.45, 1.0, clampf(age / FLIGHT * 2.5, 0.0, 1.0))
	_moved = off
	queue_redraw()


func _hold(still: bool) -> void:
	var what: Node2D = get_parent() as Node2D
	if what == null or what.is_queued_for_deletion():
		return
	what.set_physics_process(not still)
	if what is Area2D:
		what.set_deferred("monitoring", not still)
	if not still and what.has_method("landed"):
		what.call("landed")


func _draw() -> void:
	draw_set_transform(Vector2(0.0, _up + 7.0), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 8.0 - 0.06 * _up, Color(0.05, 0.05, 0.14, 0.34 - 0.003 * _up))
