class_name StageProps
extends Node3D
## The things of a night in the 3D view: beacons, moon gates and finds along the way.

const SOFT_SHADER: Shader = preload("res://shaders/stage/soft.gdshader")
const GLOW_SHADER: Shader = preload("res://shaders/stage/glow.gdshader")
const CARD_SHADER: Shader = preload("res://shaders/stage/grown.gdshader")
const BEAM := Vector2(2.2, 15.0)
const LINE: float = 0.016
## How much is left of a thing the hero stands in.
const THIN: float = 0.42
const GOLD: Color = Color(1.0, 0.72, 0.16)
const BEACON_SIZE: float = 2.6
const GATE_SIZE: float = 3.5

var shadows: StageSpots = null
var glows: StageSpots = null

## Feet of the hero: whatever they walk into turns thin.
var hero_at: Vector2 = Vector2.INF

var _motif: PlaceMotif = null
var _card: MultiMeshInstance3D = null
var _warming: Array[Node3D] = []
var _hearths: Array[Dictionary] = []
var _gates: Array[Dictionary] = []
var _finds: Array[StageFind] = []


func add_beacon(beacon: Node2D) -> void:
	var figure: StageModel = StageModel.make("props/beacon", BEACON_SIZE, 0.0,
		{"lift": 1.12, "rim": 0.6}, LINE)
	figure.lean_back = 0.1
	add_child(figure)
	var flame: MeshInstance3D = kindle(1.5)
	add_child(flame)
	StageFloor.lay(beacon.get_node("Ground") as CanvasItem)
	var beam: MeshInstance3D = _beam()
	add_child(beam)
	_hearths.append({"node": beacon, "figure": figure, "flame": flame, "beam": beam, "size": 0.0, "call": 0.0})


func add_gate(gate: Node2D) -> void:
	for one: Dictionary in _gates:
		if is_instance_valid(one["node"]) and one["node"] == gate:
			return
	var figure: StageModel = StageModel.make("props/arch_gate", GATE_SIZE, 0.0,
		{"lift": 1.2, "rim": 0.8}, LINE)
	figure.lean_back = 0.12
	add_child(figure)
	var portal: MeshInstance3D = _portal(GATE_SIZE)
	var paint := portal.material_override as ShaderMaterial
	portal.position = Vector3(0.0, 0.43 * GATE_SIZE, 0.0)
	figure._lean.add_child(portal)
	_gates.append({"node": gate, "figure": figure, "paint": paint})


## The painted memory beside a beacon stands up as a card, so the hero can walk round it.
func add_motif(motif: PlaceMotif) -> void:
	_motif = motif
	motif._sprite.visibility_layer = 0
	# A flock of one: the paint of the painted cards takes its cut of the sheet from there.
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = QuadMesh.new()
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D.IDENTITY)
	var paint := ShaderMaterial.new()
	paint.shader = CARD_SHADER
	paint.set_shader_parameter("kind", 1)
	paint.set_shader_parameter("atlas", PlaceMotif.SHEET)
	_card = MultiMeshInstance3D.new()
	_card.multimesh = many
	_card.material_override = paint
	_card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_card)


## While `left` counts down, a flame and a portal are drawn too small to be seen.
func warm_up(left: int, at: Vector2) -> void:
	if left <= 0:
		for one: Node3D in _warming:
			one.queue_free()
		_warming.clear()
		return
	if _warming.is_empty():
		var flame: MeshInstance3D = kindle(0.001)
		flame.visible = true
		var portal: MeshInstance3D = _portal(0.001)
		_warming = [flame, portal]
		for one: Node3D in _warming:
			add_child(one)
	for one: Node3D in _warming:
		one.position = StageSpace.place(at, 10.0)


func add_find(find: Detour) -> void:
	var one: StageFind = StageFind.of(find, self)
	_finds.append(one)
	add_child(one)


func _portal(size: float) -> MeshInstance3D:
	var portal := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.62, 0.78) * size
	portal.mesh = quad
	var paint := ShaderMaterial.new()
	paint.shader = SOFT_SHADER
	paint.set_shader_parameter("kind", 2)
	portal.material_override = paint
	return portal


func _beam() -> MeshInstance3D:
	var beam := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = BEAM
	quad.center_offset = Vector3(0.0, BEAM.y * 0.5, 0.0)
	beam.mesh = quad
	var paint := ShaderMaterial.new()
	paint.shader = GLOW_SHADER
	paint.set_shader_parameter("kind", 4)
	beam.material_override = paint
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The card is turned to the camera in the shader.
	beam.extra_cull_margin = BEAM.y
	return beam


func kindle(size: float) -> MeshInstance3D:
	var flame := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size * 1.3)
	quad.center_offset = Vector3(0.0, size * 0.65, 0.0)
	flame.mesh = quad
	var paint := ShaderMaterial.new()
	paint.shader = SOFT_SHADER
	paint.set_shader_parameter("kind", 1)
	flame.material_override = paint
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.visible = false
	return flame


func tick() -> void:
	for one: StageFind in _finds:
		if is_instance_valid(one.find):
			one.tick()


func follow(delta: float) -> void:
	for one: Dictionary in _hearths:
		_follow_beacon(one, delta)
	for index in range(_gates.size() - 1, -1, -1):
		if not is_instance_valid(_gates[index]["node"]):
			(_gates[index]["figure"] as Node).queue_free()
			_gates.remove_at(index)
			continue
		_follow_gate(_gates[index], delta)
	for index in range(_finds.size() - 1, -1, -1):
		if is_instance_valid(_finds[index].find) and not _finds[index].find.is_queued_for_deletion():
			_finds[index].follow(delta)
			continue
		_finds[index].queue_free()
		_finds.remove_at(index)
	if _motif != null:
		_follow_motif()


## How much of a thing at `at` is left while the hero stands in it or right behind it.
func faded(one: Dictionary, at: Vector2, wide: float, tall: float, delta: float) -> float:
	var off: Vector2 = hero_at - at
	var hides: bool = absf(off.x) < wide and off.y > -tall and off.y < 12.0
	one["thin"] = move_toward(float(one.get("thin", 1.0)), THIN if hides else 1.0, delta * 5.0)
	return one["thin"]


func _follow_motif() -> void:
	var sprite: Sprite2D = _motif._sprite
	_card.visible = _motif.is_visible_in_tree() and _motif.terrain() >= 0
	var whole: Vector2 = PlaceMotif.SHEET.get_size()
	var cut: Rect2 = sprite.region_rect
	_card.multimesh.set_instance_custom_data(0, Color(cut.position.x / whole.x, cut.position.y / whole.y,
		cut.size.x / whole.x, cut.size.y / whole.y))
	# Full light, no wind, and how much of it is there.
	_card.multimesh.set_instance_color(0, Color(1.0, 0.0, 0.0, sprite.modulate.a))
	(_card.material_override as ShaderMaterial).set_shader_parameter("tone", sprite.modulate)
	_card.scale = Vector3(cut.size.x * sprite.scale.x, cut.size.y * sprite.scale.y / cos(StageSpace.PITCH),
		StageSpace.PIXELS) / StageSpace.PIXELS
	# The painting stands with its middle on the spot; its foot is this much lower.
	var foot: float = PlaceMotif.CELL * 0.4 * PlaceMotif.DRAW_SCALE
	_card.position = StageSpace.place(_motif.global_position + Vector2(0.0, foot), foot)


func _follow_beacon(one: Dictionary, delta: float) -> void:
	var beacon: Node2D = one["node"]
	var figure: StageModel = one["figure"]
	var flame: MeshInstance3D = one["flame"]
	var large: float = beacon.scale.x / 0.75
	figure.position = StageSpace.place(beacon.global_position)
	figure.scale = Vector3.ONE * large
	figure.settle_lean()
	var thin: float = faded(one, beacon.global_position, 30.0 * large, 58.0 * large, delta)
	figure.set_shown(beacon.modulate.a * thin if beacon.is_visible_in_tree() else 0.0)
	var kindled: float = beacon.get("kindled")
	var lit: bool = beacon.get("lit")
	var wanted: float = 1.0 if lit else kindled * 0.6
	one["size"] = move_toward(float(one["size"]), wanted, delta * 3.0)
	# A beacon that was held against a raid burns larger, and golden.
	var golden: bool = lit and bool(beacon.get("golden"))
	var size: float = float(one["size"]) * (1.35 if golden else 1.0)
	flame.visible = figure.visible and size > 0.02
	flame.position = figure.position + Vector3(0.0, BEACON_SIZE * 0.6 * large, 0.25)
	var color: Color = beacon.get("glow_color")
	var paint: ShaderMaterial = flame.material_override
	paint.set_shader_parameter("size", size * large)
	paint.set_shader_parameter("warm", GOLD if golden else Color(color.r, color.g, color.b).lerp(Color(1.0, 0.42, 0.14), 0.45))
	paint.set_shader_parameter("shown", lerpf(1.0, 0.55, (1.0 - thin) / (1.0 - THIN)))
	# A light stands over it until it burns, softer once the hero is beside it.
	var near: bool = hero_at.distance_to(beacon.global_position) < 110.0
	var calls: float = 0.0 if lit or not beacon.is_visible_in_tree() else (0.35 if near else 1.0)
	one["call"] = move_toward(float(one["call"]), calls, delta * 1.6)
	var beam: MeshInstance3D = one["beam"]
	beam.visible = float(one["call"]) > 0.01
	beam.position = figure.position + Vector3(0.0, 0.6 * large, 0.0)
	(beam.material_override as ShaderMaterial).set_shader_parameter("shown", one["call"])
	figure.cast_shade(shadows)
	if flame.visible:
		glows.put(figure.position, Vector2(13.0, 13.0), Color(color, 0.8 * size))


func _follow_gate(one: Dictionary, delta: float) -> void:
	var gate: Node2D = one["node"]
	var figure: StageModel = one["figure"]
	var open: float = gate.modulate.a if gate.is_visible_in_tree() else 0.0
	figure.position = StageSpace.place(gate.global_position)
	figure.settle_lean()
	figure.set_shown(open * lerpf(1.0, faded(one, gate.global_position, 46.0, 84.0, delta), 0.8))
	var color: Color = gate.get("accent_color")
	var paint: ShaderMaterial = one["paint"]
	paint.set_shader_parameter("open", open)
	paint.set_shader_parameter("color", color)
	figure.cast_shade(shadows)
	glows.put(figure.position + Vector3(0.0, 0.0, 0.8), Vector2(10.0, 10.0), Color(color, 0.7 * open))
