class_name LessonArt
extends RefCounted

## The little cut-outs beside the words of a lesson, on the card (`LessonCard`) and in the book of the
## pause (`LessonBook`). Each fits a cell of `CELL`, whose middle is `at`, and is made of the pieces the
## interface itself is made of: what is explained looks like what is on the screen.

const CELL: float = 62.0
const PINK: Color = Color(1.0, 0.32, 0.62)
const SKIN: Color = Color(1.0, 0.86, 0.7)
const STONE: Color = Color(0.5, 0.47, 0.55)
const WOOD: Color = Color(0.62, 0.38, 0.24)
const MOON: Color = Color(1.0, 0.93, 0.7)
const HARE_BLUE: Color = Color(0.36, 0.42, 0.72)


## `guard` is what circles this hero (`StageShots.GUARDS`), `tone` its colour.
static func paint(on: CanvasItem, key: String, at: Vector2, clock: float, guard: String, tone: Color) -> void:
	var to: RID = on.get_canvas_item()
	var beat: int = int(clock * 6.0)
	match key:
		"move":
			_walk(to, at, clock)
		"map":
			Paper.lay(to, Rect2(at - Vector2(27.0, 20.0), Vector2(54.0, 40.0)), Paper.JADE, Paper.Edge.CUT, 5, 1.6)
			Paper.stroke(to, at + Vector2(-22.0, 8.0), at + Vector2(18.0, -6.0), 4.0, Paper.STRAW, 3)
			_drop(to, at + Vector2(-14.0, 5.0), 4.0, Paper.INK)
			Cutout.flame(to, at + Vector2(13.0, 3.0), 17.0 + 3.0 * sin(clock * 7.0), 13.0, beat)
		"auto":
			Cutout.spirit(to, at + Vector2(13.0, -4.0), 3.2)
			var gone: float = fmod(clock * 0.9, 1.0)
			_charm(to, "sword", at + Vector2(-18.0, 8.0).lerp(Vector2(4.0, -2.0), gone), 0.95, tone)
		"dash":
			Cutout.rabbit_moon(to, at, 23.0, 1.0)
		"beacon":
			_beacon(to, at, beat, 1.0)
		"heart":
			Cutout.lantern(to, at + Vector2(-13.0, -20.0), true, 0.08 * sin(clock * 2.0), 1.0, 1.75)
			Cutout.lantern(to, at + Vector2(14.0, -14.0), false, 0.22 * sin(clock * 2.6), 1.0, 1.75)
		"ember":
			Cutout.pot(to, at + Vector2(0.0, 24.0))
			Cutout.flame(to, at + Vector2(0.0, 11.0), 27.0, 21.0, beat, Cutout.MOONFIRE_OUT, Cutout.MOONFIRE_IN)
		"core":
			on.draw_set_transform(Vector2.ZERO)
			for step in 5:
				var turn: float = clock * 1.4 + TAU * float(step) / 5.0
				RenderingServer.canvas_item_add_circle(to, at + Vector2.from_angle(turn) * 25.0, 1.9, Paper.OCHRE, true)
			_large_rocket(to, at)
		"chest":
			_chest(to, at, clock)
		"blade":
			for step in 4:
				var turn: float = clock * 1.5 + TAU * float(step) / 4.0
				_charm(to, guard, at + Vector2(cos(turn) * 25.0, sin(turn) * 16.0), 0.5, tone)
			_hero(to, at, 1.2)
		"unleash":
			Paper.piece(to, Cutout.round_piece(at, 27.0, 6), Paper.INK, 2.0)
			Paper.piece(to, Cutout.round_piece(at, 23.0, 9), Paper.VERMILION, 0.0)
			_charm(to, guard, at, 0.98 + 0.06 * sin(clock * 6.0), tone.lerp(Color.WHITE, 0.25))
		"gift":
			for step in 3:
				var lift: float = 5.0 if step == 1 else 0.0
				Paper.lay(to, Rect2(at + Vector2(-28.0 + 19.5 * float(step), -17.0 - lift), Vector2(17.0, 32.0)),
					[Paper.HANJI, Paper.OCHRE, Paper.HANJI][step], Paper.Edge.CUT, 11 + step, 1.6)
				_star(to, at + Vector2(-19.5 + 19.5 * float(step), -2.0 - lift), 5.6,
					[Paper.JADE, Paper.VERMILION, HARE_BLUE][step])
		"gate":
			Paper.piece(to, Cutout.round_piece(at, 27.0, 4), STONE, 2.0)
			Paper.piece(to, Cutout.round_piece(at, 19.5, 8), Cutout.MOONFIRE_OUT.darkened(0.15), 0.0)
			for arm in 3:
				var swirl := PackedVector2Array()
				for step in 12:
					var turn: float = clock * 1.8 + TAU * float(arm) / 3.0 + float(step) * 0.26
					swirl.append(at + Vector2.from_angle(turn) * float(step) * 1.5)
				RenderingServer.canvas_item_add_polyline(to, swirl, PackedColorArray([Cutout.MOONFIRE_IN]), 1.9, true)
		"guardian":
			for side: float in [-1.0, 1.0]:
				Paper.piece(to, PackedVector2Array([at + Vector2(side * 6.0, -15.0), at + Vector2(side * 17.0, -27.0),
					at + Vector2(side * 15.0, -10.0)]), Paper.OCHRE, 1.2)
			Cutout.spirit(to, at + Vector2(0.0, 4.0), 4.5 + 0.12 * sin(clock * 4.0))
		"graze":
			_hero(to, at + Vector2(-10.0, 5.0), 1.7)
			var fly: float = fmod(clock * 0.7, 1.0)
			_drop(to, at + Vector2(14.0, lerpf(-24.0, 24.0, fly)), 6.4, PINK)
		"solo":
			Cutout.spirit(to, at, 2.4)
			for step in 7:
				var turn: float = TAU * float(step) / 7.0 + clock * 0.4
				_drop(to, at + Vector2.from_angle(turn) * (18.0 + fmod(clock * 9.0, 9.0)), 3.0, PINK)
		"toss":
			var down: float = fmod(clock * 0.8, 1.0)
			Paper.piece(to, Cutout.round_piece(at + Vector2(0.0, 19.0), 9.0 + 9.0 * down, 3, 1.5), Color(Paper.INK, 0.62), 0.0)
			_drop(to, at + Vector2(0.0, lerpf(-26.0, 15.0, down * down)), 6.4, PINK)
		"nova":
			for step in 9:
				var out: Vector2 = Vector2.from_angle(TAU * float(step) / 9.0 + 0.2)
				var far: float = 23.0 + 5.0 * sin(clock * 5.0)
				Paper.piece(to, PackedVector2Array([at + out.rotated(0.24) * 11.0, at + out * far,
					at + out.rotated(-0.24) * 11.0]), Paper.OCHRE, 0.8)
			Paper.piece(to, Cutout.round_piece(at, 13.0, 5), MOON, 1.0)
		"moonstep":
			_drop(to, at + Vector2(-20.0, -14.0), 5.0, PINK)
			_drop(to, at + Vector2(-26.0, 8.0), 4.0, PINK)
			Cutout.rabbit_moon(to, at + Vector2(6.0, 2.0), 20.0, 1.0)
		"break":
			Cutout.spirit(to, at + Vector2(0.0, 9.0), 3.5)
			for step in 3:
				var turn: float = clock * 3.2 + TAU * float(step) / 3.0
				_star(to, at + Vector2(cos(turn) * 19.0, -15.0 + sin(turn) * 5.0), 5.4, Paper.OCHRE)


## The thumb, and the stick that comes to it.
static func _walk(to: RID, at: Vector2, clock: float) -> void:
	var push: float = smoothstep(0.15, 0.55, fmod(clock * 0.55, 1.0)) - smoothstep(0.88, 1.0, fmod(clock * 0.55, 1.0))
	var knob: Vector2 = at + Vector2(-6.0, -4.0) + Vector2(14.0, -7.0) * push
	Paper.piece(to, Cutout.round_piece(at + Vector2(-6.0, -4.0), 22.0, 2), Color(Paper.NIGHT.lightened(0.28), 0.55), 0.0)
	Paper.piece(to, Cutout.round_piece(knob, 10.0, 4), MOON, 1.4)
	var thumb := PackedVector2Array([Vector2(-6.0, -2.0), Vector2(-3.4, -6.4), Vector2(2.6, -6.6), Vector2(6.2, -2.4),
		Vector2(9.0, 10.0), Vector2(17.0, 22.0), Vector2(7.0, 28.0), Vector2(-2.6, 14.0)])
	Paper.piece(to, Transform2D(-0.35, knob + Vector2(2.0, 4.0)) * Cutout.worn(thumb, 2), SKIN, 1.6)
	var nail := PackedVector2Array([Vector2(-2.8, -2.6), Vector2(2.4, -3.2), Vector2(3.4, 1.0), Vector2(-2.0, 1.8)])
	Paper.piece(to, Transform2D(-0.35, knob + Vector2(2.0, 4.0)) * Cutout.worn(nail, 1), SKIN.lightened(0.45), 0.0)


static func _beacon(to: RID, at: Vector2, beat: int, burning: float) -> void:
	Cutout.flame(to, at + Vector2(0.0, 5.0), 33.0 * burning, 23.0, beat)
	Paper.piece(to, PackedVector2Array([at + Vector2(-17.0, 2.0), at + Vector2(17.4, 1.4), at + Vector2(13.6, 24.0),
		at + Vector2(-13.8, 24.4)]), STONE, 2.0)
	for mark: Array in [[-13.0, 9.0, 11.0], [2.0, 8.6, 10.0], [-8.0, 16.4, 14.0]]:
		RenderingServer.canvas_item_add_line(to, at + Vector2(mark[0], mark[1]),
			at + Vector2(float(mark[0]) + float(mark[2]), mark[1]), Color(Paper.INK, 0.45), 1.1, true)


## A chest that cannot keep its lid down, and what is in it.
static func _chest(to: RID, at: Vector2, clock: float) -> void:
	var up: float = 3.0 + 3.0 * absf(sin(clock * 3.0))
	Paper.piece(to, Cutout.round_piece(at + Vector2(0.0, 1.0), 19.0, 4), Color(MOON, 0.5), 0.0)
	_star(to, at + Vector2(-9.0, -4.0 - up), 6.0, Paper.OCHRE)
	Cutout.flame(to, at + Vector2(9.0, 1.0 - up), 15.0, 11.0, int(clock * 6.0))
	Paper.piece(to, PackedVector2Array([at + Vector2(-22.0, 3.0), at + Vector2(22.4, 2.6), at + Vector2(20.0, 23.0),
		at + Vector2(-19.6, 23.4)]), WOOD, 2.0)
	var lid := Transform2D(-0.12, at + Vector2(0.0, -12.0 - up))
	Paper.piece(to, lid * PackedVector2Array([Vector2(-22.0, 5.0), Vector2(-19.0, -5.0), Vector2(-9.0, -9.6),
		Vector2(9.6, -9.4), Vector2(19.4, -4.6), Vector2(22.0, 5.4)]), WOOD.lightened(0.12), 2.0)
	for side: float in [-1.0, 1.0]:
		Paper.piece(to, PackedVector2Array([at + Vector2(side * 14.0 - 2.4, 2.8), at + Vector2(side * 14.0 + 2.4, 2.8),
			at + Vector2(side * 13.0 + 2.2, 23.0), at + Vector2(side * 13.0 - 2.2, 23.0)]), Paper.OCHRE, 0.0)
	Paper.piece(to, Cutout.round_piece(at + Vector2(0.0, 8.0), 4.4, 2), Paper.OCHRE, 1.0)


## Whoever plays: a round head with a tuft, and no face.
static func _hero(to: RID, at: Vector2, big: float = 1.0) -> void:
	var here := Transform2D(0.0, Vector2.ONE * big, 0.0, at)
	Paper.piece(to, here * PackedVector2Array([Vector2(-6.4, 11.0), Vector2(-3.6, 0.0), Vector2(3.8, 0.0),
		Vector2(6.8, 11.2)]), HARE_BLUE.darkened(0.2), 1.2)
	Paper.piece(to, Cutout.round_piece(here * Vector2(0.0, -4.0), 7.6 * big, 3), HARE_BLUE, 1.0)
	Paper.piece(to, here * PackedVector2Array([Vector2(-1.4, -10.6), Vector2(2.6, -16.4), Vector2(3.0, -10.0)]),
		HARE_BLUE, 0.0)


static func _large_rocket(to: RID, at: Vector2) -> void:
	# `Cutout.rocket` lies on its side and is the size of a letter; here it is held up to the light.
	var lean := Transform2D(-0.7, Vector2.ONE * 2.1, 0.0, at)
	RenderingServer.canvas_item_add_line(to, lean * Vector2(-10.0, 1.2), lean * Vector2(2.0, 0.6), Paper.INK, 2.2, true)
	Paper.piece(to, lean * PackedVector2Array([Vector2(-4.0, -3.1), Vector2(5.0, -3.5), Vector2(5.2, 3.1),
		Vector2(-3.8, 3.3)]), Paper.VERMILION, 1.4)
	Paper.piece(to, lean * PackedVector2Array([Vector2(-1.2, -3.2), Vector2(0.9, -3.3), Vector2(1.0, 3.2),
		Vector2(-1.0, 3.2)]), Paper.HANJI, 0.0)
	Paper.piece(to, lean * PackedVector2Array([Vector2(4.6, -4.4), Vector2(10.6, -0.4), Vector2(4.9, 4.1)]), Paper.OCHRE, 1.0)


static func _charm(to: RID, what: String, at: Vector2, big: float, tone: Color) -> void:
	Cutout.charm(to, what, at, big, tone, true)


static func _drop(to: RID, at: Vector2, radius: float, colour: Color) -> void:
	RenderingServer.canvas_item_add_circle(to, at, radius * 1.7, Color(colour, 0.24), true)
	Paper.piece(to, Cutout.round_piece(at, radius, 2), colour, 0.0)
	RenderingServer.canvas_item_add_circle(to, at, radius * 0.45, Color(1.0, 0.95, 0.97, 0.9), true)


static func _star(to: RID, at: Vector2, radius: float, colour: Color) -> void:
	var points := PackedVector2Array()
	for step in 10:
		points.append(at + Vector2.from_angle(-PI * 0.5 + TAU * float(step) / 10.0) * (radius if step % 2 == 0 else radius * 0.46))
	Paper.piece(to, points, colour, 0.8)
