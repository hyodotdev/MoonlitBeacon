class_name StageCrowd
extends MultiMeshInstance3D
## All small spirits of one kind in one drawing. Drawn one by one, forty of them take an older
## phone longer than everything else in the picture. Filled anew for every picture: `begin`,
## then each figure's `draw`, then `finish`.

const MOST: int = 96
const PAINT_SHADER: Shader = preload("res://shaders/stage/figure.gdshader")
const EDGE_SHADER: Shader = preload("res://shaders/stage/edge.gdshader")

## How wide one is seen from above, before any scaling.
var girth: float = 1.0
## How high its middle is above its feet.
var middle: float = 0.5

var _used: int = 0
var _clock: float = 0.0
var _size: Basis = Basis.IDENTITY


static func make(model: String, size: float, look: Dictionary, line: float) -> StageCrowd:
	var crowd := StageCrowd.new()
	var scene := (load(StageModel.FOLDER + model + ".glb") as PackedScene).instantiate()
	var mesh := (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	scene.free()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = MOST
	many.visible_instance_count = 0
	crowd.multimesh = many
	crowd._size = Basis.from_scale(Vector3.ONE * size)
	crowd.girth = StageModel.girth_of(mesh.get_aabb()) * size
	crowd.middle = mesh.get_aabb().get_center().y * size
	var paint := ShaderMaterial.new()
	paint.shader = PAINT_SHADER
	paint.set_shader_parameter("many", true)
	paint.set_shader_parameter("paint", load(StageModel.FOLDER + model + ".jpg"))
	var edge := ShaderMaterial.new()
	edge.shader = EDGE_SHADER
	edge.set_shader_parameter("kind", 1)
	edge.set_shader_parameter("width", line / size)
	for key: String in look:
		paint.set_shader_parameter(key, look[key])
		edge.set_shader_parameter(key, look[key])
	paint.next_pass = edge
	crowd.material_override = paint
	crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# They move every frame; working out their bounds each time would cost more than it saves.
	crowd.custom_aabb = AABB(Vector3(-200.0, -5.0, -200.0), Vector3(400.0, 40.0, 400.0))
	return crowd


## Wings beat by the clock of the fight, so they stop with it.
func begin(delta: float) -> void:
	_used = 0
	_clock += delta
	for paint: ShaderMaterial in [material_override, material_override.next_pass]:
		paint.set_shader_parameter("clock", _clock)


func put(at: Transform3D, tint: Color, shown: float, flash: float, beat: float) -> void:
	if _used >= MOST:
		return
	multimesh.set_instance_transform(_used, at * Transform3D(_size, Vector3.ZERO))
	multimesh.set_instance_color(_used, Color(tint, shown))
	multimesh.set_instance_custom_data(_used, Color(flash, beat, 0.0, 0.0))
	_used += 1


func finish() -> void:
	multimesh.visible_instance_count = _used
