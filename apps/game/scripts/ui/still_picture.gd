class_name StillPicture
extends SubViewport

## Keeps the picture of a control that seldom changes.
##
## Cut paper is many small shapes, and each of them is a draw call of its own. The face with its
## lanterns, the fuse, the finisher's button and the sheet of the map were half of all the draw calls
## of a night, sixty times a second, to show the same thing again. Now they are painted when they
## change, and laid down as one picture in between.
##
## The control calls `lay()` from its own `_draw()` and hands in the painting as a call that gets the
## canvas item to paint on.

## Room round the control for what hangs over its edge.
const ROOM: float = 14.0

static var _paint: ShaderMaterial = null

var _page := Node2D.new()
var _painter: Callable


func _init(owner: Control, painter: Callable) -> void:
	_painter = painter
	transparent_bg = true
	disable_3d = true
	gui_disable_input = true
	size_2d_override_stretch = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_page.position = Vector2.ONE * ROOM
	_page.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_page.draw.connect(_repaint)
	add_child(_page)
	owner.add_child(self, false, Node.INTERNAL_MODE_FRONT)
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://shaders/ui/still_picture.gdshader")
	owner.material = _paint


func _ready() -> void:
	get_tree().root.size_changed.connect((get_parent() as Control).queue_redraw)


## From the `_draw()` of the control: paint again, and show the picture.
func lay(on: Control) -> void:
	var room: Vector2 = (on.size + Vector2.ONE * ROOM * 2.0).ceil()
	var grain: float = maxf(on.get_viewport().get_screen_transform().get_scale().x, 1.0)
	size_2d_override = Vector2i(room)
	size = Vector2i((room * grain).ceil())
	_page.queue_redraw()
	on.draw_texture_rect(get_texture(), Rect2(-Vector2.ONE * ROOM, room), false)


func _repaint() -> void:
	_painter.call(_page)
	render_target_update_mode = SubViewport.UPDATE_ONCE
