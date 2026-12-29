class_name StagePlan
extends SubViewport
## Where road, water and shadow lie in a place, drawn once when it opens.
##
## None of it changes while the place stands, yet the ground used to work it out anew for every pixel
## of every picture, and that alone was two fifths of what a phone's graphics chip did in a fight.

const SHADER: Shader = preload("res://shaders/ground_plan.gdshader")
## Pictures it is drawn for: the shadows (`StageShade`) may come one later than the first plan.
const TIMES: int = 4

var _shade: StageShade = null
var _grain: Texture2D = null
var _sheet: ColorRect = null


## `paint` is the flat ground of the room, whose masks these are.
func open(paint: ShaderMaterial, shade: StageShade) -> void:
	name = "Plan"
	_shade = shade
	size = shade.size
	disable_3d = true
	# The fourth colour is a measure like the other three.
	transparent_bg = true
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_grain = paint.get_shader_parameter("grain")
	var ink := ShaderMaterial.new()
	ink.shader = SHADER
	for key: String in ["road_mask", "water_mask", "grain", "map_origin", "map_size"]:
		ink.set_shader_parameter(key, paint.get_shader_parameter(key))
	ink.set_shader_parameter("shade", shade.get_texture())
	_sheet = ColorRect.new()
	_sheet.size = size
	_sheet.material = ink
	add_child(_sheet)


## Draw it, then let go of everything it was drawn from.
func draw_up() -> void:
	_shade.shoot()
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# The noise of the edges is made on another thread, once in the life of the app.
	while _grain is NoiseTexture2D and _grain.get_image() == null:
		await RenderingServer.frame_post_draw
	# Only what was drawn counts: an app that is put away draws nothing.
	for _i in TIMES:
		await RenderingServer.frame_post_draw
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_sheet.queue_free()
	_shade.queue_free()
