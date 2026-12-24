class_name StageFloor
extends SubViewport
## The warnings of the fight, taken off the screen and laid on the ground.
##
## They are flat drawings of the canvas, and the canvas lies over the whole 3D world: a red
## wedge would cover the hero standing in it. So they are drawn in here, from the same canvas
## and the same spot, and the ground wears the picture. Everyone then stands on it.

const LAYER: int = 1 << 10
## One pixel here for so many on the screen: the marks are soft, and a phone has many pixels.
const SHARE: float = 0.5


func _init() -> void:
	name = "Floor"
	transparent_bg = true
	disable_3d = true
	gui_disable_input = true
	canvas_cull_mask = LAYER
	render_target_update_mode = SubViewport.UPDATE_ALWAYS


## Draw this item on the ground from now on, with everything under it, and nowhere else.
static func lay(item: CanvasItem) -> void:
	item.visibility_layer = LAYER
	# A viewport passes over whatever hangs below an item it does not draw itself.
	var above := item.get_parent() as CanvasItem
	while above != null:
		above.visibility_layer |= LAYER
		above = above.get_parent() as CanvasItem


func look(main: Viewport) -> void:
	world_2d = main.find_world_2d()
	var screen: Vector2 = main.get_visible_rect().size
	var wanted := Vector2i((Vector2(main.get_texture().get_size()) * SHARE).ceil())
	if size != wanted:
		size = wanted
	canvas_transform = Transform2D.IDENTITY.scaled(Vector2(size) / screen) \
		* main.get_canvas_transform()
