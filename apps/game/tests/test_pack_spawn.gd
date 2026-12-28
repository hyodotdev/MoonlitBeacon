extends Node

## Where the next pack steps out of the dark: far away while somebody is near, and from just
## outside the picture when nobody is, so that no place stays empty.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")
## Spots all over the map, the entrances of a place among them.
const STANDS: Array[Vector2] = [
	Vector2(950, 590), Vector2(260, 590), Vector2(1640, 590), Vector2(950, 220),
	Vector2(950, 960), Vector2(320, 260), Vector2(1580, 930),
]

var _failed: int = 0
var _checked: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	if not OS.has_environment("MOONLIT" + "_VAULT" + "_TEST" + "_ROOT"):
		printerr("run me through the regression runner")
		get_tree().quit(2)
		return
	var arena: Node2D = ARENA.instantiate() as Node2D
	add_child(arena)
	await get_tree().process_frame
	await get_tree().process_frame
	# Only the choice of a place is asked here, so nothing may walk or fight meanwhile.
	arena.process_mode = Node.PROCESS_MODE_DISABLED
	arena.set("_cycle", 5)
	var player: Node2D = arena.get("_player")
	var spirits: Array = arena.get("_spirits")
	for spirit in spirits:
		if is_instance_valid(spirit):
			spirit.queue_free()
	spirits.clear()

	for stand in STANDS:
		player.position = stand
		var far: Vector2 = arena.call("_farthest_spawn")
		var near: Vector2 = arena.call("_pack_spawn")
		var way: float = near.distance_to(stand)
		_check(way >= arena.GUARDIAN_NEAREST, "%s: not inside the picture (%.0f)" % [stand, way])
		_check(way < 850.0, "%s: an empty place is filled from close by (%.0f)" % [stand, way])
		_check(way < far.distance_to(stand), "%s: closer than the far end" % stand)

		arena.call("_summon", stand + Vector2(220, 0))
		var guest: Node2D = spirits[0]
		guest.position = stand + Vector2(arena.COMPANY_REACH - 20.0, 0)
		_check(arena.call("_pack_spawn") == far, "%s: with company the next comes from afar" % stand)
		guest.position = stand + Vector2(arena.COMPANY_REACH + 20.0, 0)
		_check(arena.call("_pack_spawn") == near, "%s: somebody far off is no company" % stand)
		spirits.clear()
		guest.free()

	arena.queue_free()
	get_tree().paused = false
	await get_tree().process_frame
	if _failed > 0:
		printerr("pack spawn test failed — ", _failed, "/", _checked, " case(s)")
		get_tree().quit(1)
		return
	print("pack spawn test passed — ", _checked, " case(s)")
	get_tree().quit(0)


func _check(ok: bool, what: String) -> void:
	_checked += 1
	if not ok:
		_failed += 1
		printerr("  ✗ ", what)
