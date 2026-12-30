class_name WaySigns
extends RefCounted

## The signs of what there is to do: a gate, a crown, a star, each with its colour. The fire of a beacon
## is cut out of paper where it is drawn.
##
## Up to 5.2.0 they rode on arrows along the edge of the screen. The arrows were in the way of the
## fight, so the small map carries the signs alone and the next one blinks (`Minimap`).

enum Mark { NONE, BEACON, EXIT, GUARDIAN, FIND, CHEST }

## Beacons are gold, the exit teal, the guardian blood-red. The sign says the same without colour.
const BEACON_COLOR: Color = Color(1.0, 0.84, 0.48, 1)
const EXIT_COLOR: Color = Color(0.38, 0.94, 1.0, 1)
const GUARDIAN_COLOR: Color = Color(1.0, 0.44, 0.42, 1)

const CHEST: Texture2D = preload("res://assets/custom/ui/menu/chest.png")
const SHEET: Texture2D = preload("res://assets/custom/ui/compass.png")
const CELL: float = 96.0
const CELLS: Dictionary = {Mark.EXIT: 2, Mark.GUARDIAN: 3, Mark.FIND: 4}


static func stamp(canvas: CanvasItem, mark: Mark, at: Vector2, wide: float) -> void:
	if mark == Mark.CHEST:
		canvas.draw_texture_rect(CHEST, Rect2(at - Vector2.ONE * wide * 0.5, Vector2.ONE * wide), false)
		return
	canvas.draw_texture_rect_region(SHEET, Rect2(at - Vector2.ONE * wide * 0.5, Vector2.ONE * wide),
		Rect2(float(CELLS.get(mark, 4)) * CELL, 0.0, CELL, CELL))
