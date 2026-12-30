class_name BladeWave
extends RefCounted

## The crescent of moonlight a blade hero's swing sends on past the tip of the sword.
##
## A blade used to reach a spirit about to touch you and nothing else, so its hero ran in
## circles with a pack in tow and felled none of it. The swing still bites hardest up close;
## the crescent carries part of it to what is coming.
##
## Data, not a node. The arena moves it and judges the hits; `KillSparks` draws it from the
## same numbers, so what is seen is what cuts.

const SPEED: float = 340.0
## Share of the swing's damage.
const SHARE: float = 0.5
## However long the blade has grown, the crescent goes at most this far past its tip.
const FARTHEST: float = 84.0
## Half the width of the crescent: narrower than the widest swing.
const HALF_ARC: float = deg_to_rad(52.0)
## The scythe's own red, sent out as a ring, reads as an attack coming in: red on the floor is
## a warning in this game. Its wave is moonlit violet instead.
const ECLIPSE_COLOR: Color = Color(0.7, 0.52, 1.0)

var origin: Vector2
var angle: float
var half: float
var full_circle: bool
var start: float
var radius: float
var reach: float
var damage: int
var weight: Impact.Weight
var color: Color
## Instance ids already cut, by the blade itself or by this wave.
var _cut: Dictionary = {}


func spare(spirit: Node2D) -> void:
	_cut[spirit.get_instance_id()] = true


func is_spent() -> bool:
	return radius >= reach


func progress() -> float:
	return clampf((radius - start) / maxf(reach - start, 1.0), 0.0, 1.0)


## Run outward and cut what the edge passes. Returns how many it cut.
func advance(delta: float, spirits: Array) -> int:
	radius = minf(radius + SPEED * delta, reach)
	var count: int = 0
	for candidate: Variant in spirits.duplicate():
		if not is_instance_valid(candidate):
			continue
		var spirit: Node2D = candidate as Node2D
		if _cut.has(spirit.get_instance_id()) or not spirit.call("is_attackable"):
			continue
		var offset: Vector2 = spirit.global_position - origin
		var far: float = Impact.apart(spirit, origin)
		if far > radius:
			continue
		if not full_circle and absf(angle_difference(angle, offset.angle())) > half:
			continue
		# What stands behind the blade's own reach was missed by the blade: not the wave's to cut.
		if far < start - 12.0:
			continue
		spare(spirit)
		Impact.strike(spirit, damage, origin, weight)
		count += 1
	return count
