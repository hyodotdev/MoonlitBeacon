extends Node

## Photograph or film the 3D view of a real night.
##
##     node scripts/godot-run.mjs --windowed res://tools/shot_stage.tscn --fixed-fps 60 -- \
##         hero=warden place=forest crowd=14 out=/path tag=look at=120 every=20 count=3
##
## `place` is one of the six, `crowd` how many spirits walk in, `guardian=1` calls its guardian,
## `walk=1` lets the hero stroll, `near=<piece>` starts beside a piece of the room, `beacon=1` or
## `gate=1` beside a lit beacon or an open gate. Lives in `tools/`, so it is never exported.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const PLACES: Array[String] = ["forest", "field", "camp", "frost", "marsh", "ruins"]
const KINDS: Array[String] = ["drifter", "wisp", "ember", "caster", "weaver", "stalker", "swarm"]

var _args: Dictionary = {
	"hero": "warden", "place": "forest", "crowd": "12", "out": "", "tag": "stage", "at": "100",
	"every": "20", "count": "1", "guardian": "0", "walk": "0", "near": "", "beacon": "0",
	"gate": "0", "tough": "6", "seed": "20261223", "wide": "1616", "elite": "0", "light": "0", "debug": "0", "fall": "0",
}
var _arena: Node2D = null
var _player: Node2D = null


func _ready() -> void:
	if not OS.has_environment("MOONLIT" + "_VAULT" + "_TEST" + "_ROOT"):
		push_error("run me through godot-run.mjs")
		get_tree().quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=", true, 1)
		if parts.size() == 2 and _args.has(parts[0]):
			_args[parts[0]] = parts[1]
	seed(int(_args["seed"]))
	var wide: int = int(_args["wide"])
	get_window().size = Vector2i(wide, wide * 360 / 808)
	get_window().content_scale_size = Vector2i(808, 360)
	DirAccess.make_dir_recursive_absolute(_args["out"])
	var request: FileAccess = FileAccess.open("user://test_hero.request", FileAccess.WRITE)
	request.store_string("res://resources/heroes/%s.tres" % _args["hero"])
	request.close()
	_run.call_deferred()


func _run() -> void:
	_arena = ARENA.instantiate() as Node2D
	add_child(_arena)
	await _frames(4)
	_player = _arena.get("_player") as Node2D
	_arena.call("debug_shield")
	_arena.set("_spawn_timer", 9999.0)
	_arena.set("_raid_left", 9999.0)
	(_arena.get("_hud") as Node).call("set_banner_suppressed", true)
	for debug: String in ["Ui/ArenaTools", "Ui/FrameMeter"]:
		(_arena.get_node(debug) as CanvasItem).modulate.a = float(_args["debug"])
	var place: int = PLACES.find(_args["place"])
	if place > 0:
		var route: Array = _arena.get("_route")
		route[int(_arena.get("_zone_index"))] = place
		_arena.call("_change_world", false)
		_arena.call("_place_beacons")
	for spirit in (_arena.get("_spirits") as Array).duplicate():
		if is_instance_valid(spirit):
			spirit.queue_free()
	(_arena.get("_spirits") as Array).clear()
	for _i in int(_args["light"]):
		_arena.call("debug_light_next_beacon")
		await _frames(4)
	_stand()
	await _frames(90)
	_ring(int(_args["crowd"]))
	if _args["guardian"] == "1":
		_arena.call("_summon_guardian")
		await _frames(80)
		var guardian: Node2D = _arena.get("_guardian") as Node2D
		guardian.position = _player.position + Vector2(92, 6)
		guardian.reset_physics_interpolation()
		if _args["fall"] == "1":
			guardian.call("debug_slay")
	var at: int = int(_args["at"])
	var every: int = int(_args["every"])
	var stroll: float = 0.0
	for frame in at + every * (int(_args["count"]) - 1) + 1:
		if _args["walk"] == "1":
			stroll += 1.0 / 60.0
			_player.call("set_move_input", Vector2.from_angle(stroll * 0.8) * 0.8)
		await get_tree().process_frame
		if frame >= at and (frame - at) % every == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(
				"%s/%s_%03d.jpg" % [_args["out"], _args["tag"], (frame - at) / every], 0.92)
	get_tree().quit(0)


func _stand() -> void:
	var room: Room = _arena.get("_room") as Room
	var spot: Vector2 = _player.position
	if _args["beacon"] == "1":
		spot = (_arena.get("_beacons") as Array)[0].position + Vector2(44, 34)
	elif _args["gate"] == "1":
		_arena.call("_open_escape")
		spot = (_arena.get("_gate") as Node2D).position + Vector2(-70, 30)
	for piece: Dictionary in room.standing:
		if piece["piece"] == _args["near"] and Room.PLAY.grow(-120.0).has_point(piece["at"]):
			spot = (piece["at"] as Vector2) + Vector2(0, 46)
			break
	_player.position = room.nearest_clear(spot, 6.0)
	_player.reset_physics_interpolation()


func _ring(count: int) -> void:
	for index in count:
		var way: Vector2 = Vector2.from_angle(TAU * float(index) / float(count) + 0.4)
		var spirit: Node2D = _arena.call("_summon", (_arena.get("_room") as Room).nearest_clear(
			_player.position + way * Vector2(randf_range(80, 170), randf_range(50, 105)), 10.0),
			"res://resources/%s.tres" % KINDS[index % KINDS.size()], float(_args["tough"])) as Node2D
		if spirit != null and index < int(_args["elite"]):
			spirit.call("_become_elite")


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame
