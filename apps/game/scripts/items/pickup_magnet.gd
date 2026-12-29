class_name PickupMagnet
extends RefCounted

## When a thing on the ground is taken, and how far it reaches for the player.
##
## One rule for embers, dew and cores: **what is seen to touch is taken.** Each of them says how large
## it is drawn, and that is held against the drawn hero, from the feet to the top of the head, along
## the whole way the hero went since the last look. A dash covers ten pixels between two looks, so a
## test of the two ends alone would let small things slip through.
##
## Around that, each of them pulls toward the hero from a short range. The Star Magnet skill widens
## all of them at once, so the number lives in one place they all read. The arena sets it when a run
## starts and whenever the skill changes, and puts it back to 1 when it leaves.

static var scale: float = 1.0

## The drawn hero, measured from the feet.
const BODY: Rect2 = Rect2(-13.0, -48.0, 26.0, 51.0)
## Where a thing flies to.
const BODY_MIDDLE: Vector2 = Vector2(0.0, -17.0)
## Farther than this between two looks was no walk: a new room, or a hero put somewhere else.
const LEAP: float = 48.0


## Whether a thing drawn as `drawn` (around its own place) was touched while the feet went from `from`
## to `to`. Both are measured from the thing, so it may move as well.
static func touches(drawn: Rect2, from: Vector2, to: Vector2) -> bool:
	# The feet are inside this whenever the two pictures overlap.
	var room := Rect2(drawn.position - BODY.end, drawn.size + BODY.size)
	if room.has_point(to):
		return true
	var way: Vector2 = to - from
	if way.length_squared() > LEAP * LEAP:
		return false
	# The part of the way that lies between the left and the right edge, then the same up and down.
	var first: float = 0.0
	var last: float = 1.0
	for axis: int in 2:
		if is_zero_approx(way[axis]):
			if from[axis] < room.position[axis] or from[axis] > room.end[axis]:
				return false
			continue
		var one: float = (room.position[axis] - from[axis]) / way[axis]
		var other: float = (room.end[axis] - from[axis]) / way[axis]
		first = maxf(first, minf(one, other))
		last = minf(last, maxf(one, other))
	return first <= last


## How far `at` is from the middle line of the body that stands on `feet`.
static func gap(at: Vector2, feet: Vector2) -> float:
	return at.distance_to(Vector2(feet.x, clampf(at.y, feet.y + BODY.position.y, feet.y)))
