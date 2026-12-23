class_name StageModel
extends Node3D
## One figure of the 3D view: its model, its paint and its ink line.
##
## Seen from high above, a big head hides the face under it. So every figure leans back a
## little, whichever way it turns; `lean_back` says how far.

const FOLDER: String = "res://assets/custom/models/"
const PAINT_SHADER: Shader = preload("res://shaders/stage/actor.gdshader")
const EDGE_SHADER: Shader = preload("res://shaders/stage/actor_edge.gdshader")
const NO_FLASH: Color = Color(1.0, 1.0, 1.0, 0.0)

var lean_back: float = 0.42
var paint_shader: Shader = PAINT_SHADER
var edge_shader: Shader = EDGE_SHADER
var body: Node3D = null
var meshes: Array[MeshInstance3D] = []

## How wide it is seen from above, before any scaling.
var girth: float = 1.0
## How high its middle is above its feet.
var middle: float = 0.5
var _lean: Node3D = null
var _paints: Array[ShaderMaterial] = []
var _edges: Array[ShaderMaterial] = []
var _shown: float = 1.0
var _flash: Color = NO_FLASH
var _tint: Color = Color.WHITE


## `model` is a path under the models folder without its ending; `size` is a scale. `look` holds
## shader values that differ from the usual. Without a `line` there is no ink.
static func make(model: String, size: float, facing: float = 0.0,
		look: Dictionary = {}, line: float = 0.0) -> StageModel:
	var figure := StageModel.new()
	figure.dress(model, size, facing, look, line)
	return figure


func dress(model: String, size: float, facing: float, look: Dictionary, line: float) -> void:
	_lean = Node3D.new()
	add_child(_lean)
	body = (load(FOLDER + model + ".glb") as PackedScene).instantiate() as Node3D
	body.scale = Vector3.ONE * size
	body.rotation.y = facing
	_lean.add_child(body)
	_prepare()
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var weapon: bool = mesh.name.begins_with("Weapon")
		var paint := ShaderMaterial.new()
		paint.shader = paint_shader
		paint.set_shader_parameter("paint",
			load(FOLDER + model + ("_weapon.jpg" if weapon else ".jpg")))
		for key: String in look:
			paint.set_shader_parameter(key, look[key])
		if line > 0.0:
			var edge := ShaderMaterial.new()
			edge.shader = edge_shader
			edge.set_shader_parameter("width", line / size * (0.7 if weapon else 1.0))
			for key: String in look:
				edge.set_shader_parameter(key, look[key])
			paint.next_pass = edge
			_edges.append(edge)
		mesh.material_override = paint
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not weapon:
			girth = girth_of(mesh.get_aabb()) * size
			middle = mesh.get_aabb().get_center().y * size
		meshes.append(mesh)
		_paints.append(paint)


## For what a kind of figure adds to its model before that is painted.
func _prepare() -> void:
	pass


static func girth_of(box: AABB) -> float:
	return minf(maxf(box.size.x, box.size.z), minf(box.size.x, box.size.z) * 1.7)


## The lean turns against the figure, so that it always leans away from the camera.
func leaning(roll: float) -> Basis:
	var turned := Basis(Vector3.UP, rotation.y)
	return turned.inverse() * Basis(Vector3.BACK, -roll) \
		* Basis(Vector3.RIGHT, -lean_back) * turned


func settle_lean(roll: float = 0.0) -> void:
	_lean.basis = leaning(roll)


## Turn over in the air: about the middle, not about the feet.
func tumble(roll: float) -> void:
	_lean.transform = _tumbling(roll)


func _tumbling(roll: float) -> Transform3D:
	var turned: Basis = leaning(roll)
	var at := Vector3(0.0, middle, 0.0)
	return Transform3D(turned, leaning(0.0) * at - turned * at)


## Called when everything about it is settled for this picture. Whoever has a mesh needs nothing.
func draw() -> void:
	pass


func face(yaw: float, weight: float) -> void:
	rotation.y = lerp_angle(rotation.y, yaw, clampf(weight, 0.0, 1.0))


func set_shown(value: float) -> void:
	visible = value > 0.01
	if is_equal_approx(value, _shown):
		return
	_shown = value
	for material: ShaderMaterial in _paints + _edges:
		material.set_shader_parameter("shown", value)


func set_flash(color: Color) -> void:
	if color.is_equal_approx(_flash):
		return
	_flash = color
	for material: ShaderMaterial in _paints:
		material.set_shader_parameter("flash", color)


func set_tint(color: Color) -> void:
	if color.is_equal_approx(_tint):
		return
	_tint = color
	for material: ShaderMaterial in _paints:
		material.set_shader_parameter("tint", color)


## The soft shadow at its feet, fallen a little to the side the light goes.
func cast_shade(on: StageSpots, dark: float = 0.5) -> void:
	if not visible:
		return
	var wide: float = girth * scale.x
	var up: float = maxf(position.y, 0.0)
	on.put(position + Vector3(0.16 * wide + up * 0.4, 0.0, -0.04 * wide - up * 0.25),
		Vector2(1.3, 0.95) * wide, Color(0.0, 0.0, 0.0, dark * _shown / (1.0 + up * 0.35)))


## Draw `pass_material` after everything else of this figure.
func add_pass(pass_material: ShaderMaterial) -> void:
	for index in _paints.size():
		# Each part keeps its own picture.
		var own: ShaderMaterial = null
		if pass_material != null:
			own = pass_material.duplicate()
			own.set_shader_parameter("paint", _paints[index].get_shader_parameter("paint"))
		if index < _edges.size():
			_edges[index].next_pass = own
		else:
			_paints[index].next_pass = own
