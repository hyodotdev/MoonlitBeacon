class_name FuseRow
extends Control

## A rocket and its fuse: a knot for every firework the hero sends up at once.
##
## The glow creeps along the cord to the next knot as cores are picked up. With all of them tied the
## whole cord glows, and nothing has to say so.

const STEP: float = 8.6
const START: float = 5.0
const TALL: float = 14.0
const CORD: Color = Color(0.33, 0.27, 0.31)
const GLOW: Color = Color(1.0, 0.68, 0.24)

var _count: int = 0
var _most: int = 0
var _part: float = 0.0
var _still := StillPicture.new(self, _paint)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `part` is how far the next one has come, from 0 to 1.
func show_count(count: int, most: int, part: float) -> void:
	if count == _count and most == _most and is_equal_approx(part, _part):
		return
	_count = count
	_most = most
	_part = clampf(part, 0.0, 1.0)
	custom_minimum_size = Vector2(START + STEP * float(most) + 20.0, TALL)
	queue_redraw()


func _draw() -> void:
	_still.lay(self)


func _paint(page: Node2D) -> void:
	var to: RID = page.get_canvas_item()
	var burnt: float = float(_count) + (_part if _count < _most else 0.0)
	for layer: Array in [[4.4, Paper.INK, float(_most)], [2.0, CORD.lightened(0.25), float(_most)], [2.2, GLOW, burnt]]:
		var line := PackedVector2Array()
		var steps: int = maxi(int(float(layer[2]) * 4.0), 0)
		for step in steps + 1:
			line.append(_at(float(step) / 4.0))
		if line.size() > 1:
			RenderingServer.canvas_item_add_polyline(to, line, PackedColorArray([layer[1]]), layer[0], true)
	for index in _most:
		var at: Vector2 = _at(float(index) + 1.0)
		RenderingServer.canvas_item_add_circle(to, at, 3.5, Paper.INK, true)
		RenderingServer.canvas_item_add_circle(to, at, 2.4, GLOW if index < _count else CORD.lightened(0.18), true)
		if index < _count:
			RenderingServer.canvas_item_add_circle(to, at + Vector2(-0.6, -0.7), 0.9, Paper.PULP, true)
	Cutout.rocket(to, _at(float(_most)) + Vector2(10.0, 0.0), _count >= _most)


func _at(knot: float) -> Vector2:
	return Vector2(START + STEP * (knot - 0.5), TALL * 0.5 + 1.3 * sin(knot * 1.35))
