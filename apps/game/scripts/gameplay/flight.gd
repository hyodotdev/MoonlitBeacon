class_name Flight
extends RefCounted

## Everything that flies, and what it meets.
##
## The rules are worked out on the flat floor. What flies does so at one height over it, about
## where a hero's belt is, and its shadow runs along the floor below. A shot therefore meets a body
## where the two are *seen* to meet: the body stands up from its feet, so on the floor that is an
## oval round them, as wide as the body and as long as the body is tall.
##
## Before the 3D view the bodies were small and the shapes were circles at the feet. A shot from
## above then crossed a whole head before it counted.

## How far above the floor a shot flies, in map pixels as seen on the screen: at the middle of a hero. So a
## hero is hit where a shot's shadow meets the feet, and a lane painted on the floor is true for them.
const HEIGHT: float = 25.0

## The hero as a target of a small bullet: how far the oval round the feet reaches sideways and up and
## down. A little less than what is drawn, so every hit is one the eye has seen, and what only brushes
## the cloak is a graze (`GRAZE`).
const HERO_REACH: Vector2 = Vector2(9.0, 15.0)
## A shot that passes this much further out than a hit has brushed past.
const GRAZE: Vector2 = Vector2(13.0, 13.0)

## What is drawn of each body at its usual size: half its width, its lowest and its highest point
## above the feet, in map pixels. By the name of its sheet. `tests/test_flight.gd` holds the table
## against the models.
const BODIES: Dictionary = {
	"stalker": [10.0, 0.0, 23.0], "swarm": [13.0, 7.0, 25.0], "ember": [10.0, 0.0, 26.0],
	"wisp": [8.0, 4.0, 30.0], "weaver": [15.0, 6.0, 36.0], "caster": [13.0, 4.0, 36.0],
	"drifter": [12.0, 2.0, 31.0],
	"forest": [34.0, 0.0, 83.0], "forest_thorn": [35.0, 0.0, 85.0],
	"field": [36.0, 0.0, 73.0], "field_storm": [37.0, 0.0, 75.0],
	"camp": [25.0, 0.0, 50.0], "camp_siege": [26.0, 0.0, 51.0],
	"frost": [28.0, 0.0, 74.0], "frost_rime": [30.0, 0.0, 79.0],
	"marsh": [38.0, 0.0, 62.0], "marsh_glow": [40.0, 0.0, 66.0],
	"ruins": [40.0, 0.0, 101.0], "ruins_halo": [42.0, 0.0, 107.0],
}
const PLAIN: Array = [9.0, 0.0, 26.0]
## Ears, antlers and wing tips are not the body.
const BULK: float = 0.86

## True while the 3D view draws what flies; then nobody draws it flat.
static var staged: bool = false


## Middle and reach of the oval a shot meets, from the feet of a body `large` times its usual size.
static func body_at(sheet: String, large: float) -> Vector2:
	var box: Array = BODIES.get(sheet, PLAIN)
	return Vector2(0.0, HEIGHT - (float(box[1]) + float(box[2])) * 0.5 * large)


static func body_reach(sheet: String, large: float) -> Vector2:
	var box: Array = BODIES.get(sheet, PLAIN)
	return Vector2(float(box[0]), (float(box[2]) - float(box[1])) * 0.5) * large * BULK


## How far above the feet the middle of a body is seen: where a blow shows its mark.
static func body_middle(sheet: String, large: float) -> Vector2:
	var box: Array = BODIES.get(sheet, PLAIN)
	return Vector2(0.0, -(float(box[1]) + float(box[2])) * 0.5 * large)


## Half the width of the lane in which something `larger` than a small bullet hits a hero, for one that flies
## along `way`: a hero is taller than wide, so what comes from the side has more to hit.
static func lane(way: Vector2, larger: float = 0.0) -> float:
	var across: Vector2 = way.normalized().orthogonal() * (HERO_REACH + Vector2.ONE * larger)
	return across.length()


static func inside(at: Vector2, centre: Vector2, reach: Vector2) -> bool:
	var off: Vector2 = (at - centre) / reach
	return off.length_squared() <= 1.0


## Does the way `from` … `to` come into the oval?
static func meets(from: Vector2, to: Vector2, centre: Vector2, reach: Vector2) -> bool:
	return Geometry2D.get_closest_point_to_segment(
		Vector2.ZERO, (from - centre) / reach, (to - centre) / reach).length_squared() <= 1.0


## How near the feet of a spirit and of the hero come before they touch, sideways and up and down.
static func touch(sheet: String, large: float) -> Vector2:
	var box: Array = BODIES.get(sheet, PLAIN)
	var wide: float = float(box[0]) * large * 0.43 + 6.0
	return Vector2(wide, wide * 0.85)
