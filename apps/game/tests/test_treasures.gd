extends Node

## The small chests in the real arena: when one turns up, where, that standing by it opens it, that what
## comes out is something the hero can use, and that a save, a gate and a result leave nothing behind.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const LOCALES: Array[String] = ["en", "ko", "ja", "zh_CN", "zh_TW"]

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
	_test_words()
	_test_choice()
	_test_lid()
	await _test_turning_up()
	await _test_not_now()
	await _test_opening()
	await _test_each_thing()
	await _test_flying_out()
	await _test_a_gate()
	await _test_result()
	await _test_kept()
	get_tree().paused = false
	if _failed > 0:
		printerr("treasures test failed — ", _failed, "/", _checked, " case(s)")
		get_tree().quit(1)
		return
	print("treasures test passed — ", _checked, " case(s)")
	get_tree().quit(0)


func _check(ok: bool, what: String) -> void:
	_checked += 1
	if not ok:
		_failed += 1
		printerr("  ✗ ", what)


func _new_arena() -> Node2D:
	var arena: Node2D = ARENA.instantiate() as Node2D
	add_child(arena)
	await get_tree().process_frame
	await get_tree().process_frame
	arena.call("debug_shield")
	arena.set("_spawn_timer", 9999.0)
	arena.set("_raid_left", 9999.0)
	(arena.get("_detour") as Detour).clear_away()
	for spirit in (arena.get("_spirits") as Array).duplicate():
		if is_instance_valid(spirit):
			spirit.queue_free()
	(arena.get("_spirits") as Array).clear()
	await get_tree().process_frame
	return arena


func _drop(arena: Node2D) -> void:
	arena.queue_free()
	get_tree().paused = false
	await get_tree().process_frame


func _pass(seconds: float) -> void:
	for tick in ceili(seconds * float(Engine.physics_ticks_per_second)):
		if get_tree().paused:
			return
		await get_tree().physics_frame


func _of(arena: Node2D) -> Treasures:
	return arena.get("_treasures") as Treasures


func _test_words() -> void:
	var before: String = TranslationServer.get_locale()
	for locale in LOCALES:
		TranslationServer.set_locale(locale)
		for key in ["TREASURE_HEART", "TREASURE_FIREWORK", "TREASURE_BLADES", "TREASURE_GOLD", "TREASURE_BURST"]:
			_check(tr(key) != key and not tr(key).is_empty(), "%s is written in %s" % [key, locale])
		_check((tr("TREASURE_BLADES") % ["x", 3]).contains("3"), "blades are counted in %s" % locale)
	TranslationServer.set_locale(before)


func _test_choice() -> void:
	var treasures := Treasures.new()
	treasures.start(7)
	var seen: Dictionary = {}
	for draw in 400:
		var inside: Treasures.Inside = treasures.choose({
			Treasures.Inside.HEART: 0.0, Treasures.Inside.FIREWORK: 1.0, Treasures.Inside.BLADES: 1.0,
			Treasures.Inside.GOLD: 2.0, Treasures.Inside.BURST: -1.0})
		seen[inside] = int(seen.get(inside, 0)) + 1
	_check(not seen.has(Treasures.Inside.HEART) and not seen.has(Treasures.Inside.BURST),
		"what would be lost on the hero is never inside")
	_check(int(seen[Treasures.Inside.GOLD]) > int(seen[Treasures.Inside.BLADES]), "what helps more comes more often")
	_check(int(seen[Treasures.Inside.FIREWORK]) > 40, "the others come too")
	_check(treasures.choose({Treasures.Inside.HEART: 0.0}) == Treasures.Inside.GOLD, "a chest is never empty")
	treasures.free()


## The one lump the model came as has a lid of its own, and the lid goes up.
func _test_lid() -> void:
	var chest: StageChest = StageChest.shut(1.0, 0.016)
	add_child(chest)
	_check(chest.meshes.size() == 2, "a chest is a box and a lid")
	var box: AABB = chest.meshes[0].mesh.get_aabb()
	var top: AABB = chest.meshes[1].mesh.get_aabb()
	_check(box.position.y < 0.01 and absf(box.end.y - StageChest.SEAM) < 0.01, "the box ends at the seam: %s" % box)
	_check(absf(top.position.y - StageChest.SEAM) < 0.01 and top.end.y > 0.95, "the lid begins there: %s" % top)
	chest.open(0.0)
	var front := Vector3(0.0, StageChest.SEAM, 0.39)
	var lid: MeshInstance3D = chest.meshes[1]
	_check((chest.body.global_transform.affine_inverse() * lid.global_transform * front).is_equal_approx(front) \
		and not chest._gold.visible, "shut, it lies on the box and hides the gold")
	chest.open(1.0)
	_check((chest.body.global_transform.affine_inverse() * lid.global_transform * front).y > StageChest.SEAM + 0.5 \
		and chest._gold.visible, "open, its front edge stands high and the gold shows")
	_check(is_zero_approx(StageFind.swung(0.0)) and is_equal_approx(StageFind.swung(1.0), 1.0)
		and StageFind.swung(0.6) > 1.0, "it flies a little too far and falls back")
	_check(StageFind.SWING + 0.3 < StageFind.LOOK_INSIDE
		and StageFind.LOOK_INSIDE + StageFind.GOING < 1.4 + Treasure.GONE_SECONDS, "time to look inside before it goes")
	chest.free()


func _test_turning_up() -> void:
	var arena: Node2D = await _new_arena()
	var treasures: Treasures = _of(arena)
	var room: Room = arena.get("_room") as Room
	var player: Node2D = arena.get("_player") as Node2D
	var beacon: Node2D = (arena.get("_beacons") as Array)[0] as Node2D
	_check(treasures.shut().is_empty() and treasures.left > 5.0, "a night does not open with one")
	for round_ in 30:
		player.position = room.nearest_clear(room.clamp_to_play(Vector2(
			randf_range(0.0, Room.MAP.x), randf_range(0.0, Room.MAP.y))), 6.0)
		treasures.clear()
		await get_tree().process_frame
		treasures.left = 0.0
		arena.call("_tick_treasures", 0.1)
		var shut: Array[Treasure] = treasures.shut()
		if shut.is_empty():
			_check(treasures.left <= 2.0, "where there is no room it is tried again soon")
			continue
		var at: Vector2 = shut[0].position
		_check(Room.PLAY.has_point(at), "it stands inside the map")
		_check(room.nearest_clear(at, 12.0).distance_to(at) < 14.0, "on open ground")
		_check(at.distance_to(player.position) >= Treasures.NEAR * 0.8, "not at the hero's feet")
		_check(at.distance_to(player.position) < Treasures.FAR + 90.0, "nor far away")
		_check(at.distance_to(beacon.position) >= Treasures.APART, "not in the beacon's place")
		_check(treasures.left >= Treasures.EVERY.x, "and the next one takes its time")
	for more in 6:
		treasures.left = 0.0
		arena.call("_tick_treasures", 0.1)
	_check(treasures.shut().size() <= Treasures.MOST, "never a heap of them")
	var signs: Array = ((arena.get("_hud") as Control).get("minimap") as Minimap).marks
	arena.call("_draw_up_map")
	signs = ((arena.get("_hud") as Control).get("minimap") as Minimap).marks.filter(
		func(mark: Dictionary) -> bool: return mark["sign"] == WaySigns.Mark.CHEST)
	_check(signs.size() == treasures.shut().size() and signs.size() > 0, "every one is on the small map")
	await _drop(arena)


## While a gate or a guardian calls, nothing else turns up.
func _test_not_now() -> void:
	var arena: Node2D = await _new_arena()
	var treasures: Treasures = _of(arena)
	for flag: String in ["_escape_active", "_capture_progress_frozen"]:
		arena.set(flag, true)
		treasures.left = 0.0
		arena.call("_tick_treasures", 1.0)
		_check(treasures.shut().is_empty(), "none during %s" % flag)
		arena.set(flag, false)
	await _drop(arena)


func _test_opening() -> void:
	var arena: Node2D = await _new_arena()
	var treasures: Treasures = _of(arena)
	var player: Node2D = arena.get("_player") as Node2D
	player.position = Room.MAP * 0.5
	var chest: Treasure = treasures.put(player.position + Vector2(130.0, 0.0), player)
	await _pass(1.0)
	_check(chest.beckons(), "it does not open from afar")
	player.position = chest.position + Vector2(-60.0, 0.0)
	await _pass(0.8)
	_check(chest.beckons(), "nor in passing")
	player.position = chest.position + Vector2(-18.0, 0.0)
	await _pass(0.8)
	_check(treasures.count == 1 and treasures.shut().is_empty(), "standing by it opens it")
	_check(int(arena.get("_health")) == int(arena.get("_max_health")), "and costs nothing")
	_check((arena.get("_raid_queue") as Array).is_empty(), "and wakes nobody")
	await _pass(3.0)
	_check(not is_instance_valid(chest), "an empty one goes away")
	await _drop(arena)


## Make each thing the only one that would help, and look at what the hero has got.
func _test_each_thing() -> void:
	var arena: Node2D = await _new_arena()
	arena.set_process(false)
	var player: Node2D = arena.get("_player") as Node2D
	var far: Vector2 = player.position + Vector2(300.0, 160.0)
	var wants: Dictionary = arena.call("_treasure_wants")
	_check(is_zero_approx(wants[Treasures.Inside.HEART]), "a whole hero finds no dew")
	_check(is_zero_approx(wants[Treasures.Inside.BURST]), "and no burst with nobody near")
	arena.call("_set_health", 1)
	wants = arena.call("_treasure_wants")
	_check(float(wants[Treasures.Inside.HEART]) > 1.0, "a hurt one probably does")
	arena.call("_set_health", 2)
	var hurt: float = float((arena.call("_treasure_wants") as Dictionary)[Treasures.Inside.HEART])
	_check(hurt > 0.0 and hurt < float(wants[Treasures.Inside.HEART]), "the more it hurts the likelier")

	var finisher: Finisher = arena.get("_finisher") as Finisher
	var pieces: int = finisher.pieces()
	finisher.give(3)
	_check(finisher.pieces() == pieces + 3, "blades add three pieces")
	finisher.filled = 1.0
	_check(is_zero_approx((arena.call("_treasure_wants") as Dictionary)[Treasures.Inside.BLADES]), "a full circle takes no more")
	finisher.give(3)
	_check(finisher.pieces() == Finisher.PIECES, "and never holds more than it can")

	arena.set("_missile_power", 0)
	arena.set("_regular_cores_outstanding", 0)
	for draw in 60:
		if int(arena.get("_regular_cores_outstanding")) > 0:
			break
		arena.call("_on_treasure_opened", far)
	_check(int(arena.get("_regular_cores_outstanding")) == 1, "a firework is found")
	await get_tree().process_frame
	_check(get_tree().get_node_count_in_group("missile_cores") >= 1, "and lies there to be picked up")
	_check(is_zero_approx((arena.call("_treasure_wants") as Dictionary)[Treasures.Inside.FIREWORK]),
		"only one waits at a time")
	arena.call("_on_missile_core_collected", false)
	_check(int(arena.get("_missile_power")) == 1, "it is worth a whole firework")
	arena.set("_missile_power", MissileProgression.MAX_POWER)
	_check(is_zero_approx((arena.call("_treasure_wants") as Dictionary)[Treasures.Inside.FIREWORK]),
		"with all eight there is none inside")
	arena.set("_over", true)
	var count: int = finisher.pieces()
	finisher.filled = 0.0
	for draw in 20:
		arena.call("_on_treasure_opened", far)
	_check(finisher.pieces() == 0 and count > 0, "nothing is given after a run is over")
	arena.set("_over", false)
	await _drop(arena)


## What is inside comes out in a bow, cannot be had in the air, and lies where it should afterwards.
func _test_flying_out() -> void:
	var arena: Node2D = await _new_arena()
	arena.set_process(false)
	var player: Node2D = arena.get("_player") as Node2D
	var chest: Vector2 = player.position + Vector2(300.0, 160.0)
	var lands: Vector2 = chest + Vector2(18.0, 16.0)
	_check(ChestToss.way(chest, lands, 0.0).is_equal_approx(Vector3(chest.x, chest.y, ChestToss.RIM)), "it starts in the box")
	_check(ChestToss.way(chest, lands, ChestToss.FLIGHT * 0.5).z > ChestToss.RIM + 10.0, "goes up")
	var down: Vector3 = ChestToss.way(chest, lands, ChestToss.FLIGHT + ChestToss.HOP)
	_check(down.is_equal_approx(Vector3(lands.x, lands.y, 0.0)), "and comes down where it should")

	arena.call("_set_health", 1)
	var dew: Area2D = arena.call("_new_dew", lands, chest) as Area2D
	arena.add_child(dew)
	arena.call("_spawn_missile_core", lands, false, chest)
	arena.call("_drop_moon_ember", lands, true, chest)
	arena.call("_flush_ember_drops")
	await get_tree().process_frame
	var core: Node2D = get_tree().get_nodes_in_group("missile_cores")[0] as Node2D
	var ember: Node2D = get_tree().get_nodes_in_group("moon_embers")[0] as Node2D
	var things: Array[Node2D] = [dew, core, ember]
	player.position = lands
	await _pass(0.3)
	for thing in things:
		_check(is_instance_valid(thing) and ChestToss.is_flying(thing) and not thing.get("_taken"), "nobody takes it out of the air")
	player.position = lands + Vector2(-260.0, 0.0)
	# A gate on the way moves it along with everything else.
	var gate := Vector2(-40.0, 10.0)
	dew.call("shift_for_transition", gate, Room.PLAY)
	await _pass(1.0)
	_check(not ChestToss.is_flying(dew) and dew.position.distance_to(lands + gate) < 1.0, "it lies where the gate took it: %s" % dew.position)
	_check(core.position.distance_to(arena.get("_room").nearest_clear(lands, 12.0)) < 1.0, "the firework lies beside the chest")
	_check(ember.position.distance_to(lands) < 2.0, "and so does the ember: %s" % ember.position)
	for thing in things:
		_check(thing.visible and thing.scale.is_equal_approx(Vector2.ONE), "in its full size")
	player.position = dew.position
	await _pass(0.4)
	_check(int(arena.get("_health")) == 2, "and now it can be taken")

	arena.call("_set_health", int(arena.get("_max_health")))
	(arena.get("_finisher") as Finisher).filled = 0.0
	arena.call("_sync_finisher")
	(arena.get("_finisher") as Finisher).give(3)
	arena.call("_sync_finisher")
	var ring: MoonRing = arena.get("_ring") as MoonRing
	ring.bring(3, chest)
	var last: int = ring.visible_count() - 1
	_check(is_zero_approx(ring.arrived(last)), "blades start in the box")
	await _pass(0.35)
	_check(ring.arrived(last - 2) > ring.arrived(last), "and come one after the other")
	await _pass(0.6)
	_check(is_equal_approx(ring.arrived(last - 2), 1.0) and is_equal_approx(ring.arrived(last), 1.0), "until all go round the hero")
	await _drop(arena)


func _test_a_gate() -> void:
	var arena: Node2D = await _new_arena()
	var treasures: Treasures = _of(arena)
	treasures.put(Room.MAP * 0.5, arena.get("_player") as Node2D)
	treasures.left = 40.0
	arena.call("_place_current_beacon")
	_check(treasures.shut().is_empty(), "what was left behind is gone in the next place")
	_check(treasures.left <= Treasures.NEW_PLACE, "which has one of its own soon")
	await _drop(arena)


func _test_result() -> void:
	var arena: Node2D = await _new_arena()
	var treasures: Treasures = _of(arena)
	var player: Node2D = arena.get("_player") as Node2D
	treasures.put(player.position + Vector2(12.0, 0.0), player)
	await _pass(0.2)
	arena.call("_finish", false)
	await _pass(1.2)
	_check(treasures.count == 0 and treasures.shut().size() == 1, "none opens behind the result")
	Vault.continue_coins = 1
	_check(bool(arena.call("continue_run")), "the run goes on")
	player.position = treasures.shut()[0].position
	await _pass(1.0)
	_check(treasures.count == 1, "and so does the chest")
	await _drop(arena)


## A save brings back the ones that stand there, and the time until the next.
func _test_kept() -> void:
	var arena: Node2D = await _new_arena()
	var treasures: Treasures = _of(arena)
	var spot: Vector2 = (arena.get("_room") as Room).nearest_clear(Room.MAP * 0.5 + Vector2(90.0, 0.0), 20.0)
	treasures.put(spot, arena.get("_player") as Node2D)
	treasures.left = 21.0
	var here: Dictionary = arena.call("_journey_here")
	_check((here["chests"] as Array).size() == 1 and is_equal_approx(here["chest_wait"], 21.0), "it is written down")
	_check(Journey._is_here(here), "in a way that loads again")
	for wrong: Variant in [3, [[1]], [["a", 2]], [[INF, 0]]]:
		var bad: Dictionary = here.duplicate(true)
		bad["chests"] = wrong
		_check(not Journey._is_here(bad), "a damaged one does not: %s" % [wrong])
	var old: Dictionary = here.duplicate(true)
	old.erase("chests")
	old.erase("chest_wait")
	_check(Journey._is_here(old), "a save from before chests still loads")
	await _drop(arena)
	arena = await _new_arena()
	arena.call("_journey_stand_here", here)
	_check(_of(arena).shut().size() == 1 and _of(arena).shut()[0].position.distance_to(spot) < 3.0, "it stands there again")
	_check(is_equal_approx(_of(arena).left, 21.0), "the next one is as far off as it was")
	arena.call("_journey_stand_here", old)
	await _drop(arena)
