class_name PickupMagnet
extends RefCounted

## How far pickups reach for the player, as a multiple of their own reach.
##
## Embers, dew and cores each pull toward the player from a short range. The Star Magnet skill
## widens all of them at once, so the number lives in one place they all read. The arena sets it when
## a run starts and whenever the skill changes, and puts it back to 1 when it leaves.

static var scale: float = 1.0

## A hero stands up from the feet, and that is what a player sees touch a thing. Measured from the feet
## alone, a star against the chest was still too far away to be taken.
const BODY_TALL: float = 38.0
const BODY_MIDDLE: Vector2 = Vector2(0.0, -17.0)
## Touching the body is taking it.
const TOUCH: float = 12.0


## How far `at` is from the body that stands on `feet`.
static func gap(at: Vector2, feet: Vector2) -> float:
	return at.distance_to(Vector2(feet.x, clampf(at.y, feet.y - BODY_TALL, feet.y)))
