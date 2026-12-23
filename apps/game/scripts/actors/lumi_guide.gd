class_name LumiGuide
extends Node2D

## Lumi, the Lantern Keeper, standing by the lodge registry desk.
##
## The same figure that sits by the fire on the title. Her soles stay on this node; the room only
## multiplies its layout zoom on top. She turns toward the guest, talks with her hands while there
## are words on the screen, and otherwise breathes. She tends the desk and does not escort.

const FACING_FRONT: String = "front"
const FACING_REAR: String = "rear"
const FACING_LEFT: String = "left"
const FACING_RIGHT: String = "right"
## Turned a little towards the room, never flat from the side: her face always shows.
const TURNS: Dictionary = {
	FACING_FRONT: 0.0, FACING_REAR: PI, FACING_LEFT: -0.95, FACING_RIGHT: 0.95,
}

## World height at layout zoom 1.0: a touch taller than the heroes she greets.
const WORLD_HEIGHT: float = 38.0
## Face front while the hero stands this close to her center line.
const FRONT_DEAD_ZONE: float = 12.0

var _figure: StandingFigure = null
var _facing: String = FACING_FRONT
var _actor_scale: float = 1.0
## What she does while she looks to the front: "", talk, point, happy or worried.
var _mood: String = ""


func _ready() -> void:
	_figure = StandingFigure.new(WORLD_HEIGHT)
	_figure.name = &"Figure"
	add_child(_figure)
	_figure.view.show_person("lumi", false, Color.WHITE, ["talk"])
	set_facing(_facing)
	set_mood(_mood)
	scale = Vector2.ONE * _actor_scale


## Room layout zoom. The scene calls this on every relayout.
func set_actor_scale(actor_scale: float) -> void:
	_actor_scale = actor_scale
	scale = Vector2.ONE * actor_scale


func set_facing(facing: String) -> void:
	if not TURNS.has(facing):
		return
	_facing = facing
	if _figure != null:
		_figure.view.yaw = TURNS[facing]


## Talking, pointing, glad or worried.
func set_mood(mood: String) -> void:
	_mood = mood
	if _figure != null:
		_figure.view.figure.move("talk" if mood in ["talk", "point", "happy"] else "idle",
			1.25 if mood == "happy" else 1.0)


func mood() -> String:
	return _mood


## Current facing key: front, rear, left, or right.
func facing() -> String:
	return _facing


## Turn toward the hero's horizontal position: left past the dead zone,
## right past it, front while near. The keeper faces the room, never
## away from her guest.
func face_toward(hero_x: float) -> void:
	var delta: float = hero_x - position.x
	if delta < -FRONT_DEAD_ZONE:
		set_facing(FACING_LEFT)
	elif delta > FRONT_DEAD_ZONE:
		set_facing(FACING_RIGHT)
	else:
		set_facing(FACING_FRONT)


## The room her body takes up, in this node's own measure.
func body_box() -> Rect2:
	return _figure.body_box()
