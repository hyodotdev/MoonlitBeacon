class_name MapSheet
extends Control

## The piece of paper the small map is drawn on, pinned to the corner of the screen. The name of the
## place stands at its head, the night is stamped over its corner, and the fires are kept count of
## along its foot.

const WIDE: float = 138.0
const PIN := Vector2(0.5, 0.0)
const FONT: Font = preload("res://assets/third_party/fonts/Galmuri11-Bold-Multilingual.tres")

## The night, or 0 for none.
var night: int = 0:
	set(value):
		if night != value:
			night = value
			queue_redraw()


var _still := StillPicture.new(self, _paint)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	_still.lay(self)


func _paint(page: Node2D) -> void:
	var to: RID = page.get_canvas_item()
	RenderingServer.canvas_item_add_set_transform(to, Transform2D(0.022, Vector2(1.0, -1.0)))
	Paper.lay(to, Rect2(Vector2(-2.0, 0.0), size + Vector2(2.0, 1.0)), Paper.OCHRE, Paper.Edge.CUT, 12, 3.0)
	RenderingServer.canvas_item_add_set_transform(to, Transform2D.IDENTITY)
	Paper.lay(to, Rect2(Vector2.ZERO, size), Paper.HANJI, Paper.Edge.TORN, 9, 1.6)
	if night > 0:
		_draw_stamp(page)


## The night on a red stamp that did not land straight.
func _draw_stamp(page: Node2D) -> void:
	var to: RID = page.get_canvas_item()
	var text: String = str(night)
	var at := Vector2(3.0, 9.0)
	RenderingServer.canvas_item_add_set_transform(to, Transform2D(-0.16, at))
	Paper.lay(to, Rect2(-12.0, -12.0, 24.0, 24.0), Paper.VERMILION, Paper.Edge.CUT, 15, 1.8)
	Paper.brushed_frame(to, Rect2(-9.4, -9.4, 18.8, 18.8), Color(Paper.PULP, 0.85), 1.0, 5)
	RenderingServer.canvas_item_add_set_transform(to, Transform2D.IDENTITY)
	var tall: int = 17 if text.length() < 2 else (15 if text.length() < 3 else 11)
	var width: float = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall).x
	page.draw_set_transform(at, -0.16)
	page.draw_string(FONT, Vector2(-width * 0.5, float(tall) * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall, Paper.PULP)
	page.draw_set_transform(Vector2.ZERO)
