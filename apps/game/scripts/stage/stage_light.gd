class_name StageLight
extends RefCounted
## The light of the 3D view: the sky, one sun or moon, and one fire.
##
## The stages have no lamps of the engine. Its lighting is written for every kind of lamp, and a
## phone has to prepare all of that once for each paint before the first picture. Here the paints
## work out the little they need themselves (`shaders/stage/light.gdshaderinc`) from what is set here.

## What `grade` was last told.
static var graded: float = 0.0


## A colour as light, so that two of them add up.
static func linear(color: Color, energy: float) -> Vector3:
	var light: Color = color.srgb_to_linear()
	return Vector3(light.r, light.g, light.b) * energy


## Which way the light of a sun goes that is turned like this, in degrees.
static func travel(turned: Vector3) -> Vector3:
	return -Basis.from_euler(turned * (PI / 180.0)).z


static func sky(color: Color, energy: float) -> void:
	RenderingServer.global_shader_parameter_set(&"stage_sky", linear(color, energy))


static func sun(color: Color, energy: float, turned: Vector3) -> void:
	RenderingServer.global_shader_parameter_set(&"stage_sun", linear(color, energy))
	RenderingServer.global_shader_parameter_set(&"stage_sun_way", -travel(turned))


static func fire(at: Vector3, color: Color, energy: float) -> void:
	RenderingServer.global_shader_parameter_set(&"stage_fire", linear(color, energy))
	RenderingServer.global_shader_parameter_set(&"stage_fire_at", at)


## How much of the night's colour grade the paints wear (`grade.gdshaderinc`): 1 in a night, 0 on the title.
static func grade(much: float) -> void:
	graded = much
	RenderingServer.global_shader_parameter_set(&"stage_grade", much)


static func put_out() -> void:
	RenderingServer.global_shader_parameter_set(&"stage_fire", Vector3.ZERO)
