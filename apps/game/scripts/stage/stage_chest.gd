class_name StageChest
extends StageModel
## A chest whose lid swings open. The model came as one lump, so it is cut along the rim once, and the
## two halves are drawn with the same paint. What shines inside is a heap of gold under the lid.

const MODEL: String = "props/chest"
## Where the lid lies on the box, and the line at the back it turns on, in the measure of the model.
const SEAM: float = 0.55
const HINGE: Vector3 = Vector3(0.0, SEAM, -0.34)
const WIDE_OPEN: float = 1.95

static var _halves: Array[ArrayMesh] = []

var _lid: Node3D = null
var _gold: MeshInstance3D = null


static func shut(size: float, line: float) -> StageChest:
	var chest := StageChest.new()
	chest.dress(MODEL, size, 0.0, {"lift": 1.2, "rim": 0.8}, line)
	chest._fill()
	return chest


## 0 is shut, 1 as far as it goes; a little more while it swings.
func open(part: float) -> void:
	_lid.rotation.x = -WIDE_OPEN * part
	_gold.visible = part > 0.02


func _prepare() -> void:
	var box := body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	if _halves.is_empty():
		_halves = [half(box.mesh, false), half(box.mesh, true)]
	_lid = Node3D.new()
	_lid.position = HINGE
	box.add_sibling(_lid)
	var top := MeshInstance3D.new()
	top.name = "Lid"
	top.mesh = _halves[1]
	top.position = -HINGE
	_lid.add_child(top)
	box.mesh = _halves[0]


## The heap, and wood on the inside of the lid, where the model has nothing painted.
func _fill() -> void:
	var heap := SphereMesh.new()
	heap.radius = 0.5
	heap.height = 1.0
	heap.radial_segments = 14
	heap.rings = 6
	_gold = _add(heap, Color(1.0, 0.8, 0.3), Color(0.82, 0.42, 0.08), 0.35)
	_gold.scale = Vector3(0.84, 0.34, 0.6)
	_gold.position = Vector3(0.0, SEAM - 0.02, 0.0)
	_gold.visible = false
	body.add_child(_gold)
	var board := BoxMesh.new()
	board.size = Vector3(0.9, 0.02, 0.66)
	var lining: MeshInstance3D = _add(board, Color(0.36, 0.2, 0.13), Color(0.27, 0.14, 0.1), 0.0)
	lining.position = Vector3(0.0, SEAM + 0.02, 0.0) - HINGE
	_lid.add_child(lining)


func _add(mesh: Mesh, light: Color, dark: Color, glow: float) -> MeshInstance3D:
	var shades := Gradient.new()
	shades.set_color(0, light)
	shades.set_color(1, dark)
	var picture := GradientTexture2D.new()
	picture.gradient = shades
	picture.width = 16
	picture.height = 16
	picture.fill_to = Vector2(0.0, 1.0)
	var paint := ShaderMaterial.new()
	paint.shader = paint_shader
	paint.set_shader_parameter("paint", picture)
	paint.set_shader_parameter("glow", glow)
	_paints.append(paint)
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = paint
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return piece


## What of `whole` lies above the seam, or below it. Triangles that cross it are cut along it.
static func half(whole: Mesh, above: bool) -> ArrayMesh:
	var from: Array = whole.surface_get_arrays(0)
	var spots: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var ways: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
	var pictures: PackedVector2Array = from[Mesh.ARRAY_TEX_UV]
	var order: PackedInt32Array = from[Mesh.ARRAY_INDEX]
	var side: float = 1.0 if above else -1.0
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for start in range(0, order.size(), 3):
		# Each corner: where, which way it faces, where in the picture.
		var kept: Array[Array] = []
		for step in 3:
			var one: int = order[start + step]
			var next: int = order[start + (step + 1) % 3]
			var here: float = (spots[one].y - SEAM) * side
			var there: float = (spots[next].y - SEAM) * side
			if here >= 0.0:
				kept.append([spots[one], ways[one], pictures[one]])
			if (here > 0.0 and there < 0.0) or (here < 0.0 and there > 0.0):
				var part: float = here / (here - there)
				kept.append([spots[one].lerp(spots[next], part), ways[one].lerp(ways[next], part).normalized(),
					pictures[one].lerp(pictures[next], part)])
		for corner in range(1, kept.size() - 1):
			for point: Array in [kept[0], kept[corner], kept[corner + 1]]:
				made.set_normal(point[1])
				made.set_uv(point[2])
				made.add_vertex(point[0])
	made.index()
	return made.commit()
