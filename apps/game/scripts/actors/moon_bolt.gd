extends Node2D

## Moonlight orb thrown by a shooting spirit.
##
## Flies straight and vanishes on a hit or leaving the map. No homing —
## **homing leaves no way to dodge, and what cannot be dodged is a penalty,
## not a threat.**

## Flight speed. Faster than the player (96), but still sidesteppable.
const SPEED: float = 132.0

## Self-despawn after this long so shots that leave the map do not live forever.
const LIFETIME: float = 5.0
## A bolt with a range fades over its last stretch and is gone: it is not there to hurt past where its warning was drawn.
const FADE_DISTANCE: float = 40.0
const PENDING_META: StringName = &"moonlit_pending_hostile_bolts"
## How much further out than a small bullet this one hits: it is larger. The whole way it moved is
## compared, so low-FPS tunneling is blocked too.
const LARGER: Vector2 = Vector2(3.0, 3.0)
## Structure hit radius fitted to the orb as it is drawn.
const TERRAIN_RADIUS: float = 8.0
const SPIN_SPEED: float = TAU / 1.2

@onready var _sprite: Sprite2D = $Sprite

var _direction: Vector2 = Vector2.RIGHT
var _left: float = LIFETIME
var _hit_handler: Callable = Callable()
var _reserved_slot: bool = false
var _target: Node2D = null
var _terrain_room: Room = null
var _speed_scale: float = 1.0
var _range_left: float = INF
var _brushed: bool = false


func _enter_tree() -> void:
	# On the fire frame it is not in the group yet because of `add_child.call_deferred()`.
	# Return the reservation counted through that gap the instant the node enters the tree.
	if not _reserved_slot:
		return
	var tree: SceneTree = get_tree()
	var pending: int = int(tree.get_meta(PENDING_META, 0))
	tree.set_meta(PENDING_META, maxi(pending - 1, 0))
	_reserved_slot = false


func _ready() -> void:
	add_to_group("hostile_projectiles")
	_sprite.position.y = -Flight.HEIGHT
	_sprite.visible = not Flight.staged


func heading() -> Vector2:
	return _direction


func pace() -> float:
	return SPEED * _speed_scale


## How much of it is still there, 0 to 1: it fades at the end of its range and when it bursts.
func shown() -> float:
	return _sprite.modulate.a * modulate.a


## Seconds since it was fired.
func age() -> float:
	return LIFETIME - _left


## The spirit sets direction as it fires.
func set_direction(direction: Vector2) -> void:
	_direction = direction.normalized()


func set_speed_scale(scale: float) -> void:
	_speed_scale = maxf(scale, 0.2)


## The furthest this bolt flies, in pixels. A guardian's volley is drawn only where it reaches; past it there is
## nothing to be hit by.
func set_range(pixels: float) -> void:
	_range_left = maxf(pixels, 1.0)


func set_target(target: Node2D) -> void:
	_target = target


## Hostile projectiles stop on structures so the player can choose cover.
##
## The player's moon wheels and missiles do not take this link, so they pierce
## structures. Attack upgrades stay satisfying; only enemy fire adds a terrain
## read.
func set_terrain_room(room: Room) -> void:
	_terrain_room = room


## Even if the firing spirit is gone first, the arena still handles the hit.
func set_hit_handler(handler: Callable) -> void:
	_hit_handler = handler


## Count toward the projectile cap even on the frame before it joins the tree.
func reserve_slot() -> void:
	_reserved_slot = true


func _physics_process(real_delta: float) -> void:
	var delta: float = real_delta * HostilePace.value
	var from: Vector2 = global_position
	var destination: Vector2 = from + _direction * SPEED * _speed_scale * delta
	var terrain_hit: Dictionary = {}
	if _terrain_room != null and is_instance_valid(_terrain_room):
		var local_from: Vector2 = _terrain_room.to_local(from)
		var local_destination: Vector2 = _terrain_room.to_local(destination)
		terrain_hit = _terrain_room.first_terrain_intersection(
			local_from, local_destination, TERRAIN_RADIUS)
		if not terrain_hit.is_empty():
			destination = _terrain_room.to_global(terrain_hit["at"])

	# Compare only the clipped segment to the structure against the player.
	# That blocks hitting a player behind cover first, while a hit in front of
	# the structure still registers.
	if _target != null and is_instance_valid(_target):
		var centre: Vector2 = _target.global_position
		if Flight.meets(from, destination, centre, Flight.HERO_REACH + LARGER):
			global_position = destination
			_on_player_hit()
			return
		if not _brushed and Flight.meets(from, destination, centre, Flight.HERO_REACH + LARGER + Flight.GRAZE):
			_brushed = true
			get_tree().call_group(BulletField.GROUP, "brush", destination)
	if not terrain_hit.is_empty():
		global_position = destination
		_burst()
		return
	global_position = destination
	_sprite.rotation += SPIN_SPEED * delta
	_left -= delta
	_range_left -= from.distance_to(destination)
	if _range_left < FADE_DISTANCE:
		_sprite.modulate.a = clampf(_range_left / FADE_DISTANCE, 0.0, 1.0)
	if _left <= 0.0 or _range_left <= 0.0:
		queue_free()


func _on_player_hit() -> void:
	if _hit_handler.is_valid():
		_hit_handler.call(global_position)
	_burst()


func _burst() -> void:
	set_physics_process(false)
	set_physics_interpolation_mode(Node.PHYSICS_INTERPOLATION_MODE_OFF)
	var out: Tween = create_tween()
	out.set_parallel(true)
	out.tween_property(_sprite, "scale", Vector2(0.75, 0.75), 0.14)
	out.tween_property(self, "modulate:a", 0.0, 0.14)
	out.chain().tween_callback(queue_free)
