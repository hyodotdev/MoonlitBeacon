class_name StandingFigure
extends Node2D
## A figure of the 3D view that stands in a painted room, with its soles on this node.

## The sheet around the body, and the part of its height the body fills. Room for a long weapon.
const SHEET: Vector2 = Vector2(96.0, 72.0)
const BODY: float = 0.54
const SHADOW: Color = Color(0.03, 0.03, 0.08, 0.34)

var view: FigureView = null
var _sprite: Sprite2D = null
var _tall: float = 36.0


func _init(tall: float = 36.0) -> void:
	_tall = tall
	view = FigureView.new(SHEET, BODY)
	add_child(view)
	_sprite = Sprite2D.new()
	_sprite.name = "Figure"
	_sprite.texture = view.get_texture()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sprite.light_mask = 0
	_sprite.scale = Vector2.ONE * tall / (SHEET.y * BODY * FigureView.FINE)
	_sprite.offset = Vector2(0.0, -SHEET.y * FigureView.FINE * (0.5 - FigureView.UNDER))
	add_child(_sprite)


## The room the body takes up, around the soles.
func body_box() -> Rect2:
	return Rect2(-_tall * 0.36, -_tall, _tall * 0.72, _tall)


func _draw() -> void:
	draw_set_transform(Vector2(1.5, -0.5), 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, _tall * 0.29, Color(SHADOW, SHADOW.a * 0.6), true, -1.0, true)
	draw_circle(Vector2.ZERO, _tall * 0.21, SHADOW, true, -1.0, true)
