class_name StageSpots
extends MultiMeshInstance3D
## Many soft round spots on the ground in one drawing: the shadows under everyone who moves, or
## the light round a flame. Filled anew for every picture: `begin`, `put` …, `finish`.

const MOST: int = 480

var _used: int = 0
var _high: float = 0.04


## `kind` says which of the pictures of `shader` a spot is.
static func make(shader: Shader, kind: int, high: float) -> StageSpots:
	var spots := StageSpots.new()
	spots._high = high
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	many.mesh = plane
	many.instance_count = MOST
	many.visible_instance_count = 0
	spots.multimesh = many
	var paint := ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter("kind", kind)
	spots.material_override = paint
	spots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The spots move every frame; working out their bounds each time would cost more than it saves.
	spots.custom_aabb = AABB(Vector3(-200.0, -1.0, -200.0), Vector3(400.0, 2.0, 400.0))
	return spots


func begin() -> void:
	_used = 0


## `wide` is how far the spot reaches from side to side; `at` may be high above the ground.
func put(at: Vector3, wide: Vector2, color: Color) -> void:
	if _used >= MOST or color.a <= 0.01:
		return
	multimesh.set_instance_transform(_used, Transform3D(
		Basis.from_scale(Vector3(wide.x, 1.0, wide.y)), Vector3(at.x, _high, at.z)))
	multimesh.set_instance_color(_used, color)
	_used += 1


## The same on ground that is not flat.
func lay(at: Transform3D, wide: Vector2, color: Color) -> void:
	if _used >= MOST or color.a <= 0.01:
		return
	multimesh.set_instance_transform(_used, at * Transform3D(
		Basis.from_scale(Vector3(wide.x, 1.0, wide.y)), Vector3.ZERO))
	multimesh.set_instance_color(_used, color)
	_used += 1


func finish() -> void:
	multimesh.visible_instance_count = _used
