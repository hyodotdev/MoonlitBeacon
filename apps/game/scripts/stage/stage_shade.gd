class_name StageShade
extends SubViewport
## The shadows of everything that stands still, drawn once when a place opens.
##
## Shadows worked out anew for every picture cost an older phone a third of its speed, and one
## graphics chip got them wrong and darkened the whole night. Trees and houses do not move and
## neither does the light. So each is pressed flat along the sunlight, photographed once from
## straight above, and the ground wears that picture. Whoever moves has a `StageSpots` shadow.

const FLAT_SHADER: Shader = preload("res://shaders/stage/grown.gdshader")
## Only the camera in here sees this layer.
const LAYER: int = 1 << 15
const WIDE: int = 2048
const HIGH: float = 30.0

enum Kind { SOLID, LEAVES, CARD }

var _along: Vector2 = Vector2.ZERO
var _twins: Node3D = null
var _paints: Dictionary = {}


## `sun` is the way the light travels; `corner` and `size` say which ground to photograph.
func open(sun: Vector3, corner: Vector3, span: Vector2) -> void:
	name = "Shade"
	size = Vector2i(WIDE, maxi(roundi(WIDE * span.y / span.x), 1))
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	positional_shadow_atlas_size = 0
	_along = Vector2(sun.x, sun.z) / -sun.y
	_twins = Node3D.new()
	add_child(_twins)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = span.y
	camera.near = 0.1
	camera.far = HIGH + 5.0
	camera.cull_mask = LAYER
	camera.position = corner + Vector3(span.x * 0.5, HIGH, span.y * 0.5)
	camera.rotation.x = -PI * 0.5
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color.WHITE
	camera.environment = air
	add_child(camera)
	camera.make_current()


func add_many(many: MultiMesh, kind: Kind, picture: Texture2D) -> void:
	var twin := MultiMeshInstance3D.new()
	twin.multimesh = many
	_add(twin, kind, picture, Transform3D.IDENTITY)


func add_model(figure: StageModel) -> void:
	for mesh: MeshInstance3D in figure.meshes:
		var twin := MeshInstance3D.new()
		twin.mesh = mesh.mesh
		_add(twin, Kind.SOLID, null, mesh.global_transform)


func _add(twin: GeometryInstance3D, kind: Kind, picture: Texture2D, where: Transform3D) -> void:
	twin.layers = LAYER
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not _paints.has(kind):
		var paint := ShaderMaterial.new()
		paint.shader = FLAT_SHADER
		paint.set_shader_parameter("along", _along)
		paint.set_shader_parameter("kind", 2 + int(kind))
		if picture != null:
			paint.set_shader_parameter("atlas" if kind == Kind.CARD else "leaves", picture)
		_paints[kind] = paint
	twin.material_override = _paints[kind]
	_twins.add_child(twin)
	twin.global_transform = where


## Take the picture, then let go of everything that stood for it. An app that is put away draws
## nothing, so what counts is what was drawn: counted in steps of the game, the shadows of a place
## that opened just then were missing for the whole night.
func shoot() -> void:
	render_target_update_mode = SubViewport.UPDATE_ONCE
	for _i in 3:
		await RenderingServer.frame_post_draw
	_twins.queue_free()
