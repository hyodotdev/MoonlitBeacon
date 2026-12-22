class_name PlaceMotif
extends Node2D

## The small crafted memory that stands beside this zone's beacon.
##
## One node with one sprite, cut from the painted `places/motifs.png`: one picture a
## terrain, in `Expedition.TERRAINS` order. The arena moves it to each new beacon clearing
## asleep, and wakes it when the beacon burns. It adds no combat power and no collision: it
## only shows that restoring the beacon restored something that was already there.
##
## Two nodes total (this plus the sprite), reused across zones, so the
## late-game node budget barely notices it.

const SHEET: Texture2D = preload("res://assets/custom/world/places/motifs.png")
const CELL: float = 128.0
const DRAW_SCALE: float = 0.31
const ASLEEP: Color = Color(0.5, 0.56, 0.74)

var _sprite: Sprite2D = null
var _terrain: int = -1
var _lit: bool = false


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.name = &"Motif"
	_sprite.texture = SHEET
	_sprite.region_enabled = true
	_sprite.region_rect = Rect2(0, 0, CELL, CELL)
	_sprite.scale = Vector2.ONE * DRAW_SCALE
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sprite.modulate = ASLEEP
	add_child(_sprite)


## Point at this terrain's motif, dim. The arena calls this when the beacon
## for a new zone is placed.
func show_terrain(terrain: int) -> void:
	_terrain = terrain
	set_lit(false)


## Which terrain's motif is showing, or -1 before the first zone.
func terrain() -> int:
	return _terrain


func is_lit() -> bool:
	return _lit


## Light the motif (or dim it again). Lighting pops once so the restoration
## reads even if the player is already looking at the beacon.
func set_lit(lit: bool) -> void:
	_lit = lit
	if _sprite == null:
		return
	_sprite.region_rect.position.x = float(maxi(_terrain, 0)) * CELL
	_sprite.modulate = Color.WHITE if lit else ASLEEP
	if lit and is_inside_tree():
		_sprite.scale = Vector2.ONE * DRAW_SCALE * 1.3
		var pop: Tween = create_tween()
		pop.tween_property(_sprite, "scale", Vector2.ONE * DRAW_SCALE, 0.28) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
