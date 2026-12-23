class_name MoonPhase
extends Control

## The moon over tonight, beside the name of the place.
##
## It is the story's own progress bar and its longest clue. It fills from the first night to the
## fifteenth and thins from the sixteenth to the thirtieth, a little every time a guardian falls, long
## before anyone in the story says why.

const LIT: Color = Color(1.0, 0.94, 0.74, 1.0)
const DARK: Color = Color(0.2, 0.22, 0.36, 0.9)
const RIM: Color = Color(1.0, 0.95, 0.82, 0.5)
const STEPS: int = 20

var night: int = 0:
	set(value):
		night = value
		visible = night > 0
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = night > 0


func _draw() -> void:
	var radius: float = minf(size.x, size.y) * 0.5 - 1.0
	var middle: Vector2 = size * 0.5
	var full: float = StoryNights.moon(night)
	draw_circle(middle, radius, DARK, true, -1.0, true)
	if full > 0.01:
		# The lit side is a half circle; the other edge is an ellipse that swings across it.
		var side: float = -1.0 if StoryNights.is_waning(night) else 1.0
		var bulge: float = 1.0 - 2.0 * full
		var shape: PackedVector2Array = PackedVector2Array()
		for step in STEPS + 1:
			var angle: float = -PI * 0.5 + PI * float(step) / float(STEPS)
			shape.append(middle + Vector2(cos(angle) * side, sin(angle)) * radius)
		for step in range(STEPS - 1, 0, -1):
			var angle: float = -PI * 0.5 + PI * float(step) / float(STEPS)
			shape.append(middle + Vector2(cos(angle) * side * bulge, sin(angle)) * radius)
		draw_colored_polygon(shape, LIT)
	draw_arc(middle, radius, 0.0, TAU, 32, RIM, 1.0, true)
