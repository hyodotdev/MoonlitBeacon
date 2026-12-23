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
	_test_open_ground()
	await _test_night()
	print("stage: %d checks, %d failed" % [_checked, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _test_everyone_has_a_model() -> void:
	var folder: String = "res://resources/"
	for file: String in DirAccess.get_files_at(folder):
		if not file.ends_with(".tres"):
			continue
		var kind := load(folder + file) as SpiritKind
		if kind == null or kind.sheet == null:
			continue
		var sheet: String = kind.sheet.resource_path.get_file().get_basename()
		var entry: Array = StageCast.SPIRITS.get(sheet, StageCast.GUARDIANS.get(sheet, []))
		_expect(not entry.is_empty(), "%s (%s) has a figure" % [file, sheet])
		if not entry.is_empty():
			_expect(ResourceLoader.exists(StageModel.FOLDER + str(entry[0]) + ".glb"),
				"%s has its model" % file)


func _test_heroes() -> void:
	for id: String in HEROES:
		var hero := StageHero.for_hero(id, false, Color.WHITE)
		var names: Array[String] = []
		for mesh: MeshInstance3D in hero.meshes:
			names.append(str(mesh.name))
		_expect(names.any(func(name_of: String) -> bool: return name_of.begins_with("Weapon")),
			"%s holds a weapon" % id)
		hero.free()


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
	_test_floor(guardian)


## Everything drawn on the ground lies under the feet. The ground's own viewport must be able to
## reach it: a child whose parents do not carry the layer is skipped without a word.
func _test_floor(body: Node2D) -> void:
	var marks := body.get("_marks") as CanvasItem
	_expect(marks != null and marks.visibility_layer == StageFloor.LAYER, "warnings lie on the ground")
	var above: Node = marks
	var reached: bool = true
	while above != null and above is not Viewport:
		if above is CanvasItem:
			reached = reached and (above as CanvasItem).visibility_layer & StageFloor.LAYER != 0
		above = above.get_parent()
	_expect(reached, "the ground can reach the warnings")
	_expect(get_viewport().canvas_cull_mask & StageFloor.LAYER == 0, "warnings are not drawn twice")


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
	_expect(player._sprite.visibility_layer == 0, "the painted hero is put away")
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
