class_name PipRow
extends Control

## A short row of little rockets: how many the hero fires at once, and how near the next one is.

const TALL: float = 9.0
const WIDE: float = 5.0
const GAP: float = 3.0
const FULL: Color = Color(1.0, 0.8, 0.36)
const EMPTY: Color = Color(0.2, 0.22, 0.4, 0.9)
const EDGE: Color = Color(0.09, 0.07, 0.16)

var tone: Color = FULL
var _count: int = 0
var _most: int = 0
var _part: float = 0.0
var _brush: StyleBoxFlat = StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `part` is how far the next one has come, from 0 to 1.
func show_count(count: int, most: int, part: float) -> void:
	if count == _count and most == _most and is_equal_approx(part, _part):
		return
	_count = count
	_most = most
	_part = clampf(part, 0.0, 1.0)
	size = Vector2((WIDE + GAP) * float(most), TALL)
	queue_redraw()


func _draw() -> void:
	for index in _most:
		var bar := Rect2(float(index) * (WIDE + GAP), 0.0, WIDE, TALL)
		_pill(bar.grow(1.5), EDGE)
		_pill(bar, EMPTY)
		if index < _count:
			_pill(bar, tone)
			draw_circle(bar.position + Vector2(WIDE * 0.5, 2.8), 1.3, Color(1.0, 1.0, 1.0, 0.8))
		elif index == _count and _part > 0.0:
			# The next one fills from the foot up.
			_pill(bar.grow_individual(0.0, -TALL * (1.0 - _part), 0.0, 0.0), Color(tone, 0.6))


func _pill(rect: Rect2, color: Color) -> void:
	_brush.bg_color = color
	_brush.set_corner_radius_all(int(minf(rect.size.x, rect.size.y) * 0.5))
	draw_style_box(_brush, rect)
