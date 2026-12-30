class_name Impact
extends RefCounted

## How heavy a hit feels. Never how much it hurts.
##
## Damage, health and rates belong to the balance tables. This file only answers
## "how long does the body hold still, how far does it slide, how flat does it
## squash", so a familiar's spark, a sword and a cannon shell stop feeling like the
## same event with a different number.
##
## A weight travels beside `take_damage(amount, from)`, not inside it: `strike()`
## notes the weight, makes the ordinary two-argument call, and puts the note away.
## Anything that can be hit (a spirit, a test double) keeps its simple signature, and
## a caller that says nothing lands as SOLID.

enum Weight {
	LIGHT, ## a pellet, a homing light, the familiar's spark: many a second
	SOLID, ## a blade, a rifle shot
	HEAVY, ## a shell, a full moon, a comet, a moonstep strike
}

## The body holds still this long before it slides. The hold is what reads as weight.
const FREEZE_SECONDS: Array[float] = [0.025, 0.05, 0.085]
## Speed it leaves with, easing to nothing over the slide.
const PUSH_SPEED: Array[float] = [96.0, 150.0, 260.0]
const PUSH_SECONDS: Array[float] = [0.12, 0.17, 0.24]
## How far the picture squashes, 0 to 1.
const SQUASH: Array[float] = [0.14, 0.26, 0.4]
## How fast a beaten body is thrown.
const THROW_SPEED: Array[float] = [105.0, 165.0, 255.0]

## The weight of the hit being delivered right now.
static var current: Weight = Weight.SOLID


## Where a shot should meet this body, in the world. A spirit knows; a plain body is met at
## the height an ordinary spirit is.
static func body_centre(body: Node2D) -> Vector2:
	return body.to_global(body.call(&"hit_offset") if body.has_method(&"hit_offset")
		else Vector2(0, -6))


## How far that body reaches round the point, in the world.
static func body_radius(body: Node2D) -> float:
	if body.has_method(&"hit_radius"):
		return body.call(&"hit_radius")
	return 4.0 * maxf(absf(body.global_scale.x), absf(body.global_scale.y))


## How far a body reaches sideways and up and down round that point, for whatever flies (`Flight`).
static func body_reach(body: Node2D) -> Vector2:
	if body.has_method(&"hit_reach"):
		return body.call(&"hit_reach")
	return Vector2.ONE * body_radius(body)


## Whether a hit would do anything right now. For what is used up by a hit: a saved blade, a skill.
static func can_hurt(body: Node) -> bool:
	return body.call(&"is_attackable") \
		and not (body.has_method(&"is_shielded") and body.call(&"is_shielded"))


## How far a body stands from here, for a weapon's reach.
static func apart(body: Node2D, from: Vector2) -> float:
	if body.has_method(&"apart_from"):
		return body.call(&"apart_from", from)
	return body.global_position.distance_to(from)


static func strike(
		target: Node, damage: int, from: Vector2, weight: Weight = Weight.SOLID) -> void:
	# A blow may set off another before it is done (a chain, a burst): each gets its own weight
	# back afterwards.
	var before: Weight = current
	current = weight
	target.call(&"take_damage", damage, from)
	current = before
