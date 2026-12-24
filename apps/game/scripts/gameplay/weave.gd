class_name Weave
extends RefCounted

## Dodging that strikes back.
##
## A bullet that brushes past without hitting is a graze. Each one quickens the hands for a moment and
## fills the ring at the hero's feet. When the ring is full the moon answers: every bullet near the hero
## turns round and flies at the spirits. So the best place in a storm of bullets is right beside them.

## Grazes for a full ring.
const FULL: float = 10.0
const MISSILE_WORTH: float = 3.0
## Blows come this much faster for each graze still felt, up to `MOST_HEAT` of them.
const HASTE: float = 0.07
const MOST_HEAT: int = 4
const HEAT_SECONDS: float = 1.6
## What the answer reaches, and how many shots it sends: a few even when nothing is in the air.
const RADIUS: float = 125.0
const LEAST_SHOTS: int = 6
const MOST_SHOTS: int = 16
## Blow of one returned bullet, in the measure of a skill.
const DAMAGE: float = 2.2
## A dash through the storm at the last moment turns what is this near.
const STEP_RADIUS: float = 72.0

var filled: float = 0.0
var heat: int = 0
var grazes: int = 0
var returns: int = 0
var _heat_left: float = 0.0


## Count one graze. Returns whether the ring is full now.
func graze(worth: float = 1.0) -> bool:
	grazes += 1
	heat = mini(heat + 1, MOST_HEAT)
	_heat_left = HEAT_SECONDS
	filled = minf(filled + worth / FULL, 1.0)
	return filled > 0.999


## Let the heat go. Returns whether it changed, so the rate of the blows can follow.
func tick(delta: float) -> bool:
	if heat <= 0:
		return false
	_heat_left -= delta
	if _heat_left > 0.0:
		return false
	heat = 0
	return true


func haste() -> float:
	return 1.0 - HASTE * float(heat)


func spend() -> void:
	filled = 0.0
	returns += 1


## A hit spills half of the ring.
func spill() -> void:
	filled *= 0.5
	heat = 0
