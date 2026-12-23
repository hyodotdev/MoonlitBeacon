class_name DefeatField
extends Node2D

## Beaten spirits, thrown off their feet.
##
## The kill used to fade in place. Here the spirit itself leaves at once and its
## defeat drawing goes on without it: launched away from the blow, over in an arc,
## one bounce, then gone in a puff. All of them are rows in one node, so a chain that
## ends a dozen spirits in a tick makes the tree smaller, not larger, and what lies on
## the floor is under everything still standing and cannot be mistaken for a threat.

const GROUP: StringName = &"moonlit_defeats"
const LIFE: float = 0.56
const LIMIT: int = 26
const GRAVITY: float = 620.0
const SPRITE_SQUASH: Vector2 = Vector2(0.9, 0.85)

## `{texture, region, at, velocity, height, rise, turn, spin, size, age, tone, puffed}`
var _bodies: Array[Dictionary] = []
## Off while the 3D view shows the bodies: they still fly here, but nothing is drawn.
var painted: bool = true


func _ready() -> void:
	add_to_group(GROUP)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_process(false)


static func of(node: Node) -> DefeatField:
	if node == null or not node.is_inside_tree():
		return null
	return node.get_tree().get_first_node_in_group(GROUP) as DefeatField


func active_count() -> int:
	return _bodies.size()


## The bodies in the air, for the 3D view.
func bodies() -> Array[Dictionary]:
	return _bodies


func clear() -> void:
	_bodies.clear()
	queue_redraw()


## `size` is the sprite's world scale; `at` is where the feet were.
func throw_body(
		texture: Texture2D, region: Rect2, at: Vector2, away: Vector2,
		weight: Impact.Weight, size: Vector2, tone: Color, elite: bool = false) -> void:
	if _bodies.size() >= LIMIT:
		_bodies.remove_at(0)
	# The body holds where it was struck, then goes. An elite holds longer and lands harder.
	var hold: float = Impact.FREEZE_SECONDS[weight] + (0.05 if elite else 0.0)
	var push: float = Impact.THROW_SPEED[weight] * randf_range(0.85, 1.15)
	_bodies.append({
		"texture": texture,
		"region": region,
		"at": at,
		"velocity": away * push,
		"height": 0.0,
		"rise": lerpf(95.0, 165.0, float(weight) * 0.5) * randf_range(0.9, 1.1),
		"turn": 0.0,
		"spin": (1.0 if away.x >= 0.0 else -1.0) * lerpf(2.4, 7.0, float(weight) * 0.5),
		"size": size,
		"hold": hold,
		"age": 0.0,
		"tone": tone,
		"puffed": false,
	})
	set_process(true)
	queue_redraw()


## Per frame, not per physics tick: interpolation smooths nodes, not what one node draws, and at
## thirty steps a second the bodies would jump.
func _process(delta: float) -> void:
	for index in range(_bodies.size() - 1, -1, -1):
		var body: Dictionary = _bodies[index]
		if float(body["hold"]) > 0.0:
			body["hold"] = float(body["hold"]) - delta
			continue
		var age: float = float(body["age"]) + delta
		body["age"] = age
		var velocity: Vector2 = body["velocity"]
		body["at"] = (body["at"] as Vector2) + velocity * delta
		body["velocity"] = velocity * exp(-3.4 * delta)
		var rise: float = float(body["rise"]) - GRAVITY * delta
		var height: float = float(body["height"]) + rise * delta
		if height <= 0.0:
			height = 0.0
			# One small bounce, then it lies where it fell.
			rise = -rise * 0.38 if rise < -60.0 else 0.0
			body["spin"] = float(body["spin"]) * 0.35
			body["velocity"] = (body["velocity"] as Vector2) * 0.6
		body["rise"] = rise
		body["height"] = height
		body["turn"] = float(body["turn"]) + float(body["spin"]) * delta
		if not bool(body["puffed"]) and age >= LIFE * 0.66:
			body["puffed"] = true
			get_tree().call_group(KillSparks.GROUP, "puff", body["at"])
		if age >= LIFE:
			_bodies.remove_at(index)
	if _bodies.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if not painted:
		return
	for body: Dictionary in _bodies:
		var age: float = float(body["age"])
		var left: float = clampf((LIFE - age) / (LIFE * 0.3), 0.0, 1.0)
		var region: Rect2 = body["region"]
		var size: Vector2 = (body["size"] as Vector2) * lerpf(0.55, 1.0, left)
		# The middle of the drawing turns, not its feet.
		var middle: Vector2 = Vector2(0.0, -region.size.y * 0.3 * size.y)
		var tone: Color = body["tone"]
		if age < 0.03:
			# Flat against the blow while it is held.
			size *= Vector2(1.22, 0.78)
			tone = Color(1.7, 1.7, 1.7)              # The blow that ended it still reads white
		tone.a = left
		draw_set_transform(
			(body["at"] as Vector2) + middle + Vector2(0.0, -float(body["height"])),
			float(body["turn"]), size)
		draw_texture_rect_region(body["texture"],
			Rect2(-region.size * Vector2(0.5, 0.56), region.size), region, tone)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
