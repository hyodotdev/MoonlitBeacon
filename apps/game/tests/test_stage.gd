extends Node

## The 3D view of a night: that it shows what the rules say, where the rules say it.
##
## The rules stay flat and the 3D view only follows them. So this checks the two places where
## they could drift apart: a point of the map must land on the same spot of the screen in both,
## and everyone and everything the rules can put into a night must have a model to show.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const PLACES: Array[String] = ["forest", "field", "camp", "frost", "marsh", "ruins"]
const HEROES: Array[String] = ["warden", "dancer", "keeper", "knight", "eclipse", "sage"]

var _failed: int = 0
var _checked: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_everyone_has_a_model()
	_test_heroes()
	_test_leaps()
	_test_open_ground()
	_test_first_fires()
	await _test_night()
	print("stage: %d checks, %d failed" % [_checked, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _test_everyone_has_a_model() -> void:
	var folder: String = "res://resources/"
	for file: String in DirAccess.get_files_at(folder):
		if not file.ends_with(".tres"):
			continue
		var kind := load(folder + file) as SpiritKind
		if kind == null:
			continue
		var sheet: String = kind.model
		var entry: Array = StageCast.SPIRITS.get(sheet, StageCast.GUARDIANS.get(sheet, []))
		_expect(not entry.is_empty(), "%s (%s) has a figure" % [file, sheet])
		if not entry.is_empty():
			_expect(ResourceLoader.exists(StageModel.FOLDER + str(entry[0]) + ".glb"),
				"%s has its model" % file)


## Each shader costs a phone half a second or more once. Every one of them has to be made behind the
## opening picture, with a beacon of its own on the screen, or a night stops for it instead.
func _test_first_fires() -> void:
	var made: Array[String] = []
	for shader: Shader in FirstFires.PAINTS:
		made.append(shader.resource_path.get_file())
	var folder: String = "res://shaders/stage/"
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() == "gdshader":
			_expect(made.has(file), "%s is made at the first start" % file)
	_expect(made.size() <= 12, "the stage draws with 12 shaders at most, not %d" % made.size())
	_expect(FirstFires.PLACES.size() == made.size(), "one beacon for each shader")
	for screen: Vector2 in [Vector2(808.0, 360.0), Vector2(780.0, 360.0), Vector2(480.0, 360.0)]:
		for place: Vector3 in FirstFires.PLACES:
			var foot: Vector2 = FirstFires.spot(place, screen)
			_expect(Rect2(Vector2.ZERO, screen).encloses(Rect2(
				foot - Vector2(place.z * 0.5, place.z), Vector2.ONE * place.z)),
				"the beacon at %s stands on a screen of %s" % [place, screen])


func _test_heroes() -> void:
	for id: String in HEROES:
		var hero := StageHero.for_hero(id, false, Color.WHITE)
		var names: Array[String] = []
		for mesh: MeshInstance3D in hero.meshes:
			names.append(str(mesh.name))
		_expect(names.any(func(name_of: String) -> bool: return name_of.begins_with("Weapon")),
			"%s holds a weapon" % id)
		hero.free()


## The frog and the rabbit have joints. One leap goes up once and comes down before it ends, the
## bones really move in it, and at rest they are where they were.
func _test_leaps() -> void:
	_expect(StageModel.leap_height(-1.0) == 0.0 and StageModel.leap_height(0.0) == 0.0
		and StageModel.leap_height(StageModel.LEAP_UP) < 0.001
		and StageModel.leap_height(StageModel.LEAP_DOWN) < 0.001
		and StageModel.leap_height(1.0) == 0.0, "a leap starts and ends on the ground")
	_expect(is_equal_approx(StageModel.leap_height(
		(StageModel.LEAP_UP + StageModel.LEAP_DOWN) * 0.5), 1.0), "a leap is highest in its middle")
	for model: String in ["guardians/marsh", "props/rabbit"]:
		var animal: StageModel = StageModel.make(model, 1.0)
		add_child(animal)
		_expect(animal.has_joints(), "%s has joints and a leap" % model)
		if animal.has_joints():
			var bones: Skeleton3D = animal._bones
			var rest: Array[Transform3D] = _bones_of(bones)
			var most: float = 0.0
			for step in 11:
				animal.leap(step / 10.0)
				most = maxf(most, _moved(rest, _bones_of(bones)))
			_expect(most > 0.05, "%s moves its limbs in a leap (%.3f)" % [model, most])
			_test_feet_on_the_floor(animal, model)
			animal.leap(-1.0)
			_expect(_moved(rest, _bones_of(bones)) < 0.002, "%s sits down again" % model)
			# Thrown up by the fight and come down again: at rest within a second and a half.
			for step in 20:
				animal.leap_after(1.0 if step < 10 else -1.0, true, 0.03)
			for step in 90:
				animal.leap_after(0.0, false, 1.0 / 60.0)
			_expect(animal._leap == 0.0 and _moved(rest, _bones_of(bones)) < 0.002,
				"%s is at rest after a throw" % model)
		animal.free()
	var still: StageModel = StageModel.make("guardians/forest", 1.0)
	still.leap(0.5)
	_expect(not still.has_joints(), "a leap asks nothing of who has no joints")
	still.free()


## The floor cuts off whatever sinks under it: in no moment of a leap may a foot go lower than it
## stands at rest. `leap_height` only lifts, so the clip alone has to keep them up.
func _test_feet_on_the_floor(animal: StageModel, model: String) -> void:
	animal.leap(-1.0)
	var rest: Dictionary = _lowest(animal)
	_expect(rest.size() >= 2, "%s has feet to stand on %s" % [model, rest.keys()])
	# A paw may rest a little above the floor and reach down to it; nothing may go through it.
	var ground: float = rest.values().min()
	var tall: float = animal.meshes[0].get_aabb().size.y
	var worst: float = 0.0
	var where: String = ""
	for step in 41:
		animal.leap(step / 40.0)
		var now: Dictionary = _lowest(animal)
		for foot: String in rest:
			var sunk: float = (ground - float(now[foot])) / tall
			if sunk > worst:
				worst = sunk
				where = "%s at %.2f" % [foot, step / 40.0]
	print("stage: %s feet %s, deepest %.2f%% (%s)" % [model, rest, worst * 100.0, where])
	_expect(worst < 0.02, "%s sinks %.1f%% of its height into the floor (%s)" % [
		model, worst * 100.0, where])


## The lowest point of the skin that each foot carries.
func _lowest(animal: StageModel) -> Dictionary:
	var bones: Skeleton3D = animal._bones
	var out: Dictionary = {}
	for mesh: MeshInstance3D in animal.meshes:
		if mesh.skin == null:
			continue
		var moves: Array[Transform3D] = []
		var names: PackedStringArray = []
		for bind in mesh.skin.get_bind_count():
			var bone: int = mesh.skin.get_bind_bone(bind)
			if bone < 0:
				bone = bones.find_bone(mesh.skin.get_bind_name(bind))
			moves.append(bones.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind))
			names.append(bones.get_bone_name(bone))
		for surface in mesh.mesh.get_surface_count():
			var arrays: Array = mesh.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var which: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var each: int = which.size() / points.size()
			for index in points.size():
				var foot: String = ""
				var at := Vector3.ZERO
				for slot in range(index * each, (index + 1) * each):
					if weights[slot] <= 0.0:
						continue
					at += moves[which[slot]] * points[index] * weights[slot]
					if weights[slot] > 0.5 and (names[which[slot]].begins_with("foot")
							or names[which[slot]].begins_with("hand")):
						foot = names[which[slot]]
				if foot != "":
					out[foot] = minf(float(out.get(foot, INF)), at.y)
	return out


func _bones_of(bones: Skeleton3D) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for bone in bones.get_bone_count():
		out.append(bones.get_bone_pose(bone))
	return out


## The most any bone turned or moved between two moments.
func _moved(a: Array[Transform3D], b: Array[Transform3D]) -> float:
	var most: float = 0.0
	for bone in a.size():
		most = maxf(most, a[bone].origin.distance_to(b[bone].origin))
		most = maxf(most, a[bone].basis.get_rotation_quaternion().angle_to(
			b[bone].basis.get_rotation_quaternion()))
	return most


## Open ground is answered without the slow walk round every rock. The short answer must be the
## same as the long one, or bodies would slip through a trunk at the edge.
func _test_open_ground() -> void:
	var room := (load("res://scenes/gameplay/room.tscn") as PackedScene).instantiate() as Room
	add_child(room)
	room.build(load("res://resources/rooms/forest.tres") as RoomKind, 730_421)
	var draw := RandomNumberGenerator.new()
	draw.seed = 5
	var wrong: int = 0
	var open: int = 0
	for _i in 4000:
		var at := Vector2(draw.randf_range(Room.PLAY.position.x, Room.PLAY.end.x),
			draw.randf_range(Room.PLAY.position.y, Room.PLAY.end.y))
		if not room._is_open_ground(at, 12.0):
			continue
		open += 1
		if not room.is_clear(at, 11.9):
			wrong += 1
	_expect(open > 1000, "most of a place is open ground (%d of 4000)" % open)
	_expect(wrong == 0, "open ground is really open (%d wrong)" % wrong)
	room.queue_free()


## A guardian's greeting comes from the guardian that walked in, and it starts close enough to
## matter: no night's greatest fight may open with half a minute of nobody.
func _test_guardian(arena: Node2D, player: Player) -> void:
	arena.call("_summon_guardian")
	for _i in 4:
		await get_tree().process_frame
	var guardian := arena.get("_guardian") as Node2D
	_expect(guardian != null, "a guardian answers the call")
	if guardian == null:
		return
	var far: float = guardian.position.distance_to(player.position)
	_expect(far > 250.0 and far < 1100.0, "the guardian walks in from just outside (%.0f px)" % far)
	var falls: GroundBurst = GroundBurst.mark(arena, player.position + Vector2(200.0, 0.0), 24.0, 5.0,
		Color.WHITE, player, Callable())
	for _i in 3:
		await get_tree().process_frame
	_test_floor(falls)
	falls.free()


## Everything drawn on the ground lies under the feet. The ground's own viewport must be able to
## reach it: a child whose parents do not carry the layer is skipped without a word.
func _test_floor(body: Node2D) -> void:
	_expect(body != null and body.visibility_layer == StageFloor.LAYER, "shadows of what falls lie on the ground")
	var above: Node = body
	var reached: bool = true
	while above != null and above is not Viewport:
		if above is CanvasItem:
			reached = reached and (above as CanvasItem).visibility_layer & StageFloor.LAYER != 0
		above = above.get_parent()
	_expect(reached, "the ground can reach the shadows")
	_expect(get_viewport().canvas_cull_mask & StageFloor.LAYER == 0, "shadows are not drawn twice")


func _test_night() -> void:
	var arena := ARENA.instantiate() as Node2D
	add_child(arena)
	for _i in 6:
		await get_tree().process_frame
	arena.call("debug_shield")
	arena.set("_spawn_timer", 9999.0)
	arena.set("_raid_left", 9999.0)
	var stage := arena.get("_stage") as StageView
	_expect(stage != null, "a night opens its stage")
	if stage == null:
		return
	var player := arena.get("_player") as Player
	_expect(stage._cast.hero != null and stage._cast.hero.visible, "the hero has a figure")
	for place in PLACES.size():
		var route: Array = arena.get("_route")
		route[int(arena.get("_zone_index"))] = place
		arena.call("_change_world", false)
		arena.call("_place_beacons")
		for _i in 3:
			await get_tree().process_frame
		_test_same_spot(stage, player, PLACES[place])
		_test_in_sight(stage._place, arena.get("_room") as Room, PLACES[place])
	var spirit := arena.call("_summon", player.position + Vector2(60, 20),
		"res://resources/stalker.tres", 5000.0) as Node2D
	for _i in 3:
		await get_tree().physics_frame
		await get_tree().process_frame
	var followers: Dictionary = stage._cast._followers
	_expect(followers.has(spirit.get_instance_id()), "a new spirit gets a figure")
	if followers.has(spirit.get_instance_id()):
		var figure: StageModel = followers[spirit.get_instance_id()].figure
		var off: float = (figure.position - StageSpace.place(spirit.global_position)).length()
		_expect(off < 0.4, "the figure stands where the spirit does (%.2f off)" % off)
	spirit.queue_free()
	for _i in 3:
		await get_tree().process_frame
	_expect(not followers.has(spirit.get_instance_id()) if is_instance_valid(spirit) else true,
		"a figure leaves with its spirit")
	await _test_guardian(arena, player)
	arena.queue_free()
	await get_tree().process_frame
	_expect(get_viewport().canvas_cull_mask & StageFloor.LAYER != 0,
		"the next screen draws every layer again")


## Nothing tall may hide a shot near the hero, and everything that grows stands over the hero.
func _test_in_sight(place: StageRoom, room: Room, name: String) -> void:
	var nobody := PackedVector2Array([Vector2(-900, -900)])
	var hidden: int = 0
	var thin: int = 0
	for veil: Dictionary in place._veils:
		var cover: Rect2 = veil["cover"]
		var behind: Vector2 = cover.get_center() + Vector2(0.0, Flight.HEIGHT)
		behind.y = minf(behind.y, float(veil["foot"]) - 2.0)
		for step in StageRoom.VEIL_EVERY:
			place.see_past(nobody, PackedVector2Array([behind]), cover, 0.0)
		hidden += int(veil["target"] > StageRoom.VEILED_SHOT)
		for step in StageRoom.VEIL_EVERY:
			place.see_past(nobody, PackedVector2Array([Vector2(behind.x, float(veil["foot"]) + 4.0)]), cover, 0.0)
		thin += int(veil["target"] < 1.0)
	_expect(not place._veils.is_empty() and hidden == 0, "%s: %d pieces hide a shot" % [name, hidden])
	_expect(thin == 0, "%s: %d pieces give way to a shot in front" % [name, thin])
	for piece: String in room.kind.kit.pieces:
		var role: String = room.kind.kit.role(piece)
		if role in ["tree", "landmark", "lamp"]:
			_expect(room.kind.kit.size(piece).y > StageRoom.HEAD * (2.4 if role != "lamp" else 0.95),
				"%s: %s is a toy beside the hero" % [name, piece])


## The camera of the 3D view and the flat one must put the same ground on the same pixel.
func _test_same_spot(stage: StageView, player: Player, place: String) -> void:
	var camera: Camera3D = stage._camera
	var view: Vector2 = get_viewport().get_visible_rect().size
	var flat: Transform2D = get_viewport().get_canvas_transform()
	var worst: float = 0.0
	for step: Vector2 in [Vector2.ZERO, Vector2(180, 0), Vector2(0, 120), Vector2(-150, -90)]:
		var at: Vector2 = player.global_position + step
		# Worked out by hand: a headless run has no picture to ask the camera about.
		var seen: Vector3 = camera.global_transform.affine_inverse() * StageSpace.place(at)
		var pixel := Vector2(seen.x, -seen.y) * view.y / camera.size + view * 0.5
		worst = maxf(worst, pixel.distance_to(flat * at))
	_expect(worst < 0.75, "%s: flat and 3D ground agree (%.2f px apart)" % [place, worst])


func _expect(passed: bool, what: String) -> void:
	_checked += 1
	if passed:
		return
	_failed += 1
	push_error("stage: " + what)
