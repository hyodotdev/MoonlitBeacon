class_name Cutout
extends RefCounted

## The small things of the interface, cut from the same paper as the sheets: a lantern for a life,
## a fire pot for the embers, a rocket, a spirit, the moon with the rabbit in it.

const FLAME_OUT: Color = Color(0.93, 0.38, 0.16)
const FLAME_IN: Color = Color(1.0, 0.82, 0.36)
const MOONFIRE_OUT: Color = Color(0.3, 0.68, 0.86)
const MOONFIRE_IN: Color = Color(0.9, 1.0, 0.98)

const RABBIT: PackedVector2Array = [
	Vector2(95, 45), Vector2(88, 34), Vector2(79, 30), Vector2(66, 15), Vector2(48, 7),
	Vector2(52, 16), Vector2(60, 24), Vector2(44, 17), Vector2(36, 19), Vector2(48, 27),
	Vector2(62, 34), Vector2(44, 33), Vector2(26, 38), Vector2(17, 45), Vector2(9, 40),
	Vector2(6, 47), Vector2(14, 53), Vector2(15, 62), Vector2(5, 76), Vector2(1, 87),
	Vector2(9, 87), Vector2(22, 74), Vector2(37, 66), Vector2(54, 65), Vector2(66, 69),
	Vector2(80, 80), Vector2(91, 83), Vector2(90, 76), Vector2(80, 67), Vector2(75, 58),
	Vector2(86, 55), Vector2(94, 51),
]


## A closed outline with its corners worn round, `times` over.
static func worn(shape: PackedVector2Array, times: int = 2) -> PackedVector2Array:
	for _time in times:
		var next := PackedVector2Array()
		for index in shape.size():
			var from: Vector2 = shape[index]
			var to: Vector2 = shape[(index + 1) % shape.size()]
			next.append(from.lerp(to, 0.22))
			next.append(from.lerp(to, 0.78))
		shape = next
	return shape


## A round cut by hand: every few degrees the scissors were turned a little too late.
static func round_piece(at: Vector2, radius: float, seed_value: int = 0, wide: float = 1.0) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 90
	var shape := PackedVector2Array()
	var steps: int = clampi(int(radius * 1.1), 11, 30)
	for step in steps:
		shape.append(at + Vector2.from_angle(TAU * float(step) / float(steps))
			* Vector2(wide, 1.0) * radius * rng.randf_range(0.965, 1.03))
	return shape


static func heart(at: Vector2, size: float) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for step in 18:
		var turn: float = TAU * float(step) / 18.0
		shape.append(at + Vector2(16.0 * pow(sin(turn), 3.0), -(13.0 * cos(turn) - 5.0 * cos(2.0 * turn)
			- 2.0 * cos(3.0 * turn) - cos(4.0 * turn))) * size / 32.0)
	return shape


## A paper lantern on its string. `at` is the knot it hangs from. It is 13 wide and 18 long.
static func lantern(to: RID, at: Vector2, lit: bool, turn: float = 0.0, fade: float = 1.0,
		large: float = 1.0) -> void:
	RenderingServer.canvas_item_add_set_transform(to, Transform2D(turn, Vector2.ONE * large, 0.0, at))
	var shell: Color = Paper.VERMILION if lit else Color(0.38, 0.35, 0.43)
	var cap: Color = Paper.INK
	shell.a = fade
	cap.a = fade
	RenderingServer.canvas_item_add_line(to, Vector2.ZERO, Vector2(0.0, 3.0), cap, 0.9, true)
	if lit:
		RenderingServer.canvas_item_add_circle(to, Vector2(0.0, 9.0), 10.0, Color(1.0, 0.72, 0.3, 0.16 * fade), true)
	Paper.piece(to, worn([Vector2(-3.6, 4.0), Vector2(3.6, 4.0), Vector2(6.9, 7.4), Vector2(6.7, 11.4),
		Vector2(3.4, 14.8), Vector2(-3.4, 14.8), Vector2(-6.8, 11.2), Vector2(-6.6, 7.2)], 1), shell, 1.1)
	for side: float in [-1.0, 1.0]:
		RenderingServer.canvas_item_add_polyline(to, PackedVector2Array([Vector2(side * 2.0, 4.2),
			Vector2(side * 4.3, 7.4), Vector2(side * 4.2, 11.4), Vector2(side * 1.9, 14.6)]),
			PackedColorArray([Color(shell.darkened(0.35), 0.55 * fade)]), 0.6, true)
	if lit:
		_flat(to, heart(Vector2(0.0, 9.6), 7.4), Color(1.0, 0.86, 0.42, fade))
	_flat(to, [Vector2(-3.2, 2.7), Vector2(3.0, 2.5), Vector2(3.7, 4.5), Vector2(-3.8, 4.6)], cap)
	_flat(to, [Vector2(-3.6, 14.2), Vector2(3.7, 14.3), Vector2(3.0, 16.1), Vector2(-3.1, 16.0)], cap)
	RenderingServer.canvas_item_add_line(to, Vector2(0.0, 16.0), Vector2(0.5, 19.2),
		Color(Paper.OCHRE if lit else cap, fade), 1.2, true)
	RenderingServer.canvas_item_add_set_transform(to, Transform2D.IDENTITY)


## One tongue of fire, its foot at `at`. `beat` counts frames: it is redrawn a few times a second,
## the way a puppet of paper flickers.
static func flame(to: RID, at: Vector2, tall: float, wide: float, beat: int, out: Color = FLAME_OUT,
		inside: Color = FLAME_IN) -> void:
	var lean: float = [0.0, 0.16, -0.1, 0.07, -0.17, 0.1][beat % 6]
	var reach: float = tall * [1.0, 0.92, 1.08, 0.96, 1.04, 0.9][beat % 6]
	for layer: Array in [[1.0, out], [0.56, inside]]:
		var part: float = layer[0]
		var w: float = wide * part
		var h: float = reach * part
		_flat(to, worn([at + Vector2(-w * 0.3, 0.6), at + Vector2(-w * 0.56, -h * 0.26),
			at + Vector2(-w * 0.34 + lean * w * 0.4, -h * 0.55), at + Vector2(-w * 0.3 + lean * w, -h * 0.8),
			at + Vector2(-w * 0.04 + lean * w * 0.7, -h * 0.66), at + Vector2(w * 0.1 + lean * w * 1.6, -h * 1.06),
			at + Vector2(w * 0.38 + lean * w * 0.5, -h * 0.56), at + Vector2(w * 0.56, -h * 0.24),
			at + Vector2(w * 0.3, 0.6)], 1), layer[1])


## The pot the embers are kept in, 24 wide, with its feet at `at`.
static func pot(to: RID, at: Vector2) -> void:
	var clay := Color(0.33, 0.27, 0.31)
	for foot: float in [-7.0, 0.0, 7.0]:
		_flat(to, [at + Vector2(foot - 1.6, -4.0), at + Vector2(foot + 1.6, -4.0),
			at + Vector2(foot * 1.12 + 0.9, 0.3), at + Vector2(foot * 1.12 - 0.9, 0.2)], Paper.INK)
	Paper.piece(to, worn([at + Vector2(-11.0, -12.2), at + Vector2(11.2, -12.6), at + Vector2(9.6, -6.4),
		at + Vector2(5.0, -2.6), at + Vector2(-5.2, -2.4), at + Vector2(-9.8, -6.6)], 1), clay, 1.2)
	Paper.stroke(to, at + Vector2(-11.8, -12.4), at + Vector2(11.0, -12.8), 2.6, Paper.INK, 4)
	RenderingServer.canvas_item_add_polyline(to, PackedVector2Array([at + Vector2(-7.6, -8.4),
		at + Vector2(-3.8, -6.4), at + Vector2(0.0, -8.2), at + Vector2(3.8, -6.4), at + Vector2(7.6, -8.6)]),
		PackedColorArray([Color(Paper.OCHRE, 0.9)]), 1.0, true)


## A firework rocket lying on its side, its nose at the right, 17 long.
static func rocket(to: RID, at: Vector2, lit: bool) -> void:
	var shell: Color = Paper.VERMILION if lit else Paper.ASH
	RenderingServer.canvas_item_add_line(to, at + Vector2(-9.0, 1.4), at + Vector2(3.0, 0.6), Paper.INK, 1.1, true)
	Paper.piece(to, [at + Vector2(-4.0, -3.1), at + Vector2(5.0, -3.5), at + Vector2(5.2, 3.1),
		at + Vector2(-3.8, 3.3)], shell, 1.0)
	_flat(to, [at + Vector2(-1.2, -3.2), at + Vector2(0.8, -3.3), at + Vector2(1.0, 3.2), at + Vector2(-1.0, 3.2)],
		Paper.HANJI)
	Paper.piece(to, [at + Vector2(4.6, -4.4), at + Vector2(10.6, -0.4), at + Vector2(4.9, 4.1)],
		Paper.OCHRE if lit else Paper.ASH.darkened(0.15), 0.8)


## A spirit the size of a letter.
static func spirit(to: RID, at: Vector2, big: float = 1.0) -> void:
	var cut: Array = []
	for corner: Vector2 in [Vector2(-4.2, 4.4), Vector2(-4.4, -2.0), Vector2(-2.2, -5.2), Vector2(2.0, -5.3),
			Vector2(4.4, -2.2), Vector2(4.4, 4.6), Vector2(2.4, 3.0), Vector2(0.2, 5.0), Vector2(-2.0, 3.0)]:
		cut.append(at + corner * big)
	Paper.piece(to, worn(cut, 1), Color(0.46, 0.4, 0.55), 0.8)
	for eye: float in [-1.6, 1.7]:
		RenderingServer.canvas_item_add_circle(to, at + Vector2(eye, -1.2) * big, 0.95 * big, Paper.PULP, true)


## The moon of the dash with the rabbit leaping over it. `full` 0..1 is how much of it is lit.
static func rabbit_moon(to: RID, at: Vector2, radius: float, full: float) -> void:
	Paper.piece(to, round_piece(at, radius * 1.09, 3), Paper.INK, 2.2)
	Paper.piece(to, round_piece(at, radius, 5), Paper.NIGHT.lightened(0.12), 0.0)
	var moon := Color(1.0, 0.93, 0.7)
	if full >= 1.0:
		Paper.piece(to, round_piece(at, radius, 5), moon, 0.0)
	elif full > 0.02:
		var shape := PackedVector2Array()
		var bulge: float = 1.0 - 2.0 * full
		for step in 21:
			var turn: float = -PI * 0.5 + PI * float(step) / 20.0
			shape.append(at + Vector2(cos(turn), sin(turn)) * radius * 0.98)
		for step in range(19, 0, -1):
			var turn: float = -PI * 0.5 + PI * float(step) / 20.0
			shape.append(at + Vector2(cos(turn) * bulge, sin(turn)) * radius * 0.98)
		_flat(to, shape, Color(moon, 0.75))
	var ink: Color = Paper.INK if full >= 1.0 else Color(Paper.INK, 0.8)
	var share: float = radius * 1.42 / 100.0
	_flat(to, Transform2D(-0.12, Vector2.ONE * share, 0.0, at) * Transform2D(0.0, Vector2(-49.0, -49.0)) * worn(RABBIT, 2), ink)
	RenderingServer.canvas_item_add_circle(to, at + (Vector2(85.0, 41.0) - Vector2(49.0, 49.0)).rotated(-0.12) * share,
		maxf(radius * 0.045, 0.7), moon, true)


## What a hero saves up for the finisher, about 30 across. The names are those of `StageShots.GUARDS`.
static func charm(to: RID, what: String, at: Vector2, big: float, colour: Color, lit: bool) -> void:
	var lean := Transform2D(0.7, Vector2.ONE * big, 0.0, at)
	var grip: Color = Paper.OCHRE if lit else Paper.ASH.darkened(0.35)
	match what:
		"lantern":
			lantern(to, at + Vector2(0.0, -16.0) * big, lit, 0.0, 1.0, big * 1.7)
		"fan":
			var leaf := PackedVector2Array([Vector2(0.0, 13.0)])
			for step in 9:
				leaf.append(Vector2(0.0, 13.0) + Vector2.from_angle(-PI * 0.5 + (float(step) / 8.0 - 0.5) * 2.1)
					* (25.0 if step % 2 == 0 else 23.4))
			var fan := Transform2D(0.16, Vector2.ONE * big, 0.0, at)
			Paper.piece(to, fan * leaf, colour, 1.2)
			for step in 5:
				var rib: Vector2 = Vector2.from_angle(-PI * 0.5 + (float(step) / 4.0 - 0.5) * 1.8) * 22.0
				RenderingServer.canvas_item_add_line(to, fan * Vector2(0.0, 13.0), fan * (Vector2(0.0, 13.0) + rib),
					Color(Paper.INK, 0.55), 1.0, true)
			RenderingServer.canvas_item_add_circle(to, fan * Vector2(0.0, 12.0), 2.6 * big, grip, true)
		"shield":
			var upright := Transform2D(0.0, Vector2.ONE * big, 0.0, at)
			Paper.piece(to, upright * worn([Vector2(-13.0, -12.0), Vector2(0.0, -15.5), Vector2(13.0, -12.0),
				Vector2(11.5, 4.0), Vector2(0.0, 16.0), Vector2(-11.5, 4.0)], 1), colour, 1.2)
			_flat(to, upright * PackedVector2Array([Vector2(-1.8, -12.6), Vector2(1.8, -12.6), Vector2(1.6, 11.6),
				Vector2(-1.6, 11.6)]), grip)
			_flat(to, upright * PackedVector2Array([Vector2(-11.0, -5.4), Vector2(11.0, -5.4), Vector2(10.8, -2.0),
				Vector2(-10.8, -2.0)]), grip)
		"dark_moon":
			Paper.piece(to, round_piece(at, 14.0 * big, 7), colour, 1.2)
			_flat(to, round_piece(at + Vector2(3.4, -2.2) * big, 11.4 * big, 8), Paper.INK)
		"star":
			var points := PackedVector2Array()
			for step in 10:
				points.append(Vector2.from_angle(-PI * 0.5 + TAU * float(step) / 10.0) * (16.5 if step % 2 == 0 else 7.6))
			Paper.piece(to, Transform2D(0.12, Vector2.ONE * big, 0.0, at) * points, colour, 1.2)
		_:
			# A sword on its way up.
			Paper.piece(to, lean * PackedVector2Array([Vector2(0.0, -20.0), Vector2(3.9, -14.0), Vector2(3.5, 6.0),
				Vector2(-3.5, 6.0), Vector2(-3.9, -14.0)]), colour, 1.2)
			RenderingServer.canvas_item_add_line(to, lean * Vector2(0.0, -15.0), lean * Vector2(0.0, 4.0),
				Color(Paper.INK, 0.35), 1.0, true)
			_flat(to, lean * PackedVector2Array([Vector2(-8.0, 5.4), Vector2(8.0, 5.4), Vector2(7.2, 9.0),
				Vector2(-7.2, 9.0)]), grip)
			_flat(to, lean * PackedVector2Array([Vector2(-2.0, 9.0), Vector2(2.0, 9.0), Vector2(2.4, 17.0),
				Vector2(-2.4, 17.0)]), Paper.INK)


static func _flat(to: RID, shape: PackedVector2Array, color: Color) -> void:
	RenderingServer.canvas_item_add_polygon(to, shape, PackedColorArray([color]))
