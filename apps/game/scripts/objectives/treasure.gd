class_name Treasure
extends Detour

## A small chest that turns up now and then while the night goes on. Stand by it for a moment and it
## springs open. Unlike the large one of a `Detour` it wakes nobody: it is there to be glad about.
##
## What is inside is the arena's business (`Treasures`).

const LITTLE_REACH: float = 34.0
const LITTLE_SECONDS: float = 0.5
## An emptied one is gone from the picture by then; its node goes a little later.
const GONE_SECONDS: float = 0.4


func _init() -> void:
	super()
	name = "Treasure"
	add_to_group(&"treasures")


## It hops out of the ground where it is going to stand.
func pop_up() -> void:
	_pose.scale = Vector2(0.2, 0.2)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_pose, "scale", Vector2(0.86, 1.22), 0.16)
	_tween.tween_property(_pose, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _reach() -> float:
	return LITTLE_REACH


func _seconds() -> float:
	return LITTLE_SECONDS


func _open() -> void:
	super()
	_tween.tween_interval(GONE_SECONDS)
	_tween.tween_callback(queue_free)
