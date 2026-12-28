class_name KillSparks
extends Node2D

## Every spark of the fight: the burst where a spirit dies, the mark where a blow lands,
## the path of a blade, a wave along the floor.
##
## A kill used to be a fade and a 35% swell over a quarter of a second, which
## reads as the sprite going away rather than being beaten. A burst of sparks in
## the spirit's own colour gives the kill somewhere to land.
##
## **One node draws every burst.** The late game already sits close to the arena's
## node budget and a chain kill can end a dozen spirits in a frame, so a particle
## node per kill would spend exactly what the budget lacks. Here a burst is a row
## in a list and the whole pool is one `_draw()`, which costs a few dozen small
## stars for as long as anything is sparkling and nothing otherwise.
##
## The spirit does not know about this node. It calls the group, so a spirit in a
## test with no arena still dies quietly.

const GROUP: StringName = &"moonlit_sparks"

const LIFE: float = 0.5
## Older bursts are dropped first, so a screen-clearing chain never grows the list.
const MAX_BURSTS: int = 28
## Where a spirit's body is, above the point it stands on.
const BODY_LIFT: Vector2 = Vector2(0.0, -8.0)
## The widest of the seven steps of the twinkling star.
const STAR: Texture2D = preload("res://assets/custom/world/beacon/spark.png")
const STAR_CELL: Rect2 = Rect2(120.0, 0.0, 40.0, 32.0)
## Ground-plane shapes are squashed by this much, the same squash the lantern pools
## and cast shadows use, so a burst agrees with the camera angle.
const SQUASH: float = 0.62

## The flash where a spirit died, a soft glow and not a hard disc.
static var _glow: GradientTexture2D = null

## Marks of a blow that did not kill, puffs, rings and cuts. Short, capped, oldest out.
const MAX_CONTACTS: int = 26
const CONTACT_LIFE: float = 0.17
const MAX_PUFFS: int = 18
const PUFF_LIFE: float = 0.36
const MAX_RINGS: int = 8
const MAX_CUTS: int = 6
const MAX_WAVES: int = 6

## `{at, color, age, big, spin}` per burst.
var _bursts: Array[Dictionary] = []
## `{at, angle, color, age, weight}` per contact.
var _contacts: Array[Dictionary] = []
## `{at, age, spin}` per puff.
var _puffs: Array[Dictionary] = []
## `{at, radius, color, age, life, width}` per ring.
var _rings: Array[Dictionary] = []
## `{owner, angle, half, reach, color, age, life, side, heavy}` per cut.
var _cuts: Array[Dictionary] = []
var _waves: Array[BladeWave] = []
## Every shaded triangle of one frame, handed over in a single call. The light is additive, so
## what is drawn first makes no difference.
var _corners: PackedVector2Array = PackedVector2Array()
var _tones: PackedColorArray = PackedColorArray()


func _ready() -> void:
	z_index = 3
	light_mask = 0
	add_to_group(GROUP)
	# Additive: a spark is light. Over a dark floor it glows, over a bright one it
	# stays out of the way.
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = additive
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_process(false)


## Start a burst at a spirit's feet. `big` is for elites and guardians.
func burst(at: Vector2, color: Color, big: bool = false) -> void:
	if _bursts.size() >= MAX_BURSTS:
		_bursts.remove_at(0)
	_bursts.append({
		"at": at + BODY_LIFT,
		"color": color,
		"age": 0.0,
		"big": big,
		"spin": randf() * TAU,
	})
	set_process(true)


## The mark where a blow met a body, `at` the point it is seen: a flash and a few shards thrown on past it.
func contact(at: Vector2, away: Vector2, color: Color, weight: Impact.Weight) -> void:
	if _contacts.size() >= MAX_CONTACTS:
		if weight == Impact.Weight.LIGHT:
			return
		_contacts.remove_at(0)
	_contacts.append({
		"at": at,
		"angle": away.angle(),
		"color": color,
		"age": 0.0,
		"weight": weight,
	})
	set_process(true)


## A soft puff where a thrown body went out.
func puff(at: Vector2) -> void:
	if _puffs.size() >= MAX_PUFFS:
		_puffs.remove_at(0)
	_puffs.append({"at": at, "age": 0.0, "spin": randf() * TAU})
	set_process(true)


## A wave running out along the floor to `radius`.
func ring(at: Vector2, radius: float, color: Color, life: float = 0.4, width: float = 5.0) -> void:
	if _rings.size() >= MAX_RINGS:
		_rings.remove_at(0)
	_rings.append({
		"at": at, "radius": radius, "color": color, "age": 0.0,
		"life": maxf(life, 0.05), "width": width})
	set_process(true)


## The path of a blade: a thick crescent that sweeps the fan the hit was judged by and
## thins out behind itself. It follows `carrier`, because the hero keeps running.
func cut(
		carrier: Node2D, angle: float, half: float, reach: float, color: Color,
		life: float, side: float, heavy: bool) -> void:
	if _cuts.size() >= MAX_CUTS:
		_cuts.remove_at(0)
	_cuts.append({
		"owner": carrier, "angle": angle, "half": half, "reach": reach, "color": color,
		"age": 0.0, "life": maxf(life, 0.05), "side": side, "heavy": heavy})
	set_process(true)


## A crescent on its way. The wave moves itself; this only draws it until it is spent.
func wave(entry: BladeWave) -> void:
	if _waves.size() >= MAX_WAVES:
		_waves.remove_at(0)
	_waves.append(entry)
	set_process(true)


func active_count() -> int:
	return _bursts.size()


func clear() -> void:
	for list: Array in [_bursts, _contacts, _puffs, _rings, _cuts]:
		list.clear()
	_waves.clear()
	queue_redraw()


func _age(list: Array[Dictionary], delta: float, life: float) -> void:
	for index in range(list.size() - 1, -1, -1):
		var entry: Dictionary = list[index]
		entry["age"] = float(entry["age"]) + delta
		if float(entry["age"]) >= float(entry.get("life", life)):
			list.remove_at(index)


func _process(delta: float) -> void:
	_age(_bursts, delta, LIFE)
	_age(_contacts, delta, CONTACT_LIFE)
	_age(_puffs, delta, PUFF_LIFE)
	_age(_rings, delta, LIFE)
	_age(_cuts, delta, LIFE)
	for index in range(_waves.size() - 1, -1, -1):
		if _waves[index].is_spent():
			_waves.remove_at(index)
	if _bursts.is_empty() and _contacts.is_empty() and _puffs.is_empty() \
			and _rings.is_empty() and _cuts.is_empty() and _waves.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	for entry: Dictionary in _rings:
		_draw_ring(entry)
	for entry: BladeWave in _waves:
		_draw_wave(entry)
	for entry: Dictionary in _cuts:
		_draw_cut(entry)
	for entry: Dictionary in _puffs:
		_draw_puff(entry)
	for entry: Dictionary in _bursts:
		_draw_burst(entry)
	for entry: Dictionary in _contacts:
		_draw_contact(entry)
	if _corners.is_empty():
		return
	var order := PackedInt32Array()
	order.resize(_corners.size())
	for index in order.size():
		order[index] = index
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), order, _corners, _tones)
	_corners.clear()
	_tones.clear()


func _draw_contact(entry: Dictionary) -> void:
	var progress: float = float(entry["age"]) / CONTACT_LIFE
	var fade: float = 1.0 - progress
	var weight: int = int(entry["weight"])
	var at: Vector2 = entry["at"]
	var color: Color = (entry["color"] as Color).lerp(Color.WHITE, 0.45)
	var reach: float = [9.0, 15.0, 25.0][weight]
	var glow: float = [7.0, 11.0, 18.0][weight] * (0.7 + 0.5 * progress)
	draw_texture_rect(_glow_texture(), Rect2(
		at - Vector2.ONE * glow, Vector2.ONE * glow * 2.0), false,
		Color(color.r, color.g, color.b, fade * 0.9))
	# Shards: slim leaves of light, long at first and short as they stop.
	var count: int = [3, 5, 8][weight]
	var eased: float = 1.0 - pow(1.0 - progress, 2.0)
	for k in count:
		var spread: float = (float(k) / float(maxi(count - 1, 1)) - 0.5) * 1.9
		var ray: Vector2 = Vector2.from_angle(float(entry["angle"]) + spread)
		var far: float = reach * (0.45 + 0.75 * eased) * (1.0 - 0.32 * absf(spread))
		var near: float = far * (0.25 + 0.6 * progress)
		var side: Vector2 = ray.orthogonal() * (1.0 + 0.5 * float(weight)) * fade
		var tone := Color(color.r, color.g, color.b, fade)
		var waist: Vector2 = at + ray * lerpf(near, far, 0.6)
		_triangle(at + ray * near, waist + side, waist - side, tone, tone, tone)
		_triangle(at + ray * far, waist - side, waist + side, tone, tone, tone)


func _draw_puff(entry: Dictionary) -> void:
	var progress: float = float(entry["age"]) / PUFF_LIFE
	var fade: float = pow(1.0 - progress, 1.5) * 0.4
	var at: Vector2 = entry["at"]
	for k in 5:
		var out: Vector2 = Vector2.from_angle(float(entry["spin"]) + TAU * float(k) / 5.0)
		var middle: Vector2 = at + out * Vector2(1.0, SQUASH) * (3.0 + 10.0 * progress) \
			+ Vector2(0.0, -4.0 - 5.0 * progress)
		var size: float = 7.0 + 3.0 * progress
		draw_texture_rect(_glow_texture(), Rect2(
			middle - Vector2.ONE * size, Vector2.ONE * size * 2.0), false,
			Color(0.78, 0.84, 1.0, fade))


func _draw_ring(entry: Dictionary) -> void:
	var progress: float = float(entry["age"]) / float(entry["life"])
	var eased: float = 1.0 - pow(1.0 - progress, 2.6)
	var fade: float = pow(1.0 - progress, 1.3)
	var color: Color = entry["color"]
	var radius: float = maxf(float(entry["radius"]) * eased, 1.0)
	# A gust and not a drawn circle: torn, broad, brightest near its front and trailing away behind.
	var width: float = float(entry["width"]) * (1.1 + 1.2 * fade)
	var bright: Color = color.lerp(Color.WHITE, 0.4)
	_wave(entry["at"], [radius - width * 4.5, radius - width * 0.7, radius, radius + width],
		[Color(color.r, color.g, color.b, 0.0), Color(color.r, color.g, color.b, fade * 0.3),
		Color(bright.r, bright.g, bright.b, fade * 0.42), Color(color.r, color.g, color.b, 0.0)])


## Rings of colour one inside another, shaded smoothly between them, in one draw call.
func _wave(at: Vector2, radii: Array[float], tones: Array[Color]) -> void:
	const STEPS: int = 40
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var rows: int = radii.size()
	for row in rows:
		for step in STEPS:
			var round_way: float = TAU * float(step) / float(STEPS)
			var arm: Vector2 = Vector2.from_angle(round_way)
			# Whole turns only, so the ends meet; the place it starts from makes every gust its own.
			var torn: float = sin(round_way * 3.0 + at.x) * 0.5 + sin(round_way * 7.0 + at.y) * 0.5
			points.append(at + Vector2(arm.x, arm.y * SQUASH) * maxf(radii[row] * (1.0 + 0.07 * torn), 0.0))
			colors.append(Color(tones[row], tones[row].a * (0.55 + 0.45 * torn)))
	for row in rows - 1:
		for step in STEPS:
			var next: int = (step + 1) % STEPS
			var a: int = row * STEPS + step
			var b: int = row * STEPS + next
			indices.append_array([a, b, b + STEPS, a, b + STEPS, a + STEPS])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)


func _draw_cut(entry: Dictionary) -> void:
	var carrier: Node2D = entry["owner"] as Node2D if is_instance_valid(entry["owner"]) else null
	if carrier == null:
		return
	var progress: float = float(entry["age"]) / float(entry["life"])
	# The head runs through the fan in the first half; the tail follows it home.
	var head: float = clampf(progress / 0.45, 0.0, 1.0)
	head = 1.0 - pow(1.0 - head, 2.0)
	var tail: float = clampf((progress - 0.2) / 0.8, 0.0, 1.0)
	if head - tail < 0.02:
		return
	var half: float = float(entry["half"])
	var side: float = float(entry["side"])
	var from: float = float(entry["angle"]) - half * side
	var sweep: float = half * 2.0 * side
	var reach: float = float(entry["reach"])
	var heavy: bool = bool(entry["heavy"])
	var color: Color = entry["color"]
	var fade: float = 1.0 - tail * tail
	var steps: int = 14
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var middle: Vector2 = carrier.global_position + Vector2(0.0, -6.0)
	for k in steps + 1:
		var t: float = float(k) / float(steps)
		var arm: Vector2 = Vector2.from_angle(from + sweep * lerpf(tail, head, t))
		# Thickest just behind the head, a point at both ends.
		var body: float = pow(sin(PI * pow(t, 0.62)), 0.8)
		var thick: float = reach * (0.62 if heavy else 0.46) * body * (0.5 + 0.5 * fade)
		outer.append(middle + arm * reach)
		inner.append(middle + arm * (reach - thick))
	var bright: Color = color.lerp(Color.WHITE, 0.55)
	# Two triangles a step, straight to the canvas: a crescent is thinner than a pixel at
	# both ends, and the polygon triangulator refuses such slivers.
	for k in steps:
		var lit: float = pow(float(k + 1) / float(steps), 1.4) * fade * 0.95
		var lip := Color(bright.r, bright.g, bright.b, lit)
		var hem := Color(color.r, color.g, color.b, lit * 0.1)
		_triangle(outer[k], outer[k + 1], inner[k + 1], lip, lip, hem)
		_triangle(outer[k], inner[k + 1], inner[k], lip, hem, hem)


func _draw_wave(entry: BladeWave) -> void:
	var progress: float = entry.progress()
	# A whole ring is far more light than a crescent, so each part of it is dimmer.
	var fade: float = (1.0 - progress * progress) * (0.5 if entry.full_circle else 1.0)
	var thick: float = lerpf(17.0, 9.0, progress)
	var steps: int = 40 if entry.full_circle else 14
	var bright: Color = entry.color.lerp(Color.WHITE, 0.6)
	var middle: Vector2 = entry.origin + Vector2(0.0, -6.0)
	for k in steps:
		var points: Array[Vector2] = []
		var lit: Array[float] = []
		for t: float in [float(k) / float(steps), float(k + 1) / float(steps)]:
			var arm: Vector2 = Vector2.from_angle(
				entry.angle + lerpf(-entry.half, entry.half, t))
			var body: float = 1.0 if entry.full_circle else sqrt(sin(PI * clampf(t, 0.0, 1.0)))
			points.append(middle + arm * entry.radius)
			points.append(middle + arm * (entry.radius - thick * body))
			lit.append(body * fade * 0.9)
		var a := Color(bright.r, bright.g, bright.b, lit[0])
		var b := Color(bright.r, bright.g, bright.b, lit[1])
		var hem := Color(entry.color.r, entry.color.g, entry.color.b, 0.0)
		_triangle(points[0], points[2], points[3], a, b, hem)
		_triangle(points[0], points[3], points[1], a, hem, hem)


func _triangle(a: Vector2, b: Vector2, c: Vector2, ta: Color, tb: Color, tc: Color) -> void:
	_corners.append(a)
	_corners.append(b)
	_corners.append(c)
	_tones.append(ta)
	_tones.append(tb)
	_tones.append(tc)


func _draw_burst(entry: Dictionary) -> void:
	var progress: float = float(entry["age"]) / LIFE
	# Fast out of the gate and slowing, so the burst pops and then floats.
	var eased: float = 1.0 - pow(1.0 - progress, 3.0)
	var fade: float = 1.0 - progress
	var big: bool = bool(entry["big"])
	var origin: Vector2 = entry["at"]
	var color: Color = entry["color"]
	var count: int = 18 if big else 9
	var reach: float = 44.0 if big else 22.0
	var spin: float = float(entry["spin"])

	for k in count:
		var angle: float = spin + TAU * float(k) / float(count) + float(k % 2) * 0.35
		# Alternate near and far sparks so the ring is not a perfect circle.
		var travel: float = reach * eased * (0.62 + 0.38 * float((k * 7) % 5) / 4.0)
		var at: Vector2 = origin + Vector2(
			cos(angle) * travel, sin(angle) * travel * SQUASH - eased * 5.0)
		var size: float = (15.0 if k % 2 == 0 else 9.0) * (1.0 - progress * 0.5) \
			* (1.3 if big else 1.0)
		draw_texture_rect_region(STAR, Rect2(at - Vector2(size, size * 0.8) * 0.5,
			Vector2(size, size * 0.8)), STAR_CELL, Color(color.r, color.g, color.b, minf(fade * 1.4, 1.0)))

	# A flash where it died, brightest at the start.
	var flash: float = (22.0 if big else 13.0) * (0.55 + 0.45 * eased)
	var glow := Color(color.r, color.g, color.b, fade * fade * 0.85)
	draw_texture_rect(_glow_texture(), Rect2(
		origin - Vector2(flash, flash * SQUASH), Vector2(flash, flash * SQUASH) * 2.0), false, glow)


static func _glow_texture() -> GradientTexture2D:
	if _glow == null:
		_glow = SoftDisc.radial([
			Vector2(0.0, 1.0), Vector2(0.3, 0.5), Vector2(0.7, 0.12), Vector2(1.0, 0.0)])
	return _glow
