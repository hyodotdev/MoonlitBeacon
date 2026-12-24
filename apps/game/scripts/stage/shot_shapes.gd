class_name ShotShapes
extends RefCounted
## The shapes of everything that flies in the 3D view, made here from a few turned and cut parts.
##
## Every one looks along +z and is about one unit long. The colour of a corner is not paint but a
## recipe for the shader: red is how much of the shot's own colour is there, green how white-hot it
## is, blue how much ink (eyes, bands).

const BODY: Color = Color(1.0, 0.0, 0.0)
const HOT: Color = Color(1.0, 0.55, 0.0)
const PALE: Color = Color(1.0, 0.18, 0.0)
const INK: Color = Color(0.0, 0.0, 1.0)
const WHITE: Color = Color(0.0, 1.0, 0.0)

static var _made: Dictionary = {}


static func of(shape: String) -> Mesh:
	if not _made.has(shape):
		_made[shape] = _make(shape)
	return _made[shape]


static func _make(shape: String) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	match shape:
		"orb":
			# A round ball with a short point behind. No face: it is to be read, not looked at.
			_turn(tool, [[-0.78, 0.0, BODY], [-0.5, 0.13, BODY], [-0.28, 0.3, BODY], [-0.06, 0.41, BODY],
				[0.12, 0.42, BODY], [0.29, 0.34, BODY], [0.4, 0.18, BODY], [0.44, 0.0, BODY]], 12)
		"burr":
			_ball(tool, Vector3.ZERO, 0.42, BODY, 12, 8)
			for index in 8:
				var turn: float = TAU * float(index) / 8.0
				_spike(tool, Vector3(sin(turn), 0.12 * (1.0 if index % 2 == 0 else -1.0), cos(turn)), 0.33, 0.66, 0.13)
		"rocket", "firework":
			# Fat and in a hurry. The night's own is cross; a hero's has no face.
			_turn(tool, [[-0.62, 0.0, INK], [-0.62, 0.17, INK], [-0.5, 0.2, INK], [-0.49, 0.25, BODY],
				[-0.2, 0.34, BODY], [0.1, 0.35, BODY], [0.11, 0.36, WHITE], [0.24, 0.33, WHITE],
				[0.25, 0.32, BODY], [0.48, 0.2, PALE], [0.62, 0.0, HOT]], 12)
			for index in 3:
				var way := Basis(Vector3.BACK, TAU * float(index) / 3.0)
				_plate(tool, [Vector2(0.24, -0.1), Vector2(0.56, -0.42), Vector2(0.56, -0.68), Vector2(0.2, -0.5)],
					0.05, BODY, way)
			if shape == "rocket":
				_face(tool, 0.2, 0.3, 0.15, 0.11)
		"crescent":
			_plate(tool, _moon(0.62, 0.52, 0.3), 0.09, PALE, Basis(), HOT)
		"petals":
			_plate(tool, _moon(0.5, 0.42, 0.22, 0.2), 0.08, PALE, Basis(), HOT)
			_plate(tool, _moon(0.5, 0.42, 0.22, 0.2), 0.08, BODY, Basis(Vector3.UP, PI), HOT)
		"shell":
			_turn(tool, [[-0.5, 0.0, INK], [-0.5, 0.24, INK], [-0.36, 0.3, BODY], [0.05, 0.3, BODY],
				[0.06, 0.32, WHITE], [0.16, 0.31, WHITE], [0.17, 0.29, PALE], [0.42, 0.14, HOT], [0.5, 0.0, HOT]], 10)
		"star":
			_plate(tool, _star(5, 0.56, 0.25), 0.13, PALE, Basis(), HOT)
		"ring":
			_hoop(tool, 0.42, 0.1, HOT)
			for index in 3:
				_spike(tool, Vector3(sin(TAU * index / 3.0), 0.0, cos(TAU * index / 3.0)), 0.42, 0.72, 0.11)
		"sword":
			_plate(tool, [Vector2(0.0, 0.78), Vector2(0.13, 0.5), Vector2(0.13, -0.16), Vector2(-0.13, -0.16),
				Vector2(-0.13, 0.5)], 0.06, PALE, Basis(), HOT)
			_plate(tool, [Vector2(-0.3, -0.14), Vector2(0.3, -0.14), Vector2(0.24, -0.28), Vector2(-0.24, -0.28)],
				0.09, BODY, Basis())
			_plate(tool, [Vector2(-0.07, -0.26), Vector2(0.07, -0.26), Vector2(0.07, -0.56), Vector2(-0.07, -0.56)],
				0.07, INK, Basis())
		"fan":
			# One open fan, its handle towards the hero.
			var open_at := Vector2(0.0, -0.42)
			_plate(tool, _leaf(1.02, open_at), 0.05, PALE, Basis())
			_plate(tool, _leaf(0.78, open_at), 0.09, BODY, Basis())
			_plate(tool, _leaf(0.4, open_at), 0.13, HOT, Basis())
			_plate(tool, [Vector2(-0.06, -0.36), Vector2(0.06, -0.36), Vector2(0.06, -0.66), Vector2(-0.06, -0.66)],
				0.08, INK, Basis())
		"lantern":
			# A glass with a small roof and a ring to hold it by.
			_turn(tool, [[-0.6, 0.0, INK], [-0.6, 0.22, INK], [-0.48, 0.25, INK], [-0.47, 0.2, BODY], [-0.2, 0.36, PALE],
				[0.12, 0.35, PALE], [0.36, 0.18, BODY], [0.37, 0.22, INK], [0.44, 0.18, INK], [0.6, 0.05, INK],
				[0.62, 0.0, INK]], 8, Basis(Vector3.RIGHT, -PI * 0.5))
			for rib in 4:
				_plate(tool, [Vector2(0.2, -0.36), Vector2(0.25, -0.36), Vector2(0.385, 0.0), Vector2(0.25, 0.5),
					Vector2(0.2, 0.5)], 0.022, BODY, Basis(Vector3.UP, TAU * (float(rib) + 0.5) / 4.0) * Basis(Vector3.RIGHT, PI * 0.5))
		"shield":
			var face := Basis(Vector3.RIGHT, PI * 0.5)
			_plate(tool, _crest(0.56), 0.08, PALE, face)
			_plate(tool, _crest(0.44), 0.13, BODY, face)
			_plate(tool, [Vector2(-0.07, -0.34), Vector2(0.07, -0.34), Vector2(0.07, 0.36), Vector2(-0.07, 0.36)],
				0.18, HOT, face)
			_plate(tool, [Vector2(-0.3, -0.16), Vector2(0.3, -0.16), Vector2(0.3, -0.02), Vector2(-0.3, -0.02)],
				0.18, HOT, face)
		"dark_moon":
			_ball(tool, Vector3.ZERO, 0.32, INK, 12, 8)
			_hoop(tool, 0.46, 0.055, HOT)
		"needle":
			_turn(tool, [[-0.95, 0.0, BODY], [-0.2, 0.09, BODY], [0.25, 0.17, PALE], [0.55, 0.1, HOT],
				[0.75, 0.0, HOT]], 6)
			_plate(tool, _star(4, 0.34, 0.1), 0.05, HOT, Basis(Vector3.RIGHT, PI * 0.5))
	tool.index()
	tool.generate_normals()
	return tool.commit()


## A profile `[z, radius, colour]` turned about the way it flies.
static func _turn(tool: SurfaceTool, profile: Array, sides: int, way: Basis = Basis()) -> void:
	tool.set_smooth_group(0)
	for step in profile.size() - 1:
		for side in sides:
			var a: Vector3 = way * _on(profile[step], side, sides)
			var b: Vector3 = way * _on(profile[step + 1], side, sides)
			var c: Vector3 = way * _on(profile[step + 1], side + 1, sides)
			var d: Vector3 = way * _on(profile[step], side + 1, sides)
			var near: Color = profile[step][2]
			var far: Color = profile[step + 1][2]
			_corner3(tool, a, near, c, far, b, far)
			_corner3(tool, a, near, d, near, c, far)


static func _on(point: Array, side: int, sides: int) -> Vector3:
	var angle: float = TAU * float(side % sides) / float(sides)
	return Vector3(sin(angle) * float(point[1]), cos(angle) * float(point[1]), float(point[0]))


static func _corner3(tool: SurfaceTool, a: Vector3, ca: Color, b: Vector3, cb: Color, c: Vector3, cc: Color) -> void:
	if a.is_equal_approx(b) or b.is_equal_approx(c) or a.is_equal_approx(c):
		return
	tool.set_color(ca)
	tool.add_vertex(a)
	tool.set_color(cb)
	tool.add_vertex(b)
	tool.set_color(cc)
	tool.add_vertex(c)


static func _ball(tool: SurfaceTool, at: Vector3, radius: float, color: Color, sides: int, rows: int) -> void:
	tool.set_smooth_group(0)
	for row in rows:
		for side in sides:
			var corner := func(r: int, s: int) -> Vector3:
				var tilt: float = PI * float(r) / float(rows)
				var turn: float = TAU * float(s % sides) / float(sides)
				return at + Vector3(sin(tilt) * sin(turn), cos(tilt), sin(tilt) * cos(turn)) * radius
			var a: Vector3 = corner.call(row, side)
			var b: Vector3 = corner.call(row + 1, side)
			var c: Vector3 = corner.call(row + 1, side + 1)
			var d: Vector3 = corner.call(row, side + 1)
			_corner3(tool, a, color, c, color, b, color)
			_corner3(tool, a, color, d, color, c, color)


static func _spike(tool: SurfaceTool, way: Vector3, from: float, to: float, wide: float) -> void:
	tool.set_smooth_group(1)
	var out: Vector3 = way.normalized()
	var side: Vector3 = out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
	var up: Vector3 = side.cross(out)
	for index in 5:
		var a: float = TAU * float(index) / 5.0
		var b: float = TAU * float((index + 1) % 5) / 5.0
		_corner3(tool, out * from + (side * cos(a) + up * sin(a)) * wide, BODY, out * to, HOT,
			out * from + (side * cos(b) + up * sin(b)) * wide, BODY)


## Two eyes with a frown, on the upper front where the camera looks.
static func _face(tool: SurfaceTool, forward: float, up: float, apart: float, size: float) -> void:
	for side: float in [-1.0, 1.0]:
		var at := Vector3(apart * side, up, forward)
		_ball(tool, at, size, WHITE, 6, 4)
		_ball(tool, at + Vector3(-0.02 * side, size * 0.62, size * 0.3), size * 0.55, INK, 5, 3)
		var brow := Basis(Vector3.UP, side * 0.5)
		for corner: Array in [[Vector3(-1, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, -0.6)],
				[Vector3(-1, 1, 0), Vector3(1, 1, -0.6), Vector3(-1, 1, -0.6)]]:
			var points: Array[Vector3] = []
			for point: Vector3 in corner:
				points.append(at + brow * (point * Vector3(size * 1.25, size * 1.12, size)) + Vector3(0, 0, -size * 0.35))
			_corner3(tool, points[0], INK, points[1], INK, points[2], INK)


## A flat shape in x and z, `thick` high, its rim sloping up to a ridge.
static func _plate(tool: SurfaceTool, outline: Array, thick: float, color: Color, way: Basis,
		top: Color = Color(-1.0, 0.0, 0.0)) -> void:
	tool.set_smooth_group(2)
	var ridge: Color = color if top.r < 0.0 else top
	var flat := PackedVector2Array(outline)
	if Geometry2D.is_polygon_clockwise(flat):
		flat.reverse()
	var middle := Vector2.ZERO
	for point: Vector2 in flat:
		middle += point
	middle /= float(flat.size())
	var inner := PackedVector2Array()
	for index in flat.size():
		var before: Vector2 = flat[(index - 1 + flat.size()) % flat.size()]
		var after: Vector2 = flat[(index + 1) % flat.size()]
		var inward: Vector2 = -(after - before).normalized().orthogonal()
		if not Geometry2D.is_point_in_polygon(flat[index] + inward * 0.02, flat):
			inward = -inward
		inner.append(flat[index] + inward * minf(thick * 0.8, 0.07))
	var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(inner)
	for side: float in [1.0, -1.0]:
		for index in range(0, triangles.size(), 3):
			var p: Array[Vector3] = []
			for corner in 3:
				var on: Vector2 = inner[triangles[index + corner]]
				p.append(way * Vector3(on.x, thick * side, on.y))
			_facing(tool, p, ridge, ridge, ridge, way * Vector3(0.0, side, 0.0))
		for index in flat.size():
			var next: int = (index + 1) % flat.size()
			var a: Vector3 = way * Vector3(flat[index].x, 0.0, flat[index].y)
			var b: Vector3 = way * Vector3(flat[next].x, 0.0, flat[next].y)
			var c: Vector3 = way * Vector3(inner[next].x, thick * side, inner[next].y)
			var d: Vector3 = way * Vector3(inner[index].x, thick * side, inner[index].y)
			var out: Vector3 = way * Vector3(flat[index].x + flat[next].x - inner[index].x - inner[next].x, side * 0.05,
				flat[index].y + flat[next].y - inner[index].y - inner[next].y)
			_facing(tool, [a, b, c], color, color, ridge, out)
			_facing(tool, [a, c, d], color, ridge, ridge, out)


## Wind a triangle so that it is seen from `out`.
static func _facing(tool: SurfaceTool, p: Array, ca: Color, cb: Color, cc: Color, out: Vector3) -> void:
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(out) > 0.0:
		_corner3(tool, p[0], ca, p[2], cc, p[1], cb)
	else:
		_corner3(tool, p[0], ca, p[1], cb, p[2], cc)


static func _hoop(tool: SurfaceTool, radius: float, thick: float, color: Color) -> void:
	tool.set_smooth_group(0)
	const ROUND: int = 14
	const TUBE: int = 6
	for index in ROUND:
		for side in TUBE:
			var corner := func(i: int, s: int) -> Vector3:
				var turn: float = TAU * float(i % ROUND) / float(ROUND)
				var tilt: float = TAU * float(s % TUBE) / float(TUBE)
				var far: float = radius + cos(tilt) * thick
				return Vector3(sin(turn) * far, sin(tilt) * thick, cos(turn) * far)
			var points: Array = [corner.call(index, side), corner.call(index + 1, side), corner.call(index + 1, side + 1),
				corner.call(index, side + 1)]
			var turn: float = TAU * (float(index) + 0.5) / float(ROUND)
			var heart := Vector3(sin(turn), 0.0, cos(turn)) * radius
			var out: Vector3 = (points[0] + points[2]) * 0.5 - heart
			_facing(tool, [points[0], points[1], points[2]], color, color, color, out)
			_facing(tool, [points[0], points[2], points[3]], color, color, color, out)


static func _star(points: int, far: float, near: float) -> Array:
	var outline: Array = []
	for index in points * 2:
		var angle: float = PI * float(index) / float(points)
		var reach: float = far if index % 2 == 0 else near
		outline.append(Vector2(sin(angle), cos(angle)) * reach)
	return outline


## A crescent with its back to the front, `off` to the side of the middle.
static func _moon(outer: float, inner: float, shift: float, off: float = 0.0) -> Array:
	var outline: Array = []
	for index in 11:
		var angle: float = lerpf(-2.0, 2.0, float(index) / 10.0)
		outline.append(Vector2(sin(angle), cos(angle)) * outer + Vector2(0.0, off))
	for index in range(1, 9):
		var angle: float = lerpf(2.0, -2.0, float(index) / 9.0)
		outline.append(Vector2(sin(angle) * inner * 1.04, cos(angle) * inner - shift) + Vector2(0.0, off))
	return outline


## An open fan with a scalloped rim, spread from `from`.
static func _leaf(far: float, from: Vector2) -> Array:
	var outline: Array = [from]
	for index in 11:
		var angle: float = lerpf(-1.0, 1.0, float(index) / 10.0)
		outline.append(from + Vector2(sin(angle), cos(angle)) * far * (1.0 if index % 2 == 1 else 0.9))
	return outline


## A shield with a point below, standing in x and z.
static func _crest(half: float) -> Array:
	return [Vector2(-half * 0.85, -half * 0.85), Vector2(0.0, -half), Vector2(half * 0.85, -half * 0.85),
		Vector2(half * 0.8, half * 0.2), Vector2(half * 0.45, half * 0.8), Vector2(0.0, half * 1.15),
		Vector2(-half * 0.45, half * 0.8), Vector2(-half * 0.8, half * 0.2)]
