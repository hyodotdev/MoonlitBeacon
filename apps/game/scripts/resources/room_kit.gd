class_name RoomKit
extends Resource

## The painted pieces of one place: three grounds and an atlas of objects.
##
## Written by `tools/pack_storybook_world.py`. Do not edit the `.tres` files by hand;
## change the table in that tool and bake again.

## Atlas pixels per world pixel.
const TEXELS: float = 3.0

## Roles whose pieces stop movement.
const SOLID: PackedStringArray = ["landmark", "tree", "block"]

@export var atlas: Texture2D = null
@export var ground: Texture2D = null
@export var road: Texture2D = null
@export var water: Texture2D = null

## `name: {region, foot, radius, role, light}`. `region` is in atlas pixels, `foot` is
## the point that touches the floor in world pixels from the piece's corner, `radius` the
## collision circle (0: walk through), `light` is `(dx, up, reach)` from the foot.
@export var pieces: Dictionary = {}


## Names of every piece with one of `roles`, in table order.
func names(roles: PackedStringArray) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for piece: String in pieces:
		if str(pieces[piece]["role"]) in roles:
			result.append(piece)
	return result


func has_piece(piece: String) -> bool:
	return pieces.has(piece)


func radius(piece: String) -> float:
	return float(pieces[piece]["radius"])


func role(piece: String) -> String:
	return str(pieces[piece]["role"])


## Size in world pixels.
func size(piece: String) -> Vector2:
	return (pieces[piece]["region"] as Rect2).size / TEXELS


func foot(piece: String) -> Vector2:
	return pieces[piece]["foot"] as Vector2


func light(piece: String) -> Vector3:
	return pieces[piece]["light"] as Vector3
