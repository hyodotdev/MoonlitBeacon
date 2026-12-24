class_name Paper
extends RefCounted

## Every sheet, slip and tag of the interface: mulberry paper, dyed and cut by hand.
##
## No two are alike. The outline of a sheet is worked out from its size and a seed, so a button is
## a little crooked and stays crooked the same way, and nothing on a screen repeats a corner. Cut
## paper has long straight edges that miss the right angle by a hair; torn paper has a ragged one
## with the white of the pulp showing. All of it goes straight to the canvas item, so a style box
## can paint with it as well as a control.

const GRAIN: Texture2D = preload("res://assets/custom/ui/paper/grain.png")
## Logical units the grain covers before it repeats.
const GRAIN_SPAN: float = 170.0

## Bare paper, and what it is dyed with: the colours painted under the eaves of a pavilion.
const HANJI: Color = Color(0.985, 0.94, 0.838)
const STRAW: Color = Color(0.878, 0.776, 0.576)
const VERMILION: Color = Color(0.835, 0.275, 0.18)
const JADE: Color = Color(0.231, 0.51, 0.427)
const OCHRE: Color = Color(0.945, 0.694, 0.259)
const NIGHT: Color = Color(0.184, 0.176, 0.275)
const ASH: Color = Color(0.745, 0.714, 0.663)
const PULP: Color = Color(0.995, 0.975, 0.92)
const INK: Color = Color(0.165, 0.118, 0.149)
const INK_SOFT: Color = Color(0.165, 0.118, 0.149, 0.72)
const SHADE: Color = Color(0.05, 0.03, 0.1, 0.34)

enum Edge { CUT, TORN }

## Outlines already worked out. A screen has a few dozen sizes; the cap only stops a runaway.
const KEPT: int = 400
static var _outlines: Dictionary = {}


## The outline of a sheet of `size`, from the corner at zero. The same call gives the same sheet.
static func outline(size: Vector2, edge: Edge, seed_value: int) -> PackedVector2Array:
	var key := Vector4(roundf(size.x * 2.0), roundf(size.y * 2.0), float(edge), float(seed_value))
	if _outlines.has(key):
		return _outlines[key]
	if _outlines.size() > KEPT:
		_outlines.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var shape: PackedVector2Array = _torn(size, rng) if edge == Edge.TORN else _cut(size, rng)
	_outlines[key] = shape
	return shape


## Scissors: four sides, each a hair off, and a bend where the blades were moved on.
static func _cut(size: Vector2, rng: RandomNumberGenerator) -> PackedVector2Array:
	var slack: float = clampf(minf(size.x, size.y) * 0.05, 0.5, 1.9)
	var corners := PackedVector2Array()
	for corner: Vector2 in [Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]:
		var inward: Vector2 = (size * 0.5 - corner).sign()
		corners.append(corner + inward * Vector2(rng.randf(), rng.randf()) * slack)
	var shape := PackedVector2Array()
	for index in 4:
		var from: Vector2 = corners[index]
		var to: Vector2 = corners[(index + 1) % 4]
		var out: Vector2 = (to - from).normalized().orthogonal()
		# The corner itself is nipped, never rounded with a compass.
		shape.append(from + (to - from).normalized() * rng.randf_range(0.6, 1.5))
		if from.distance_to(to) > 46.0:
			shape.append(from.lerp(to, rng.randf_range(0.3, 0.7)) + out * rng.randf_range(-0.7, 0.35))
		shape.append(to - (to - from).normalized() * rng.randf_range(0.6, 1.5))
	return shape


## Torn along a wet line: the edge wanders slowly and is ragged on top of that.
static func _torn(size: Vector2, rng: RandomNumberGenerator) -> PackedVector2Array:
	var shape := PackedVector2Array()
	# A narrow strip is torn more carefully, or its two edges would meet.
	var deep: float = clampf(minf(size.x, size.y) / 14.0, 0.0, 1.0)
	var corners: Array[Vector2] = [Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]
	for index in 4:
		var from: Vector2 = corners[index]
		var to: Vector2 = corners[(index + 1) % 4]
		var inward: Vector2 = -(to - from).normalized().orthogonal()
		var steps: int = maxi(int(from.distance_to(to) / 5.5), 3)
		var swing: float = rng.randf_range(0.0, TAU)
		var pace: float = rng.randf_range(0.05, 0.09)
		for step in steps:
			var along: float = (float(step) + rng.randf_range(0.1, 0.7)) / float(steps)
			var depth: float = 0.9 + 0.9 * sin(swing + along * from.distance_to(to) * pace) \
				+ rng.randf_range(-0.55, 0.9)
			# Close to a corner the tear stays shallow, so two sides never run across each other.
			var corner: float = minf(along, 1.0 - along) * from.distance_to(to)
			shape.append(from.lerp(to, along) + inward * minf(maxf(depth, 0.0) * deep, corner * 0.6))
	return shape


## Lay a sheet on a canvas item. `lift` is how far it stands off what lies under it.
static func lay(to: RID, rect: Rect2, dye: Color, edge: Edge = Edge.CUT, seed_value: int = 0,
		lift: float = 2.0) -> void:
	if rect.size.x < 2.0 or rect.size.y < 2.0:
		return
	var shape: PackedVector2Array = _moved(outline(rect.size, edge, seed_value), rect.position)
	if lift > 0.0:
		_fill(to, _moved(shape, Vector2(lift * 0.35, lift)), Color(SHADE, SHADE.a * dye.a))
	if edge == Edge.TORN:
		# The pulp shows where the dye did not reach.
		_grained(to, shape, Color(PULP.lerp(dye, 0.25), dye.a))
		shape = _moved(outline(rect.size - Vector2(2.6, 2.6), edge, seed_value + 7),
			rect.position + Vector2(1.3, 1.1))
	_grained(to, shape, dye)
	var line: PackedVector2Array = shape.duplicate()
	line.append(shape[0])
	RenderingServer.canvas_item_add_polyline(to, line,
		PackedColorArray([Color(dye.darkened(0.42), 0.5 * dye.a)]), 0.7, true)


## A cut shape of any outline, dyed.
static func piece(to: RID, shape: PackedVector2Array, dye: Color, lift: float = 1.2) -> void:
	if lift > 0.0:
		_fill(to, _moved(shape, Vector2(lift * 0.35, lift)), Color(SHADE, SHADE.a * dye.a))
	_grained(to, shape, dye)
	var line: PackedVector2Array = shape.duplicate()
	line.append(shape[0])
	RenderingServer.canvas_item_add_polyline(to, line,
		PackedColorArray([Color(dye.darkened(0.42), 0.5 * dye.a)]), 0.6, true)


## One pull of a full brush from `from` to `to_point`: fat where it lands, dry where it leaves.
static func stroke(to: RID, from: Vector2, to_point: Vector2, width: float, ink: Color,
		seed_value: int = 0) -> void:
	var length: float = from.distance_to(to_point)
	if length < 1.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + int(length) / 6
	var way: Vector2 = (to_point - from) / length
	var side: Vector2 = way.orthogonal()
	# Laid as a strip of triangles: a short pull folds over itself, and a folded outline has no inside.
	var points := PackedVector2Array()
	var corners := PackedInt32Array()
	var steps: int = maxi(int(length / 7.0), 4)
	for step in steps + 1:
		var along: float = float(step) / float(steps)
		var full: float = sqrt(clampf(along * 9.0 + 0.12, 0.0, 1.0)) * lerpf(1.0, 0.72, along)
		var at: Vector2 = from + way * length * along
		points.append(at + side * width * 0.5 * (full + rng.randf_range(-0.1, 0.07)))
		points.append(at - side * width * 0.5 * (full + rng.randf_range(-0.1, 0.07)))
		if step > 0:
			var last: int = points.size() - 1
			corners.append_array([last - 3, last - 2, last - 1, last - 2, last, last - 1])
	# The hairs part at the end.
	var near: Vector2 = points[points.size() - 2]
	var far: Vector2 = points[points.size() - 1]
	for hair in 4:
		var root: int = points.size()
		points.append(near.lerp(far, 0.25 * float(hair)))
		points.append(near.lerp(far, 0.25 * float(hair) + 0.25))
		points.append(near.lerp(far, 0.25 * float(hair) + 0.12)
			+ way * rng.randf_range(1.0, 0.5 * width + 2.0))
		corners.append_array([root, root + 1, root + 2])
	RenderingServer.canvas_item_add_triangle_array(to, corners, points, PackedColorArray([ink]))


## A line drawn with a small brush round a rectangle: what is held, and the frame of a talisman.
static func brushed_frame(to: RID, rect: Rect2, ink: Color, width: float = 1.4,
		seed_value: int = 0) -> void:
	var line: PackedVector2Array = _moved(outline(rect.size, Edge.CUT, seed_value + 31), rect.position)
	line.append(line[0])
	RenderingServer.canvas_item_add_polyline(to, line, PackedColorArray([ink]), width, true)


static func _moved(shape: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * shape


static func _fill(to: RID, shape: PackedVector2Array, color: Color) -> void:
	RenderingServer.canvas_item_add_polygon(to, shape, PackedColorArray([color]))


static func _grained(to: RID, shape: PackedVector2Array, dye: Color) -> void:
	var uvs := PackedVector2Array()
	for point: Vector2 in shape:
		uvs.append(point / GRAIN_SPAN)
	# The grain repeats on this item alone. As a property of the node it would reach the pictures on
	# the sheet too, and draw the last row of each one again along its top.
	RenderingServer.canvas_item_set_default_texture_repeat(to,
		RenderingServer.CANVAS_ITEM_TEXTURE_REPEAT_ENABLED)
	RenderingServer.canvas_item_add_polygon(to, shape, PackedColorArray([dye]), uvs, GRAIN.get_rid())


## A colour of the world turned into ink that can be read on bare paper: the same hue, ground
## deeper. Greys and whites become plain ink.
static func ink_of(color: Color) -> Color:
	if color.s < 0.16:
		return Color(INK, color.a)
	# Yellow and green are bright to the eye at the same value, so they go down further.
	var bright: float = Vector3(color.r, color.g, color.b).dot(Vector3(0.3, 0.59, 0.11))
	return Color.from_hsv(color.h, clampf(color.s * 1.5, 0.62, 0.92),
		lerpf(0.66, 0.4, clampf(bright, 0.0, 1.0)), color.a)
