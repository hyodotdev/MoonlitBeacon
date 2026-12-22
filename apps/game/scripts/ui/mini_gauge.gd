class_name MiniGauge
extends Control

## A small rounded bar: how far to the next streak nova, how near a guardian is to breaking.
## Drawn, not built, so it costs one node.

const INK: Color = Color(0.09, 0.07, 0.2, 0.8)

var _ratio: float = 0.0
var _tone: Color = Color.WHITE


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_ratio(ratio: float, tone: Color) -> void:
	ratio = clampf(ratio, 0.0, 1.0)
	if is_equal_approx(ratio, _ratio) and tone == _tone:
		return
	_ratio = ratio
	_tone = tone
	queue_redraw()


func get_ratio() -> float:
	return _ratio


func _draw() -> void:
	_pill(Rect2(Vector2.ZERO, size), INK)
	var inner := Rect2(Vector2.ONE, size - Vector2(2.0, 2.0))
	# Never narrower than its own round ends, so a first kill already shows.
	inner.size.x = maxf(inner.size.x * _ratio, inner.size.y)
	if _ratio > 0.0:
		_pill(inner, _tone)


func _pill(rect: Rect2, color: Color) -> void:
	var radius: float = rect.size.y * 0.5
	draw_circle(rect.position + Vector2(radius, radius), radius, color)
	draw_circle(rect.position + Vector2(rect.size.x - radius, radius), radius, color)
	draw_rect(Rect2(rect.position + Vector2(radius, 0.0),
		Vector2(rect.size.x - radius * 2.0, rect.size.y)), color)
