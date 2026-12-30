class_name Treasures
extends Node

## When a small chest turns up, where it stands, and what is in it.
##
## Up to 5.4.0 there was one find in a place, and only every third of them was a chest, so a whole
## night could go by without opening one. Now one hops out of the ground every now and then, close
## enough to see and far enough to have to go there. Nothing in it is new: it is what a hero picks up
## anyway, chosen by what would help just now.

signal turned_up(chest: Treasure)
signal opened(at: Vector2)

enum Inside { HEART, FIREWORK, BLADES, GOLD, BURST }

## Seconds of fighting before the first one, and from one to the next.
const FIRST: float = 16.0
const EVERY: Vector2 = Vector2(32.0, 46.0)
## A new place has one soon.
const NEW_PLACE: float = 11.0
## More than this many never wait at once.
const MOST: int = 2
## How far from the hero it stands: in the picture or just outside.
const NEAR: float = 120.0
const FAR: float = 250.0
## Room it leaves around whatever else there is to stand by.
const APART: float = 90.0

var left: float = FIRST
var dice := RandomNumberGenerator.new()
## How many have been opened tonight.
var count: int = 0


func start(run_seed: int) -> void:
	dice.seed = hash([run_seed, "treasure"])


## The ones that are still shut.
func shut() -> Array[Treasure]:
	var found: Array[Treasure] = []
	for child: Node in get_children():
		if child is Treasure and (child as Treasure).beckons() and not child.is_queued_for_deletion():
			found.append(child)
	return found


## One tick of a night in which chests may turn up. `taken` are the places that are kept free.
func tick(delta: float, room: Room, hero: Node2D, taken: Array[Vector2]) -> void:
	left -= delta
	if left > 0.0:
		return
	# Whoever leaves two standing gets the third once there is room for it.
	if shut().size() >= MOST:
		left = 5.0
		return
	var at: Vector2 = spot(room, hero.position, taken)
	if at == Vector2.INF:
		left = 2.0
		return
	left = dice.randf_range(EVERY.x, EVERY.y)
	var chest: Treasure = put(at, hero)
	chest.pop_up()
	turned_up.emit(chest)


func put(at: Vector2, hero: Node2D) -> Treasure:
	var chest := Treasure.new()
	chest.resolved.connect(func(_kind: Detour.Kind, where: Vector2) -> void: _on_opened(where))
	add_child(chest)
	chest.stand(Detour.Kind.CHEST, at, hero)
	return chest


## Open ground around the hero, clear of everything in `taken`. `INF` if there is none just now.
func spot(room: Room, hero: Vector2, taken: Array[Vector2]) -> Vector2:
	var others: Array[Vector2] = taken.duplicate()
	for chest: Treasure in shut():
		others.append(chest.position)
	for attempt in 14:
		var way := Vector2.from_angle(dice.randf() * TAU)
		var at: Vector2 = room.nearest_clear(
			room.clamp_to_play(hero + way * dice.randf_range(NEAR, FAR)), 20.0)
		if at.distance_to(hero) < NEAR * 0.8:
			continue
		if others.all(func(other: Vector2) -> bool: return other.distance_to(at) >= APART):
			return at
	return Vector2.INF


## What is in it. `wants` says how much each thing would help, nothing for what cannot be used.
func choose(wants: Dictionary) -> Inside:
	var whole: float = 0.0
	for worth: float in wants.values():
		whole += maxf(worth, 0.0)
	var mark: float = dice.randf() * whole
	for inside: Inside in wants:
		mark -= maxf(float(wants[inside]), 0.0)
		if mark < 0.0:
			return inside
	return Inside.GOLD


## A gate was crossed or the night is new: the ones left behind are gone.
func clear(wait: float = NEW_PLACE) -> void:
	for child: Node in get_children():
		child.queue_free()
	left = minf(left, wait)


func hold_still(value: bool) -> void:
	for chest: Treasure in shut():
		chest.hold_still(value)


## Where they stand and how long until the next, for the save.
func kept() -> Dictionary:
	var spots: Array = []
	for chest: Treasure in shut():
		spots.append([chest.position.x, chest.position.y])
	return {"at": spots, "left": maxf(left, 0.0)}


func _on_opened(at: Vector2) -> void:
	count += 1
	opened.emit(at)
