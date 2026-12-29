class_name StageRoom
extends Node3D
## A place in the 3D view, built from the same room the rules walk through.
##
## The `Room` has already decided what stands where. This only says how each piece looks: a
## model, a tree in the colours of the place, or, for the many small things, its painted picture
## on a card. The size always comes from the painted piece, so a trunk is as wide as the circle
## that stops the hero.

const GROUND_SHADER: Shader = preload("res://shaders/stage/ground.gdshader")
const GROWN_SHADER: Shader = preload("res://shaders/stage/grown.gdshader")
const FLAT_SHADER: Shader = preload("res://shaders/stage/soft.gdshader")
const POOL_SHADER: Shader = preload("res://shaders/stage/glow.gdshader")
const PLANTS: String = "res://assets/custom/models/plants/"

## Pieces that have a model of their own: `[model, tint]`.
const MODELS: Dictionary = {
	"house_tree": ["props/house_tree", Color.WHITE],
	"windmill": ["props/windmill", Color.WHITE],
	"scarecrow": ["props/scarecrow", Color.WHITE],
	"well": ["props/well", Color.WHITE],
	"caravan": ["props/caravan", Color.WHITE],
	"tent_orange": ["props/tent", Color.WHITE],
	"tent_blue": ["props/tent", Color(0.68, 0.86, 1.25)],
	"chest": ["props/chest", Color.WHITE],
	"inn": ["props/inn", Color.WHITE],
	"stone_lantern": ["props/lantern_stone", Color.WHITE],
	"lantern_post": ["props/lantern_stone", Color.WHITE],
	"teal_lantern": ["props/lantern_stone", Color(0.7, 1.05, 1.1)],
	"hut": ["props/hut", Color.WHITE],
	"giant_mushroom": ["props/mushroom", Color(0.86, 0.8, 0.8)],
	"shrine": ["props/shrine", Color.WHITE],
	"arch": ["props/arch", Color.WHITE],
	"rabbit": ["props/statue", Color.WHITE],
}
## Models that stood wider than the circle that stops the hero.
const NARROWER: Dictionary = {"props/arch": 0.72, "props/inn": 0.92, "props/tent": 0.9, "props/windmill": 0.92}
## Lanterns shine in their picture already; more light on them turns them white.
const MODEL_LIFT: Dictionary = {"props/lantern_stone": 0.82}

## Leaf colours: low in the crown, high in the crown, wood, blossom, and how much snow lies on it.
const COLOURS: Dictionary = {
	"forest": [Color("1d4a45"), Color("9cbf5e"), Color("6b4a42"), Color("ffd9e6"), 0.0],
	"fir": [Color("1b4149"), Color("6fa386"), Color("5c4340"), Color("ffffff"), 0.0],
	"meadow": [Color("33612f"), Color("c3cf5c"), Color("7a5540"), Color("fff2c9"), 0.0],
	"blossom": [Color("c4627a"), Color("ffd3cc"), Color("70504c"), Color("ffffff"), 0.0],
	"dry": [Color("6b5a2c"), Color("d8b765"), Color("7a5540"), Color("ffb27a"), 0.0],
	"snow": [Color("27525f"), Color("6f9fa6"), Color("5a4a4e"), Color("ffffff"), 1.0],
	"marsh": [Color("1b4a4b"), Color("7fae6d"), Color("4c4544"), Color("d9b7ff"), 0.0],
	"ruins": [Color("2c4f5c"), Color("a4bf8a"), Color("6d6370"), Color("ffe3f2"), 0.0],
}
## Pieces grown from the plant models: `[models, colours]`.
const GROWN: Dictionary = {
	"oak": [["tree0"], "forest"], "elm": [["tree1"], "forest"], "pine": [["pine0", "pine1"], "fir"],
	"blossom": [["tree0", "tree2"], "blossom"], "meadow_tree": [["tree2", "tree1"], "meadow"],
	"snow_pine": [["pine0"], "snow"], "tall_pine": [["pine1"], "snow"], "baby_pine": [["pine0"], "snow"],
	"willow": [["tree2"], "marsh"], "mangrove": [["tree0"], "marsh"], "ring_tree": [["tree1"], "ruins"],
	"dry_bush": [["bush"], "dry"], "holly": [["bush"], "snow"],
	"white_bush": [["bloom"], ""], "bush": [["bush"], ""], "grass": [["grass"], ""],
}
const PLACE_COLOURS: PackedStringArray = ["forest", "meadow", "dry", "snow", "marsh", "ruins"]

## The map is built in blocks, so what is off the screen is not drawn.
const BLOCK: Vector2 = Vector2(480.0, 400.0)
## How much is left of a piece that hides the hero, of one that hides only a spirit or a shot.
const VEILED: float = 0.34
const VEILED_SPIRIT: float = 0.62
const VEILED_SHOT: float = 0.45
const VEIL_SPEED: float = 5.0
const VEIL_EVERY: int = 4
## Pieces lower than this hide nobody.
const TALL: float = 60.0
const LINE: float = 0.014
## How far below a tree the hero's head can still be under its crown, and how high the head is.
const UNDER: float = 58.0
const HEAD: float = 52.0

static var _meshes: Dictionary = {}
static var _leaves: Texture2D = null

var _ground_paint: ShaderMaterial = null
var _room: Room = null
var _shade: StageShade = null
var _plan: StagePlan = null
var _groups: Dictionary = {}
## `{cover: Rect2, foot, alpha, target, figure | mesh + index + data}`
var _veils: Array[Dictionary] = []
var _near: Array[Dictionary] = []
var _turn: int = 0


## `marks` is the picture of what the fight paints on the floor.
func build(room: Room, marks: Texture2D, sun: Vector3) -> void:
	_room = room
	_lay_ground(marks, sun)
	for piece: Dictionary in room.standing:
		_stand(piece)
	for flat: Dictionary in room.lying():
		_lay_flat(flat)
	_light_ground(room.light_pools())
	_finish_groups()
	_plan.draw_up()


## The busier the air, the quieter the floor, so that bullets stand out.
func hush(much: float) -> void:
	if _ground_paint != null:
		_ground_paint.set_shader_parameter("hush", much)


func _lay_ground(marks: Texture2D, sun: Vector3) -> void:
	var paint: ShaderMaterial = _room.floor_paint()
	var material := ShaderMaterial.new()
	material.shader = GROUND_SHADER
	_ground_paint = material
	for key: String in ["ground_tex", "road_tex", "water_tex", "grain", "map_origin", "map_size", "flow", "foam"]:
		material.set_shader_parameter(key, paint.get_shader_parameter(key))
	material.set_shader_parameter("marks", marks)
	material.set_shader_parameter("floor_tint", _room.kind.floor_tint)
	var size: Vector2 = paint.get_shader_parameter("map_size")
	var origin: Vector2 = paint.get_shader_parameter("map_origin")
	var plane := PlaneMesh.new()
	var far: Vector3 = StageSpace.place(size)
	plane.size = Vector2(far.x, far.z)
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.material_override = material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.position = StageSpace.place(origin + size * 0.5)
	_shade = StageShade.new()
	add_child(_shade)
	_shade.open(sun, StageSpace.place(origin), plane.size)
	_plan = StagePlan.new()
	add_child(_plan)
	_plan.open(paint, _shade)
	material.set_shader_parameter("plan", _plan.get_texture())
	add_child(ground)


func _stand(one: Dictionary) -> void:
	var piece: String = one["piece"]
	if MODELS.has(piece):
		_stand_model(one)
	elif GROWN.has(piece):
		_stand_plant(one)
	else:
		_stand_card(one)


## How large to make something of `box` so that it fills the painted piece on the screen.
static func fit(box: AABB, wanted: Vector2) -> float:
	var wide: float = maxf(box.size.x, 0.05) * StageSpace.PIXELS
	var tall: float = (box.size.y * cos(StageSpace.PITCH) + box.size.z * sin(StageSpace.PITCH)) \
		* StageSpace.PIXELS
	return sqrt((wanted.x / wide) * (wanted.y / tall))


func _stand_model(one: Dictionary) -> void:
	var entry: Array = MODELS[one["piece"]]
	var model: String = entry[0]
	var size: Vector2 = _room.kind.kit.size(one["piece"])
	var scale_to: float = fit(_box_of(StageModel.FOLDER + model + ".glb"), size) \
		* float(NARROWER.get(model, 1.0))
	var figure: StageModel = StageModel.make(model, scale_to, 0.0,
		{"tint": entry[1], "lift": MODEL_LIFT.get(model, 1.08), "rim": 0.5}, LINE)
	figure.lean_back = 0.12
	figure.position = StageSpace.place(one["at"])
	figure.rotation.y = 0.3 if one["turned"] else -0.2
	figure.settle_lean()
	add_child(figure)
	_shade.add_model(figure)
	if size.y > TALL:
		_veil(one, size, {"figure": figure})


func _stand_plant(one: Dictionary) -> void:
	var entry: Array = GROWN[one["piece"]]
	var models: Array = entry[0]
	var colours: String = entry[1]
	if colours.is_empty():
		colours = PLACE_COLOURS[clampi(int(_room.kind.encounter), 0, PLACE_COLOURS.size() - 1)]
	var at: Vector2 = one["at"]
	var dice: int = absi(hash(at))
	var model: String = models[dice % models.size()]
	var path: String = PLANTS + model + ".glb"
	var size: Vector2 = _room.kind.kit.size(one["piece"])
	var scale_to: float = fit(_box_of(path), size) * lerpf(0.94, 1.12, float(dice % 97) / 96.0)
	var turned := Basis(Vector3.UP, float(dice % 628) / 100.0).scaled(Vector3.ONE * scale_to)
	var data := Color(float(one["shade"]), 1.0, float(dice % 53) / 52.0 * 0.6)
	var key: String = "%s/%s" % [model, colours]
	var group: Dictionary = _group(key, at, mesh_of(path), _plant_paint(colours),
		model != "grass")
	_add_to(group, Transform3D(turned, StageSpace.place(at)), Color.WHITE, data)
	if size.y > TALL:
		_veil(one, size, {"group": group, "index": group["places"].size() - 1, "data": data})


func _stand_card(one: Dictionary) -> void:
	var kit: RoomKit = _room.kind.kit
	var piece: String = one["piece"]
	var size: Vector2 = kit.size(piece)
	var foot: Vector2 = kit.foot(piece)
	var turned: bool = one["turned"]
	if turned:
		foot.x = size.x - foot.x
	var at: Vector2 = one["at"]
	var middle: Vector3 = StageSpace.place(at + Vector2(size.x * 0.5 - foot.x, 0.0),
		foot.y - size.y * 0.5)
	# Its lower edge would sink into the ground: bring it towards the camera, which looks the same.
	var sunk: float = StageSpace.rise(size.y - foot.y)
	middle += Vector3(0.0, sin(StageSpace.PITCH), cos(StageSpace.PITCH)) \
		* sunk / sin(StageSpace.PITCH)
	var shape := Basis.from_scale(Vector3(size.x / StageSpace.PIXELS, StageSpace.rise(size.y), 1.0))
	var sway: float = 1.0 if kit.role(piece) in Room.GROWING else 0.0
	var color := Color(float(one["shade"]), sway, 0.0, 1.0)
	var group: Dictionary = _group("cards", at, _quad(), _atlas_paint(GROWN_SHADER), size.y > 26.0)
	_add_to(group, Transform3D(shape, middle), color, _region(kit.pieces[piece]["region"], turned))
	if size.y > TALL:
		_veil(one, size, {"group": group, "index": group["places"].size() - 1, "color": color}, foot.x)


func _lay_flat(flat: Dictionary) -> void:
	var region: Rect2 = flat["region"]
	var size: Vector2 = region.size / RoomKit.TEXELS
	var far: Vector3 = StageSpace.place(size)
	var shape := Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(far.x, far.z, 1.0))
	var group: Dictionary = _group("flats", flat["at"], _quad(), _atlas_paint(FLAT_SHADER), false)
	_add_to(group, Transform3D(shape, StageSpace.place(flat["at"]) + Vector3(0.0, 0.03, 0.0)),
		Color(float(flat["shade"]), 0.0, 0.0), _region(region, flat["turned"]))


func _light_ground(pools: Array[Dictionary]) -> void:
	var material := ShaderMaterial.new()
	material.shader = POOL_SHADER
	material.set_shader_parameter("kind", 1)
	for pool: Dictionary in pools:
		var reach: float = float(pool["radius"]) * 2.2 / StageSpace.PIXELS
		var shape := Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(reach, reach, 1.0))
		var color: Color = pool["color"]
		color.a = 0.75
		_add_to(_group("pools", pool["at"], _quad(), material, false),
			Transform3D(shape, StageSpace.place(pool["at"]) + Vector3(0.0, 0.045, 0.0)),
			color, Color.WHITE)


# --- many of one kind --------------------------------------------------------------


func _group(what: String, at: Vector2, mesh: Mesh, paint: Material, shadow: bool) -> Dictionary:
	var block := Vector2i((at / BLOCK).floor())
	var key: String = "%s %d %d %s" % [what, block.x, block.y, shadow]
	if not _groups.has(key):
		_groups[key] = {"mesh": mesh, "paint": paint, "shadow": shadow, "many": null,
			"places": [] as Array[Transform3D], "colors": [] as Array[Color], "data": [] as Array[Color]}
	return _groups[key]


func _add_to(group: Dictionary, place: Transform3D, color: Color, data: Color) -> void:
	group["places"].append(place)
	group["colors"].append(color)
	group["data"].append(data)


func _finish_groups() -> void:
	for key: String in _groups:
		var group: Dictionary = _groups[key]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.use_custom_data = true
		many.mesh = group["mesh"]
		many.instance_count = group["places"].size()
		for index in many.instance_count:
			many.set_instance_transform(index, group["places"][index])
			many.set_instance_color(index, group["colors"][index])
			many.set_instance_custom_data(index, group["data"][index])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = group["paint"]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		if group["shadow"]:
			if group["paint"] == _paints.get(GROWN_SHADER):
				_shade.add_many(many, StageShade.Kind.CARD, _room.kind.kit.atlas)
			else:
				_shade.add_many(many, StageShade.Kind.LEAVES, _leaves)
		group["many"] = many


var _paints: Dictionary = {}


func _plant_paint(colours: String) -> ShaderMaterial:
	if not _paints.has(colours):
		if _leaves == null:
			_leaves = load(PLANTS + "leaves.png")
		var entry: Array = COLOURS[colours]
		var material := ShaderMaterial.new()
		material.shader = GROWN_SHADER
		material.set_shader_parameter("leaves", _leaves)
		material.set_shader_parameter("low", entry[0])
		material.set_shader_parameter("high", entry[1])
		material.set_shader_parameter("wood", entry[2])
		material.set_shader_parameter("petal", entry[3])
		material.set_shader_parameter("snow", entry[4])
		_paints[colours] = material
	return _paints[colours]


func _atlas_paint(shader: Shader) -> ShaderMaterial:
	if not _paints.has(shader):
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("kind", 5 if shader == FLAT_SHADER else 1)
		material.set_shader_parameter("atlas", _room.kind.kit.atlas)
		if shader == FLAT_SHADER:
			# A rug lies under the ring and the shadow of whoever stands on it.
			material.render_priority = -1
		_paints[shader] = material
	return _paints[shader]


func _region(region: Rect2, turned: bool) -> Color:
	var whole: Vector2 = _room.kind.kit.atlas.get_size()
	var at: Vector2 = region.position / whole
	var size: Vector2 = region.size / whole
	return Color(at.x + size.x, at.y, -size.x, size.y) if turned \
		else Color(at.x, at.y, size.x, size.y)


static func _quad() -> Mesh:
	if not _meshes.has("quad"):
		_meshes["quad"] = QuadMesh.new()
	return _meshes["quad"]


static func mesh_of(path: String) -> Mesh:
	if not _meshes.has(path):
		var scene: Node = (load(path) as PackedScene).instantiate()
		_meshes[path] = (scene.find_children("*", "MeshInstance3D", true, false)[0]
			as MeshInstance3D).mesh
		scene.free()
	return _meshes[path]


static func _box_of(path: String) -> AABB:
	return mesh_of(path).get_aabb()


# --- seeing past tall pieces -------------------------------------------------------


## `foot` is how far the foot is from the left edge, when it is not in the middle.
func _veil(one: Dictionary, size: Vector2, what: Dictionary, foot: float = -1.0) -> void:
	var at: Vector2 = one["at"]
	var left: float = foot if foot >= 0.0 else size.x * 0.5
	what["foot"] = at.y
	what["alpha"] = 1.0
	what["target"] = 1.0
	what["cover"] = Rect2(at.x - left + size.x * 0.04, at.y - size.y + 4.0, size.x * 0.92, size.y - 2.0)
	_veils.append(what)


## `people` are the feet of everyone who must stay in sight, the hero first, `shots` the bullets
## near the hero, `view` the part of the map shown.
func see_past(people: PackedVector2Array, shots: PackedVector2Array, view: Rect2, delta: float) -> void:
	_turn = (_turn + 1) % VEIL_EVERY
	if _turn == 0:
		_near.clear()
		var wide: Rect2 = view.grow(90.0)
		for veil: Dictionary in _veils:
			var cover: Rect2 = veil["cover"]
			if not wide.intersects(cover):
				continue
			_near.append(veil)
			veil["target"] = 1.0
			for index in people.size():
				var at: Vector2 = people[index]
				var behind: bool = at.y < float(veil["foot"]) and cover.has_point(at)
				# A round crown reaches over whoever stands just before the trunk.
				if index == 0 and not behind:
					behind = at.y < float(veil["foot"]) + UNDER and cover.has_point(at - Vector2(0.0, HEAD))
				if behind:
					veil["target"] = VEILED if index == 0 else VEILED_SPIRIT
					break
			if veil["target"] <= VEILED_SHOT:
				continue
			for at: Vector2 in shots:
				if at.y < float(veil["foot"]) and cover.has_point(at - Vector2(0.0, Flight.HEIGHT)):
					veil["target"] = VEILED_SHOT
					break
	for veil: Dictionary in _near:
		var alpha: float = veil["alpha"]
		if is_equal_approx(alpha, veil["target"]):
			continue
		alpha = move_toward(alpha, veil["target"], VEIL_SPEED * delta)
		veil["alpha"] = alpha
		if veil.has("figure"):
			(veil["figure"] as StageModel).set_shown(alpha)
		elif veil.has("data"):
			var data: Color = veil["data"]
			data.g = alpha
			(veil["group"]["many"] as MultiMesh).set_instance_custom_data(veil["index"], data)
		else:
			var color: Color = veil["color"]
			color.a = alpha
			(veil["group"]["many"] as MultiMesh).set_instance_color(veil["index"], color)
