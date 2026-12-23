class_name TitleStage
extends Node3D
## The first picture of the game: a small round world of paper that rolls along under six heroes.
##
## They run for the next beacon with half of the night at their heels, and a very large frog. One
## after the other the six places of the journey come over the edge of the world; whatever beacon
## they pass catches fire. Now and then somebody turns round and hits back. A tap makes everyone
## leap and blows the whole pack off.
##
## It is watched from a distance and a little from above, like the fight: people who are busy, not
## faces up close.

## The frog has landed and has an opinion.
signal frog_spoke

const SKY_SHADER: Shader = preload("res://shaders/stage/title_sky.gdshader")
const HILL_SHADER: Shader = preload("res://shaders/stage/title_hill.gdshader")
## Where the moon rabbits work on the sheet of the sky, and how far they reach.
const MOON := Vector2(-21.8, -1.9)
const MOON_SIZE: float = 4.4
const CLOUD_SHADER: Shader = preload("res://shaders/stage/title_cloud.gdshader")
const GROUND_SHADER: Shader = preload("res://shaders/stage/title_ground.gdshader")
const FLAME_SHADER: Shader = preload("res://shaders/stage/flame.gdshader")
const BLOB_SHADER: Shader = preload("res://shaders/stage/blob.gdshader")
const PLANT_SHADER: Shader = preload("res://shaders/stage/plant.gdshader")
const GRASS: Texture2D = preload("res://assets/custom/world/storybook/forest_ground.png")
const EARTH: Texture2D = preload("res://assets/custom/world/storybook/camp_ground.png")
const SNOW: Texture2D = preload("res://assets/custom/world/storybook/frost_ground.png")
const ROAD: Texture2D = preload("res://assets/custom/world/storybook/forest_road.png")

const HERO_IDS: PackedStringArray = ["warden", "dancer", "eclipse", "keeper", "knight", "sage"]
const LINE: float = 0.024
const LEAN: float = 0.1

## The camera keeps the width, so a tablet sees more sky and more grass, and nobody is cut off.
const VIEW: Vector3 = Vector3(0.0, 12.4, 33.0)
const LOOK: Vector3 = Vector3(0.0, 3.45, 0.0)
const FIELD: float = 43.0
## The paper behind was laid out for a lower and nearer camera. It is carried along, larger.
const PAPER_VIEW: Vector3 = Vector3(0.0, 4.6, 26.0)
const PAPER_LOOK: Vector3 = Vector3(0.0, 2.65, 0.0)
const PAPER_SCALE: float = 1.7
## A taller screen looks up a little: more night, less grass.
const LIFT: float = 6.5
const FLATTEST: float = 0.446
const SWAY: Vector2 = Vector2(0.5, 0.25)

const AMBIENT: Color = Color("a39cd6")
const MOONLIGHT: Color = Color("e2e0ff")
const FIRE: Color = Color("ffa04a")

## `[middle x, height, depth, height of the ridge, pace, seed, firs, colour, how fast it passes]`,
## far to near.
const HILLS: Array = [
	[0.0, -0.9, -42.0, 2.7, 0.085, 1.3, Vector2(0.0, 1.0), Color("6d6aa6"), 0.12],
	[0.0, -1.0, -33.0, 2.1, 0.12, 4.4, Vector2(0.0, 1.0), Color("4f5a94"), 0.24],
	[0.0, -0.9, -25.0, 1.5, 0.16, 2.2, Vector2(1.2, 0.9), Color("35497c"), 0.42],
]

## The round world: how far its top is from its middle, and how fast it goes by under the feet.
const WORLD: float = 19.0
const SPEED: float = 3.7
const NEAR: float = 13.0
const FAR: float = -10.0
## Beyond this angle from the top nothing of the world is seen.
const EDGE: float = 1.05
## The six places lie round the world in the order of the journey, and each has its beacon.
const PLACES: PackedStringArray = ["forest", "field", "camp", "frost", "marsh", "ruins"]
const BEACON_Z: float = -2.5
## A beacon catches fire here: a little ahead of the one who runs in front.
const KINDLED_AT: float = 7.4

## What stands in each place: `[model, along the road, across it, size, turn]`. Along runs from
## -0.5 to 0.5 of the place, across is away from the player when it is negative.
const THINGS: Dictionary = {
	"forest": [["props/house_tree", -0.3, -6.0, 5.1, -0.1], ["props/mushroom", 0.17, -2.4, 1.3, 0.3],
		["props/mushroom", 0.21, -3.1, 0.9, 1.2], ["props/lantern_stone", -0.13, -1.9, 1.8, 0.0]],
	"field": [["props/windmill", -0.24, -5.6, 5.8, 0.25], ["props/scarecrow", 0.19, -2.3, 2.0, -0.3],
		["props/well", 0.33, -4.0, 2.0, -0.4]],
	"camp": [["props/tent", -0.27, -4.4, 3.9, 0.4], ["props/tent", 0.29, -5.0, 3.5, -0.5],
		["props/caravan", 0.08, -6.0, 3.4, -0.2]],
	"frost": [["props/hut", -0.26, -5.0, 4.0, 0.3], ["props/lantern_stone", 0.15, -1.9, 1.9, 0.0],
		["props/inn", 0.3, -6.6, 5.1, -0.3]],
	"marsh": [["props/mushroom", -0.2, -2.8, 2.1, 0.2], ["props/mushroom", -0.15, -1.9, 1.3, 1.0],
		["props/altar", 0.27, -4.2, 2.4, -0.2], ["props/mushroom", 0.13, -3.6, 2.7, 2.0]],
	"ruins": [["props/arch", -0.24, -4.6, 4.5, 0.2], ["props/statue", 0.17, -3.4, 3.0, -0.3],
		["props/shrine", 0.33, -5.6, 3.8, -0.3]],
}
## `[plant, along, across, size, colours]`; the names of the colours are those of `StageRoom`.
const PLANTS: Dictionary = {
	"forest": [["pine0", 0.36, -3.7, 2.6, "fir"], ["tree0", 0.24, -5.0, 2.9, "forest"],
		["pine1", -0.46, -4.8, 2.7, "fir"], ["tree2", 0.21, -4.5, 2.2, "blossom"],
		["bush", -0.1, 6.4, 1.2, "forest"], ["bloom", 0.3, 5.6, 1.0, "forest"]],
	"field": [["tree1", 0.21, -4.6, 2.2, "meadow"], ["tree2", 0.44, -4.6, 2.1, "dry"],
		["bloom", -0.05, -3.6, 1.0, "meadow"], ["bloom", -0.38, -2.8, 1.1, "meadow"],
		["bloom", -0.3, 6.0, 1.1, "meadow"], ["bush", 0.25, 6.4, 1.1, "meadow"]],
	"camp": [["pine0", -0.45, -4.3, 2.4, "dry"], ["tree2", -0.21, -4.8, 2.2, "dry"],
		["pine1", 0.46, -5.0, 2.4, "fir"], ["bush", 0.02, 6.2, 1.1, "dry"]],
	"frost": [["pine0", -0.42, -4.0, 2.6, "snow"], ["pine1", -0.21, -4.6, 2.9, "snow"],
		["pine0", 0.21, -3.6, 2.1, "snow"], ["pine1", 0.46, -3.7, 2.4, "snow"],
		["bush", -0.2, 6.2, 1.1, "snow"], ["bush", 0.28, 6.8, 1.3, "snow"]],
	"marsh": [["tree2", -0.38, -4.3, 2.6, "marsh"], ["tree0", 0.21, -4.8, 2.6, "marsh"],
		["tree2", 0.42, -4.2, 2.4, "marsh"], ["bloom", -0.15, 6.0, 1.1, "marsh"],
		["bush", 0.2, 6.4, 1.2, "marsh"]],
	"ruins": [["tree1", -0.42, -4.6, 2.4, "ruins"], ["tree0", 0.21, -5.0, 2.6, "ruins"],
		["bush", 0.44, -3.2, 1.2, "ruins"], ["bloom", 0.1, 6.0, 1.1, "ruins"],
		["bush", -0.25, 6.4, 1.2, "ruins"]],
}
## Grass on the ground of each place, and its colours.
const TUFTS: int = 34
const TUFT_COLOURS: PackedStringArray = ["forest", "meadow", "dry", "snow", "marsh", "ruins"]

## Who runs where: along the road (to the right is ahead) and across it, and what they do about
## the pack: `[what, seconds until it comes again, seconds before the first time]`.
const RUNNERS: Dictionary = {
	"warden": {"at": Vector2(5.0, 2.9), "does": ["hop", 4.6, 1.6]},
	"knight": {"at": Vector2(3.7, 0.3), "does": ["shoot", 5.2, 3.4]},
	"keeper": {"at": Vector2(-0.5, 1.9), "does": ["trip", 7.4, 5.0]},
	"dancer": {"at": Vector2(-3.0, -0.3), "does": ["hop", 3.1, 2.2]},
	"sage": {"at": Vector2(-2.0, 2.9), "does": ["shoot", 3.7, 1.0]},
	"eclipse": {"at": Vector2(-4.8, 1.9), "does": ["swing", 2.9, 2.0]},
}
const CART: Vector2 = Vector2(1.15, 1.9)
const CART_SIZE: float = 2.0
const RABBIT: Vector2 = Vector2(7.6, 1.5)
## The pack: `[model, size, look, along, across, height, how it moves]`.
const PACK: Array = [
	["spirits/stalker", 1.5, {"gait": 1.0, "lift": 1.5, "rim": 1.0}, -6.6, 3.0, 0.0, "run"],
	["spirits/ember", 1.05, {"glow": 0.3, "lift": 1.45, "rim": 1.0}, -6.7, 0.2, 0.0, "hop"],
	["spirits/swarm", 1.15, {"flap": 0.75, "flap_from": 0.12, "glow": 0.25, "lift": 1.6}, -6.3, 1.6, 2.2, "fly"],
	["spirits/swarm", 1.0, {"flap": 0.75, "flap_from": 0.12, "glow": 0.25, "lift": 1.6}, -7.4, 4.6, 3.1, "fly"],
	["spirits/wisp", 1.05, {"glow": 0.12, "lift": 1.3, "rim": 1.0}, -8.0, -1.0, 0.9, "fly"],
	["spirits/swarm", 1.1, {"flap": 0.75, "flap_from": 0.12, "glow": 0.25, "lift": 1.6}, -8.9, -0.6, 3.6, "fly"],
]
## So near that its broad back stays before everything that stands beside the road.
const FROG: Vector2 = Vector2(-10.3, 3.3)
const FROG_SIZE: float = 4.3
const FROG_HOP: float = 1.3
## Every how many jumps it says so.
const FROG_TALK: int = 9
const RABBIT_HOP: float = 0.56
const RUN_STRIDE: float = 3.4
const HOP: float = 0.62
## Ahead is to the right, turned a little to the player.
const AHEAD: float = PI * 0.5 - 0.42
## Seconds a spirit that was hit is gone.
const GONE: float = 2.6
const SHOT_SPEED: float = 15.0
const SHOT_SIZE: float = 0.62

var _camera: Camera3D = null
var _paper: Node3D = null
var _hills: Array[ShaderMaterial] = []
var _moon: MoonRabbits = null
var _clouds: Array[Dictionary] = []
var _drum: Node3D = null
## The first beacon already burns over the first picture.
var _turned: float = 0.33
var _fire: OmniLight3D = null
var _embers: CPUParticles3D = null
var _beacons: Array[Dictionary] = []
var _standing: Array[Dictionary] = []
var _shadows: StageSpots = null
var _people: Array[Dictionary] = []
var _lumi: StageHero = null
var _cart: Dictionary = {}
var _rabbit: Dictionary = {}
var _frog: Dictionary = {}
var _frog_jumps: int = 0
var _pack: Array[Dictionary] = []
var _shots: Array[Dictionary] = []
var _puffs: Array[CPUParticles3D] = []
var _next_puff: int = 0
var _clock: float = 0.0
var _flare: float = 0.0
var _still: bool = false


## How far the ground is from the middle of the world there: it falls off to the back and to the
## player, so the world is round both ways.
static func reach(across: float) -> float:
	var back: float = minf(across + 2.5, 0.0)
	var front: float = maxf(across - 3.0, 0.0)
	return WORLD - 0.045 * back * back - 0.03 * front * front


## A place on the world as it stands still: `along` in units of ground from the top.
static func seat(along: float, across: float, up: float = 0.0) -> Transform3D:
	var angle: float = along / WORLD
	var out := Vector3(sin(angle), cos(angle), 0.0)
	return Transform3D(Basis(Vector3.BACK, -angle),
		out * (reach(across) + up) + Vector3(0.0, -WORLD, across))


## The same on the turning drum, whose own middle is the middle of the world.
static func _rooted(angle: float, across: float) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, -angle),
		Vector3(sin(angle), cos(angle), 0.0) * reach(across) + Vector3(0.0, 0.0, across))


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	_build_light()
	_build_paper()
	_build_world()
	_build_things()
	_build_plants()
	_build_people()
	_build_pack()
	_settle(0.0)


func _build_light() -> void:
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("152038")
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = AMBIENT
	air.ambient_light_energy = 0.95
	var world := WorldEnvironment.new()
	world.environment = air
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38.0, -34.0, 0.0)
	moon.light_color = MOONLIGHT
	moon.light_energy = 0.8
	add_child(moon)
	_fire = OmniLight3D.new()
	_fire.light_color = FIRE
	_fire.omni_range = 12.0
	_fire.omni_attenuation = 1.1
	add_child(_fire)
	_camera = Camera3D.new()
	_camera.fov = FIELD
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.near = 1.0
	_camera.far = 240.0
	add_child(_camera)
	_camera.look_at_from_position(VIEW, LOOK)
	_camera.make_current()
	get_viewport().size_changed.connect(_reshape)
	_reshape()


func _reshape() -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	_camera.v_offset = maxf(view.y / maxf(view.x, 1.0) - FLATTEST, 0.0) * LIFT


func _sheet(shader: Shader, wide: Vector2, at: Vector3, order: int) -> MeshInstance3D:
	var sheet := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = wide
	sheet.mesh = quad
	var paint := ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter("grain", Paper.GRAIN)
	paint.render_priority = order
	sheet.material_override = paint
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.position = at
	_paper.add_child(sheet)
	return sheet


func _build_paper() -> void:
	_paper = Node3D.new()
	_paper.name = "Paper"
	var laid := Transform3D(Basis(), PAPER_VIEW).looking_at(PAPER_LOOK)
	var seen := Transform3D(Basis(), VIEW).looking_at(LOOK)
	_paper.transform = seen.scaled_local(Vector3.ONE * PAPER_SCALE) * laid.affine_inverse()
	add_child(_paper)
	var sky: MeshInstance3D = _sheet(SKY_SHADER, Vector2(120.0, 80.0), Vector3(0.0, 7.0, -52.0), -5)
	(sky.material_override as ShaderMaterial).set_shader_parameter("span", Vector2(120.0, 80.0))
	(sky.material_override as ShaderMaterial).set_shader_parameter("moon", MOON)
	(sky.material_override as ShaderMaterial).set_shader_parameter("moon_size", MOON_SIZE)
	_moon = MoonRabbits.new(MOON, MOON_SIZE)
	_moon.position = sky.position + Vector3(MOON.x, MOON.y, 0.1)
	_paper.add_child(_moon)
	for hill: Array in HILLS:
		var span := Vector2(110.0, 26.0)
		var sheet: MeshInstance3D = _sheet(HILL_SHADER, span,
			Vector3(hill[0], hill[1] - span.y * 0.2, hill[2]), 0)
		var paint: ShaderMaterial = sheet.material_override
		paint.set_shader_parameter("span", span)
		paint.set_shader_parameter("steep", hill[3])
		paint.set_shader_parameter("pace", hill[4])
		paint.set_shader_parameter("seed", hill[5])
		paint.set_shader_parameter("firs", hill[6])
		paint.set_shader_parameter("dye", hill[7])
		_hills.append(paint)
	for index in 4:
		var wide: float = [9.0, 6.4, 7.6, 5.0][index]
		var cloud: MeshInstance3D = _sheet(CLOUD_SHADER, Vector2(wide, wide * 0.5), Vector3(
			[-10.0, 10.5, 23.0, -31.0][index], [0.9, 9.4, 3.0, 9.6][index],
			[-44.0, -47.0, -45.0, -48.0][index]), index - 4)
		var paint: ShaderMaterial = cloud.material_override
		paint.set_shader_parameter("seed", float(index) * 1.7 + 0.3)
		paint.set_shader_parameter("dye", [Color("9a93cf"), Color("5f62a3"), Color("8783c4"), Color("4c4f8e")][index])
		_clouds.append({"sheet": cloud, "x": cloud.position.x, "pace": [0.26, 0.15, 0.2, 0.12][index]})


func _new_flame(size: float) -> MeshInstance3D:
	var flame := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size * 1.3)
	quad.center_offset = Vector3(0.0, size * 0.65, 0.0)
	flame.mesh = quad
	var paint := ShaderMaterial.new()
	paint.shader = FLAME_SHADER
	paint.set_shader_parameter("warm", Color(1.0, 0.45, 0.14))
	flame.material_override = paint
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return flame


## The ground: a strip that is bent into a ring. Its texture runs with the angle.
func _build_world() -> void:
	_drum = Node3D.new()
	_drum.name = "World"
	_drum.position = Vector3(0.0, -WORLD, 0.0)
	add_child(_drum)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns: int = 144
	var rows: int = 24
	for row in rows + 1:
		for column in columns + 1:
			var across: float = lerpf(FAR, NEAR, float(row) / rows)
			var angle: float = TAU * column / columns
			var slope: float = (reach(across + 0.1) - reach(across - 0.1)) / 0.2
			tool.set_normal(Vector3(sin(angle), cos(angle), -slope).normalized())
			tool.set_uv(Vector2(float(column) / columns, across))
			tool.add_vertex(_rooted(angle, across).origin)
	for row in rows:
		for column in columns:
			var corner: int = row * (columns + 1) + column
			for index: int in [0, 1, columns + 1, 1, columns + 2, columns + 1]:
				tool.add_index(corner + index)
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = tool.commit()
	var paint := ShaderMaterial.new()
	paint.shader = GROUND_SHADER
	paint.set_shader_parameter("grass", GRASS)
	paint.set_shader_parameter("earth", EARTH)
	paint.set_shader_parameter("snow", SNOW)
	paint.set_shader_parameter("road_tex", ROAD)
	paint.set_shader_parameter("grain", Paper.GRAIN)
	paint.set_shader_parameter("around", TAU * WORLD)
	ground.material_override = paint
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drum.add_child(ground)
	_shadows = StageSpots.make(BLOB_SHADER, 0.0)
	_shadows.custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	add_child(_shadows)


## The angle of a spot in one of the six places.
static func _angle_of(place: int, along: float) -> float:
	return TAU * (place + 0.5 + along) / PLACES.size()


func _build_things() -> void:
	for place in PLACES.size():
		var angle: float = _angle_of(place, 0.0)
		var hearth: StageModel = _stand("props/beacon", angle, BEACON_Z, 3.1, 0.0)
		var flame: MeshInstance3D = _new_flame(2.0)
		flame.transform = _rooted(angle, BEACON_Z + 0.3).translated_local(Vector3(0.0, 1.2, 0.0))
		_drum.add_child(flame)
		_beacons.append({"angle": angle, "hearth": hearth, "flame": flame, "lit": 0.0})
		for thing: Array in THINGS[PLACES[place]]:
			_stand(thing[0], _angle_of(place, thing[1]), thing[2], thing[3], thing[4])
	_fire.light_energy = 0.0
	_embers = _new_scraps(18, 2.4, Color(1.0, 0.84, 0.42), Color(0.86, 0.25, 0.12))
	# The fire has burnt for a while: a spark that is still to be born shows as a black speck in it.
	_embers.preprocess = _embers.lifetime
	_embers.direction = Vector3.UP
	_embers.spread = 24.0
	_embers.gravity = Vector3(-0.3, 0.5, 0.0)
	_embers.initial_velocity_min = 0.7
	_embers.initial_velocity_max = 1.8
	for _i in 4:
		var puff: CPUParticles3D = _new_scraps(16, 0.7, Color("f2ecff"), Color("6f63c9"))
		puff.one_shot = true
		puff.emitting = false
		puff.explosiveness = 0.95
		puff.spread = 180.0
		puff.gravity = Vector3(0.0, -7.0, 0.0)
		puff.initial_velocity_min = 2.4
		puff.initial_velocity_max = 5.6
		_puffs.append(puff)


func _stand(model: String, angle: float, across: float, size: float, yaw: float) -> StageModel:
	var holder := Node3D.new()
	holder.transform = _rooted(angle, across)
	_drum.add_child(holder)
	var figure: StageModel = StageModel.make(model, size, 0.0, {"lift": 1.04, "rim": 0.6}, LINE)
	figure.rotation.y = yaw
	holder.add_child(figure)
	_standing.append({"angle": angle, "holder": holder, "across": across, "wide": figure.girth})
	return figure


## Torn paper that flies about: sparks over a fire, or what is left of a spirit.
func _new_scraps(many: int, seconds: float, from: Color, to: Color) -> CPUParticles3D:
	var scraps := CPUParticles3D.new()
	scraps.amount = many
	scraps.lifetime = seconds
	scraps.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	scraps.emission_sphere_radius = 0.35
	scraps.scale_amount_min = 0.6
	scraps.scale_amount_max = 1.5
	scraps.angle_min = -180.0
	scraps.angle_max = 180.0
	scraps.angular_velocity_min = -260.0
	scraps.angular_velocity_max = 260.0
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 1.0))
	fade.add_point(Vector2(0.6, 0.8))
	fade.add_point(Vector2(1.0, 0.0))
	scraps.scale_amount_curve = fade
	var glow := Gradient.new()
	glow.set_color(0, from)
	glow.set_color(1, to)
	scraps.color_ramp = glow
	var scrap: ArrayMesh = _scrap()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	scrap.surface_set_material(0, paint)
	scraps.mesh = scrap
	add_child(scraps)
	return scraps


func _build_plants() -> void:
	var leaves: Texture2D = load(StageRoom.PLANTS + "leaves.png")
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for place in PLACES.size():
		var all: Array = (PLANTS[PLACES[place]] as Array).duplicate()
		for _i in TUFTS:
			var across: float = dice.randf_range(-6.5, 8.5)
			if across > -1.6 and across < 5.0:
				across = 5.0 + dice.randf() * 3.5 if dice.randf() < 0.6 else -1.8 - dice.randf() * 2.0
			all.append(["grass", dice.randf_range(-0.5, 0.5), across, dice.randf_range(0.6, 1.1),
				TUFT_COLOURS[place]])
		var groups: Dictionary = {}
		for plant: Array in all:
			var key: String = "%s/%s" % [plant[0], plant[4]]
			if not groups.has(key):
				groups[key] = [] as Array[Transform3D]
			groups[key].append(_rooted(_angle_of(place, plant[1]), plant[2]) * Transform3D(
				Basis(Vector3.UP, dice.randf_range(0.0, TAU)).scaled(Vector3.ONE * float(plant[3])), Vector3.ZERO))
		for key: String in groups:
			var parts: PackedStringArray = key.split("/")
			var colours: Array = StageRoom.COLOURS[parts[1]]
			var paint := ShaderMaterial.new()
			paint.shader = PLANT_SHADER
			paint.set_shader_parameter("leaves", leaves)
			for index in 5:
				paint.set_shader_parameter(["low", "high", "wood", "petal", "snow"][index], colours[index])
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.use_colors = true
			many.use_custom_data = true
			many.mesh = StageRoom.mesh_of(StageRoom.PLANTS + parts[0] + ".glb")
			many.instance_count = groups[key].size()
			for index in many.instance_count:
				many.set_instance_transform(index, groups[key][index])
				many.set_instance_color(index, Color.WHITE)
				many.set_instance_custom_data(index, Color(0.92, 1.0, dice.randf() * 0.5))
			var node := MultiMeshInstance3D.new()
			node.multimesh = many
			node.material_override = paint
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_drum.add_child(node)


func _new_hero(id: String) -> StageHero:
	var kind: Hero = null if id == "lumi" else load("res://resources/heroes/%s.tres" % id) as Hero
	var figure: StageHero = StageHero.for_hero(id,
		kind != null and WeaponRig.is_gun(kind.attack_profile), Color.WHITE, ["walk", "talk"])
	figure.name = id.capitalize()
	figure.lean_back = LEAN
	figure.set_plain()
	return figure


## Everybody who moves sits in a holder that follows the curve of the world.
func _carry(figure: StageModel) -> Dictionary:
	var holder := Node3D.new()
	add_child(holder)
	holder.add_child(figure)
	return {"holder": holder, "figure": figure, "up": 0.0, "turn": 0.0}


func _build_people() -> void:
	for id: String in RUNNERS:
		var one: Dictionary = _carry(_new_hero(id))
		var kind := load("res://resources/heroes/%s.tres" % id) as Hero
		one.merge({"id": id, "at": RUNNERS[id]["at"], "does": RUNNERS[id]["does"][0],
			"every": RUNNERS[id]["does"][1], "left": RUNNERS[id]["does"][2], "back": 0.0,
			"shape": StageShots.OWN[kind.attack_profile],
			"colour": kind.accent if kind.accent.s > 0.25 else Color("63b2ff"), "sway": hash(id) % 100 * 0.063})
		(one["figure"] as StageHero).move("run", SPEED / RUN_STRIDE)
		_people.append(one)
	_cart = _carry(StageModel.make("props/cart", CART_SIZE, 0.0, {"lift": 1.08, "rim": 0.7}, LINE))
	# Somebody has to keep the flame of the lantern dry, and the roof has the better view.
	_lumi = _new_hero("lumi")
	(_cart["holder"] as Node3D).add_child(_lumi)
	_lumi.scale = Vector3.ONE * 0.86
	_rabbit = _carry(StageModel.make("props/rabbit", 1.2, 0.0, {"lift": 1.15, "rim": 0.8}, LINE))


func _build_pack() -> void:
	for kind: Array in PACK:
		var one: Dictionary = _carry(StageModel.make(kind[0], kind[1], 0.0, kind[2], LINE))
		one.merge({"along": kind[3], "across": kind[4], "high": kind[5], "way": kind[6], "gone": 0.0,
			"wide": kind[1], "beat": _pack.size() * 1.7})
		_pack.append(one)
	_frog = _carry(StageModel.make("guardians/marsh", FROG_SIZE, 0.0, {"lift": 1.1, "rim": 0.8}, LINE * 1.3))
	for _i in 4:
		# The same shots as in a night. Their paint takes its colour from a crowd, so each is a crowd of one.
		var ball := MultiMeshInstance3D.new()
		var one := MultiMesh.new()
		one.transform_format = MultiMesh.TRANSFORM_3D
		one.use_colors = true
		one.use_custom_data = true
		one.instance_count = 1
		one.set_instance_transform(0, Transform3D.IDENTITY)
		one.set_instance_color(0, Color.WHITE)
		ball.multimesh = one
		ball.material_override = StageShots.paint_for(false)
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ball.visible = false
		add_child(ball)
		_shots.append({"ball": ball, "prey": {}, "wheel": false, "age": 0.0})


## Everyone holds still, and the camera too. The fire still burns.
func set_still(still: bool) -> void:
	_still = still
	_embers.emitting = not still
	for one: Dictionary in _people:
		_freeze(one["figure"], still, "run")
	_freeze(_lumi, still, "idle")
	if not still:
		return
	# Nobody hangs in a jump, and no shot is on its way, while the picture stands.
	for one: Dictionary in _people + _pack + [_cart, _rabbit, _frog]:
		one["up"] = 0.0
	for one: Dictionary in _pack:
		one["gone"] = 0.0
	for shot: Dictionary in _shots:
		(shot["ball"] as Node3D).visible = false
	_settle(0.0)


func _freeze(figure: StageHero, still: bool, clip: String) -> void:
	if still:
		figure.pose(clip, 0.3)
	else:
		figure.hold_still(false)


func is_still() -> bool:
	return _still


func heroes_shown() -> int:
	var count: int = 0
	for one: Dictionary in _people:
		if one["id"] in HERO_IDS and (one["figure"] as Node3D).is_visible_in_tree():
			count += 1
	return count


## Where one of them is seen on the screen.
func seen_rect(id: String) -> Rect2:
	var figure: Node3D = _lumi if id == "lumi" else null
	for one: Dictionary in _people:
		if one["id"] == id:
			figure = one["figure"]
	if figure == null:
		return Rect2()
	var foot: Vector2 = _camera.unproject_position(figure.global_position)
	var head: Vector2 = _camera.unproject_position(figure.global_transform * Vector3(0.0, 2.1, 0.0))
	var wide: float = (foot.y - head.y) * 0.62
	return Rect2(foot.x - wide * 0.5, head.y, wide, foot.y - head.y)


## What a store capture has to prove: the stage is up, everyone is on it and a fire burns.
func evidence() -> Dictionary:
	var screen: Rect2 = get_viewport().get_visible_rect()
	var on_screen: int = 0
	for id: String in HERO_IDS:
		if screen.has_point(seen_rect(id).get_center()):
			on_screen += 1
	var hearths: int = 0
	var fires: int = 0
	for beacon: Dictionary in _beacons:
		var hearth: Node3D = beacon["hearth"]
		if absf(_from_top(beacon["angle"])) < EDGE and hearth.is_visible_in_tree() \
				and screen.has_point(_camera.unproject_position(hearth.global_position)):
			hearths += 1
			fires += int(float(beacon["lit"]) > 0.5)
	var state: Dictionary = {
		"stage_script_path": (get_script() as Script).resource_path,
		"stage_visible_in_tree": is_visible_in_tree(),
		"stage_camera_current": _camera.current,
		"stage_heroes_shown": heroes_shown(),
		"stage_heroes_on_screen": on_screen,
		"stage_hearth_on_screen": hearths > 0,
		"stage_fire_lit": fires > 0,
	}
	state["stage_ready"] = state["stage_visible_in_tree"] and state["stage_camera_current"] \
		and state["stage_heroes_shown"] == HERO_IDS.size() \
		and state["stage_heroes_on_screen"] == HERO_IDS.size() \
		and state["stage_hearth_on_screen"] and state["stage_fire_lit"]
	return state


## A torn corner of paper, for the sparks above the fire.
static func _scrap() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim: Array[Vector2] = [
		Vector2(-0.055, -0.02), Vector2(0.01, 0.05), Vector2(0.05, 0.012), Vector2(0.008, -0.045)]
	for corner: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(Color.WHITE)
		tool.add_vertex(Vector3(rim[corner].x, rim[corner].y, 0.0))
	return tool.commit()


## The fire leaps up, everybody with it, and the pack is blown off the road.
func flare() -> void:
	_flare = 1.0
	if _still:
		return
	for one: Dictionary in _people + [_cart, _rabbit]:
		one["up"] = HOP
	for one: Dictionary in _pack:
		_knock(one)


func _process(delta: float) -> void:
	_flare = move_toward(_flare, 0.0, delta * 1.3)
	_settle(delta)


## How far something on the drum is from the top of the world, to the right.
func _from_top(angle: float) -> float:
	return wrapf(angle - _turned, -PI, PI)


func _settle(delta: float) -> void:
	_shadows.begin()
	if not _still:
		_clock += delta
		_turned = wrapf(_turned + SPEED / WORLD * delta, 0.0, TAU)
		_camera.position = VIEW + Vector3(sin(_clock * 0.21) * SWAY.x, sin(_clock * 0.17 + 1.0) * SWAY.y, 0.0)
		_moon.play(_clock)
		for cloud: Dictionary in _clouds:
			(cloud["sheet"] as Node3D).position.x = wrapf(cloud["x"] - _clock * float(cloud["pace"]), -34.0, 34.0)
		for index in _hills.size():
			_hills[index].set_shader_parameter("shift", _clock * SPEED * float(HILLS[index][8]))
	_drum.rotation.z = _turned
	for thing: Dictionary in _standing:
		var off: float = _from_top(thing["angle"])
		(thing["holder"] as Node3D).visible = absf(off) < EDGE
		if absf(off) < EDGE:
			_shade(off * WORLD, thing["across"], float(thing["wide"]) * 1.15, 0.5)
	_burn(delta)
	for one: Dictionary in _people:
		_run(one, delta)
	_roll_the_cart(delta)
	_hop_ahead(delta)
	for one: Dictionary in _pack:
		_hunt(one, delta)
	_leap_after(delta)
	for shot: Dictionary in _shots:
		_fly(shot, delta)
	_shadows.finish()


## A beacon catches fire as the runners come to it, and goes out behind the edge of the world.
func _burn(delta: float) -> void:
	var flicker: float = 0.0 if _still else sin(_clock * 9.1) * 0.05 + sin(_clock * 14.3 + 1.0) * 0.04
	var nearest: Dictionary = {}
	for beacon: Dictionary in _beacons:
		var off: float = _from_top(beacon["angle"])
		var wanted: float = 1.0 if off * WORLD < KINDLED_AT and off > -EDGE else 0.0
		if wanted == 0.0 or _still or _clock <= 0.0:
			beacon["lit"] = wanted
		else:
			beacon["lit"] = move_toward(beacon["lit"], 1.0, delta * 2.4)
		var grown: float = beacon["lit"]
		# It leaps past its size before it settles.
		var size: float = grown * (1.0 + 0.9 * sin(grown * PI)) * (1.0 + 0.6 * _flare)
		var flame: MeshInstance3D = beacon["flame"]
		flame.visible = grown > 0.01 and absf(off) < EDGE
		(flame.material_override as ShaderMaterial).set_shader_parameter("size", size)
		if grown > 0.0 and (nearest.is_empty() or absf(off) < absf(_from_top(nearest["angle"]))):
			nearest = beacon
	if nearest.is_empty():
		_fire.light_energy = 0.0
		return
	var at: Transform3D = seat(_from_top(nearest["angle"]) * WORLD, BEACON_Z + 1.6, 2.6)
	_fire.position = at.origin
	_fire.light_energy = (3.4 + flicker * 4.0) * float(nearest["lit"]) * (1.0 + 0.75 * _flare)
	_embers.position = at.origin + Vector3(0.0, -0.4, -1.2)


func _shade(along: float, across: float, wide: float, dark: float) -> void:
	_shadows.lay(seat(along, across, 0.05), Vector2(wide, wide * 0.8), Color(0.03, 0.03, 0.1, dark))


## Put a runner where it is on the curve, in the air if it leaps.
func _place(one: Dictionary, along: float, across: float, up: float, yaw: float, delta: float,
		wide: float) -> void:
	one["up"] = maxf(float(one["up"]) - delta, 0.0)
	var jumped: float = 1.0 - float(one["up"]) / HOP
	var leap: float = sin(jumped * PI) * 0.95 if one["up"] > 0.0 else 0.0
	# Stretch on the way up, squash on the way down.
	var stretch: float = 1.0 + (0.1 * sin(jumped * TAU) if one["up"] > 0.0 else 0.0)
	var holder: Node3D = one["holder"]
	holder.transform = seat(along, across, up + leap) \
		* Transform3D(Basis.from_scale(Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch))), Vector3.ZERO)
	var figure: StageModel = one["figure"]
	figure.face(yaw, delta * 9.0 if delta > 0.0 else 1.0)
	figure.settle_lean(float(one["turn"]))
	_shade(along, across, wide, 0.5 * (1.0 - 0.5 * minf((up + leap) * 0.4, 1.0)))


func _run(one: Dictionary, delta: float) -> void:
	var figure: StageHero = one["figure"]
	var at: Vector2 = one["at"]
	if not _still:
		at += Vector2(sin(_clock * 0.9 + one["sway"]) * 0.35, sin(_clock * 0.63 + one["sway"] * 2.0) * 0.22)
		one["left"] = float(one["left"]) - delta
		one["back"] = maxf(float(one["back"]) - delta, 0.0)
		if one["left"] <= 0.0:
			one["left"] = one["every"]
			_act(one)
	var yaw: float = -AHEAD * 0.9 if one["back"] > 0.0 else AHEAD
	_place(one, at.x, at.y, 0.0, yaw, delta, 1.15)
	if figure.gun and not _still:
		figure.aim(one["back"] > 0.0, delta)


func _act(one: Dictionary) -> void:
	var figure: StageHero = one["figure"]
	match one["does"]:
		"hop":
			one["up"] = HOP
		"trip":
			figure.jolt()
			_cart["up"] = HOP * 0.7
		"swing":
			var prey: Dictionary = _nearest_prey(one["at"])
			if prey.is_empty():
				return
			one["back"] = 0.55
			figure.swing(0.42)
			_knock(prey)
		"shoot":
			var prey: Dictionary = _nearest_prey(one["at"])
			if prey.is_empty():
				return
			one["back"] = 0.7
			for shot: Dictionary in _shots:
				if (shot["ball"] as Node3D).visible:
					continue
				var ball := shot["ball"] as MultiMeshInstance3D
				ball.multimesh.mesh = ShotShapes.of(one["shape"])
				ball.multimesh.set_instance_custom_data(0, one["colour"])
				ball.position = figure.global_position + Vector3(-0.9, 1.0, 0.2)
				ball.visible = true
				shot["wheel"] = StageShots.WHEELS.has(one["shape"])
				shot["age"] = 0.0
				shot["prey"] = prey
				_point(shot, _heart_of(prey))
				return


func _nearest_prey(at: Vector2) -> Dictionary:
	var best: Dictionary = {}
	for one: Dictionary in _pack:
		if one["gone"] > 0.0:
			continue
		if best.is_empty() or _spot(one).distance_to(at) < _spot(best).distance_to(at):
			best = one
	return best


static func _spot(one: Dictionary) -> Vector2:
	return Vector2(one["along"], one["across"])


## Hit: a puff of paper, and it is out of the hunt for a while.
func _knock(one: Dictionary) -> void:
	if one["gone"] > 0.0:
		return
	one["gone"] = GONE
	var puff: CPUParticles3D = _puffs[_next_puff]
	_next_puff = (_next_puff + 1) % _puffs.size()
	puff.position = (one["figure"] as Node3D).global_position + Vector3(0.0, 0.5, 0.0)
	puff.restart()


func _hunt(one: Dictionary, delta: float) -> void:
	one["gone"] = maxf(float(one["gone"]) - delta, 0.0)
	var beat: float = _clock + float(one["beat"])
	# Thrown back over the edge of the world, then in again from there.
	var away: float = float(one["gone"]) / GONE
	var back: float = 9.5 * (1.0 - pow(1.0 - away, 3.0)) if away > 0.62 else 9.5 * smoothstep(0.0, 0.62, away)
	var up: float = one["high"]
	match one["way"]:
		"run":
			up += absf(sin(beat * 6.5)) * 0.18
		"hop":
			up += absf(sin(beat * 5.2)) * 0.85
		"fly":
			up += sin(beat * 2.4) * 0.35
	if away > 0.62:
		up += sin((1.0 - away) / 0.38 * PI) * 2.2
	one["turn"] = (1.0 - away) / 0.38 * TAU if away > 0.62 else sin(beat * 3.1) * 0.1
	var along: float = float(one["along"]) + sin(beat * 0.8) * 0.7 - back
	_place(one, along, float(one["across"]) + sin(beat * 0.57) * 0.3, up, AHEAD, delta, float(one["wide"]))


## A jump that carries: while it sits the world takes it back, in the air it wins that again.
func _spring(one: Dictionary, spot: Vector2, seconds: float, high: float, yaw: float, wide: float,
		delta: float) -> void:
	var part: float = 0.45 if _still else fposmod(_clock / seconds, 1.0)
	var sits: float = 1.0 - (StageModel.LEAP_DOWN - StageModel.LEAP_UP)
	# From the moment it lands to the moment it leaves the ground again.
	var since: float = fposmod(part - StageModel.LEAP_DOWN, 1.0)
	var lost: float = SPEED * seconds * sits
	var along: float = lerpf(0.5, -0.5, since / sits) if since < sits \
		else lerpf(-0.5, 0.5, (since - sits) / (1.0 - sits))
	(one["figure"] as StageModel).leap(part)
	_place(one, spot.x + along * lost, spot.y, StageModel.leap_height(part) * high, yaw, delta, wide)


## Too big, too slow, and very much enjoying himself.
func _leap_after(delta: float) -> void:
	var jumps: int = int(_clock / FROG_HOP - StageModel.LEAP_DOWN)
	if jumps != _frog_jumps:
		_frog_jumps = jumps
		if jumps % FROG_TALK == 2 and not _still:
			frog_spoke.emit()
	_spring(_frog, FROG + Vector2(sin(_clock * 0.45) * 0.6 - 1.6 * _flare, 0.0), FROG_HOP, 1.3,
		AHEAD - 0.1, FROG_SIZE * 0.8, delta)


func _roll_the_cart(delta: float) -> void:
	var keeper: Dictionary = _people[2]
	var bump: float = 0.0 if _still else absf(sin(_clock * 7.3)) * 0.05
	_cart["turn"] = 0.0 if _still else sin(_clock * 7.3) * 0.025
	_place(_cart, CART.x + sin(_clock * 0.9 + keeper["sway"]) * 0.35,
		CART.y + sin(_clock * 0.63 + keeper["sway"] * 2.0) * 0.22, bump, PI * 0.5 - 0.3, delta, 2.2)
	_lumi.position = Vector3(-0.05, CART_SIZE * 0.8 + bump * 1.6, 0.12)
	_lumi.rotation.y = AHEAD - 0.35 + (0.0 if _still else sin(_clock * 0.7) * 0.5)
	if not _still:
		_lumi.move("talk" if fmod(_clock, 6.0) > 2.5 else "idle")
	_lumi.settle_lean(sin(_clock * 3.6) * 0.05 * float(not _still))


func _hop_ahead(delta: float) -> void:
	_spring(_rabbit, RABBIT + Vector2(sin(_clock * 0.7) * 0.7, sin(_clock * 0.5) * 0.5), RABBIT_HOP,
		0.75, AHEAD, 0.9, delta)


func _heart_of(prey: Dictionary) -> Vector3:
	return (prey["figure"] as Node3D).global_position + Vector3(0.0, 0.5, 0.0)


## A shot flies point first, or turns like a wheel with its face to the camera.
func _point(shot: Dictionary, wanted: Vector3) -> void:
	var ball: Node3D = shot["ball"]
	var way: Vector3 = wanted - ball.position
	if shot["wheel"]:
		ball.basis = Basis(Vector3.RIGHT, 1.1) * Basis(Vector3.UP, 13.0 * float(shot["age"]))
	elif Vector2(way.x, way.z).length() > 0.05:
		ball.basis = Basis.looking_at(way, Vector3.UP, true)
	ball.basis = ball.basis.scaled(Vector3.ONE * SHOT_SIZE)


func _fly(shot: Dictionary, delta: float) -> void:
	var ball: Node3D = shot["ball"]
	if not ball.visible:
		return
	var prey: Dictionary = shot["prey"]
	var wanted: Vector3 = _heart_of(prey)
	shot["age"] += delta
	_point(shot, wanted)
	ball.position = ball.position.move_toward(wanted, SHOT_SPEED * delta)
	if prey["gone"] > 0.0 or ball.position.distance_to(wanted) < 0.3:
		ball.visible = false
		_knock(prey)
