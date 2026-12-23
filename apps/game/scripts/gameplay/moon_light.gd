class_name MoonLight
extends RefCounted

## The lights a relic, a dash or an awakening leaves, drawn from one small sheet.
##
## They used to be arcs and polygons, which showed as hard steps beside the painted heroes.
## The sheet is baked by `tools/build_world_assets.py`: white, so the caller gives the colour,
## except for the orb, which is a small moon. Whoever draws needs a linear texture filter.

const SHEET: Texture2D = preload("res://assets/custom/items/fx/moon_light.png")
const CELL: float = 256.0
## One painted head a hero, in the order of `Hero.AttackProfile`, flying to the right.
const SEEDS: Texture2D = preload("res://assets/custom/items/projectiles/moon_seeds.png")
const SEED_CELL: float = 64.0
## Where the ring runs, as a share of half a cell.
const EDGE: float = 0.8

enum Shape { ORB, RING, CURL, BURST, STREAK, GLOW }


## A small moon whose body, without its glow, is `radius` wide.
static func orb(canvas: CanvasItem, at: Vector2, radius: float, tint: Color = Color.WHITE) -> void:
	_stamp(canvas, Shape.ORB, at, radius / 0.54, 0.0, tint)


## A ring of light at exactly `radius`.
static func ring(canvas: CanvasItem, at: Vector2, radius: float, tint: Color) -> void:
	_stamp(canvas, Shape.RING, at, radius / EDGE, 0.0, tint)


## Light running round a circle, its head at `angle`. `turn` 1 runs clockwise, -1 the other way.
static func curl(
	canvas: CanvasItem, at: Vector2, radius: float, angle: float, tint: Color, turn: float = 1.0
) -> void:
	_stamp(canvas, Shape.CURL, at, radius / EDGE, angle, tint, Vector2(1.0, turn))


## Light that swells out to `radius` and is spent there: no line round it.
static func swell(canvas: CanvasItem, at: Vector2, radius: float, tint: Color) -> void:
	glow(canvas, at, radius * 1.3, Color(tint, tint.a * 0.5))
	ring(canvas, at, radius, Color(tint, tint.a * 0.22))


## Twelve rays that end at `radius`.
static func burst(
	canvas: CanvasItem, at: Vector2, radius: float, tint: Color, angle: float = 0.0
) -> void:
	_stamp(canvas, Shape.BURST, at, radius / EDGE, angle, tint)


## A stroke of light from `from` that brightens towards `to`.
static func streak(
	canvas: CanvasItem, from: Vector2, to: Vector2, width: float, tint: Color
) -> void:
	var along: Vector2 = to - from
	if along.length() < 0.5:
		return
	_stamp(canvas, Shape.STREAK, (from + to) * 0.5, along.length() * 0.5 / 0.9, along.angle(), tint,
		Vector2(1.0, width / along.length()))


## A soft round of light that is gone at `radius`, or of shadow if the tint is dark. `flat` lays it on the floor.
static func glow(canvas: CanvasItem, at: Vector2, radius: float, tint: Color, flat: float = 1.0) -> void:
	_stamp(canvas, Shape.GLOW, at, radius, 0.0, tint, Vector2(1.0, flat))


## The small ink-rimmed shape of a hero's own light: a drop, a crescent, a gem, shot, a sun, a star.
static func seed_of(
	canvas: CanvasItem, profile: Hero.AttackProfile, at: Vector2, radius: float, angle: float,
	tint: Color
) -> void:
	canvas.draw_set_transform(at, angle)
	canvas.draw_texture_rect_region(SEEDS, Rect2(-radius, -radius, radius * 2.0, radius * 2.0),
		Rect2(float(profile) * SEED_CELL, 0.0, SEED_CELL, SEED_CELL), tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func _stamp(
	canvas: CanvasItem, shape: Shape, at: Vector2, half: float, angle: float, tint: Color,
	stretch: Vector2 = Vector2.ONE
) -> void:
	# A pixel in from the cell's sides, so a neighbour never shows.
	var from := Rect2(float(shape) * CELL + 1.0, 1.0, CELL - 2.0, CELL - 2.0)
	# Most of these are round and need no turning, and a volley draws a few hundred of them.
	if angle == 0.0 and stretch == Vector2.ONE:
		canvas.draw_texture_rect_region(
			SHEET, Rect2(at.x - half, at.y - half, half * 2.0, half * 2.0), from, tint)
		return
	canvas.draw_set_transform(at, angle, stretch)
	canvas.draw_texture_rect_region(SHEET, Rect2(-half, -half, half * 2.0, half * 2.0), from, tint)
	canvas.draw_set_transform(Vector2.ZERO)
