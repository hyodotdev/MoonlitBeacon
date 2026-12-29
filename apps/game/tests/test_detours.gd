extends Node

## Detours in the real arena: which one a place gets, where it stands, what it is worth, and
## that none of them can hurt, block or stall a run. Also the Korean word joiner the hint and
## card texts go through.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const LOCALES: Array[String] = ["en", "ko", "ja", "zh_CN", "zh_TW"]

var _laid: int = 0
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
	var locale: String = TranslationServer.get_locale()
	_test_roll()
	_test_words()
	_test_texts()
	await _test_placement()
	await _test_chest()
	await _test_mimic()
	await _test_crowded_embers()
	await _test_table()
	await _test_cart()
	await _test_rabbit()
	await _test_rabbit_escapes()
	_test_reach_all_round()
	await _test_quiet_while_busy()
	await _test_waits_for_a_continue()
	await _test_stands_straight()
	TranslationServer.set_locale(locale)
	get_tree().paused = false
	if _failed > 0:
		printerr("detours test failed — ", _failed, "/", _checked, " case(s)")
		get_tree().quit(1)
		return
	print("detours test passed — ", _checked, " case(s)")
	get_tree().quit(0)


func _check(ok: bool, what: String) -> void:
	_checked += 1
	if not ok:
		_failed += 1
		printerr("  ✗ ", what)


func _new_arena() -> Node2D:
	var arena: Node2D = ARENA.instantiate() as Node2D
	arena.child_entered_tree.connect(_count_ember)
	add_child(arena)
	await get_tree().process_frame
	await get_tree().process_frame
	arena.call("debug_shield")
	# Nobody else on the map: a kill can raise the level, and the card that offers stops the clock
	# in the middle of whatever is being timed.
	arena.set("_spawn_timer", 9999.0)
	arena.set("_raid_left", 9999.0)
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


## Physics time, whatever the frame rate. Stops early when the run pauses for a card.
func _pass(seconds: float) -> void:
	for tick in ceili(seconds * float(Engine.physics_ticks_per_second)):
		if get_tree().paused:
			return
		await get_tree().physics_frame


## Fire on the ground and on its way there.
## Embers that came out so far. Not the ones that lie there: a hero who stands close takes some at once.
func _embers(arena: Node2D) -> int:
	return _laid + int(arena.get("_pending_embers"))


func _count_ember(node: Node) -> void:
	if node is MoonEmber:
		_laid += 1


func _test_roll() -> void:
	var seen: Dictionary = {}
	for run in 40:
		_check(Detour.roll(run, 0) == Detour.Kind.CHEST, "the first detour is a plain chest")
		for place in range(1, 12):
			var kind: Detour.Kind = Detour.roll(run, place)
			seen[kind] = int(seen.get(kind, 0)) + 1
			_check(kind == Detour.roll(run, place), "a detour is the same when a run is restored")
	_check(seen.size() == Detour.Kind.size(), "every kind of detour turns up")
	for kind in seen:
		_check(int(seen[kind]) > 20, "no kind of detour is a rarity: %s" % kind)


func _test_words() -> void:
	var line: String = "월륜 편대 총화력 +18% · 유성우 진화 경로"
	var kept: String = Words.kept(line)
	_check(kept.replace(Words.JOINER, "") == line, "the joiner changes no letter")
	_check(not kept.contains(Words.JOINER + " ") and not kept.contains(" " + Words.JOINER),
		"spaces stay places to break")
	_check(kept.contains("유" + Words.JOINER + "성" + Words.JOINER + "우"), "a word is held whole")
	for other in ["Twin moons +18%", "月輪の編隊", "", "가", "a가b"]:
		_check(Words.kept(other) == other, "untouched: %s" % other)


func _test_texts() -> void:
	for locale in LOCALES:
		TranslationServer.set_locale(locale)
		for key in ["DETOUR_CHEST", "DETOUR_TABLE", "DETOUR_CART", "DETOUR_RABBIT",
				"DETOUR_CHEST_HINT", "DETOUR_TABLE_HINT", "DETOUR_CART_HINT",
				"DETOUR_RABBIT_HINT", "DETOUR_CHEST_OPEN", "DETOUR_TABLE_WEAK", "DETOUR_CAUGHT",
				"DETOUR_GONE", "DETOUR_POTION_HEART", "DETOUR_POTION_MOON",
				"DETOUR_POTION_GROWTH"]:
			_check(tr(key) != key, "%s is written in %s" % [key, locale])


func _test_placement() -> void:
	var arena: Node2D = await _new_arena()
	var detour: Detour = arena.get("_detour") as Detour
	var room: Room = arena.get("_room") as Room
	_check(detour != null and detour.beckons(), "a run starts with a detour")
	_check(detour.kind == Detour.Kind.CHEST, "and it is the chest")
	var beacon: Node2D = (arena.get("_beacons") as Array)[0] as Node2D
	_check(detour.position.distance_to(beacon.position) > 200.0, "it is not on the beacon's way")
	_check(Room.PLAY.has_point(detour.position), "it stands inside the map")
	_check(room.nearest_clear(detour.position, 10.0).distance_to(detour.position) < 12.0,
		"it stands on open ground")
	await _drop(arena)


func _stand(arena: Node2D, kind: Detour.Kind, away: float) -> Detour:
	var detour: Detour = arena.get("_detour") as Detour
	var player: Node2D = arena.get("_player") as Node2D
	player.position = Room.MAP * 0.5
	detour.stand(kind, player.position + Vector2(away, 0.0), player)
	return detour


func _test_chest() -> void:
	var arena: Node2D = await _new_arena()
	var detour: Detour = _stand(arena, Detour.Kind.CHEST, 120.0)
	var level: int = int(arena.get("_level"))
	var progress: int = int(arena.get("_level_progress"))
	await _pass(1.5)
	_check(detour.beckons(), "a chest does not open from afar")
	var embers: int = _embers(arena)
	(arena.get("_player") as Node2D).position = detour.position + Vector2(20.0, 0.0)
	await _pass(1.2)
	_check(not detour.beckons(), "a chest opens for who stands by it")
	_check(_embers(arena) >= embers + 4, "a chest spills fire")
	_check(int(arena.get("_level")) > level or int(arena.get("_level_progress")) > progress,
		"a chest is worth growth")
	_check(int(arena.get("_health")) == int(arena.get("_max_health")), "a chest costs no heart")
	await _drop(arena)


## With the ground full of fire, what the next kill leaves falls into a flame that lies there already.
## None of it is lost, and four small ones make a golden one.
func _test_crowded_embers() -> void:
	var arena: Node2D = await _new_arena()
	arena.set_process(false)
	var far: Vector2 = (arena.get("_player") as Node2D).position + Vector2(400.0, 200.0)
	for kill in 24:
		arena.call("_drop_moon_ember", far + Vector2(kill % 5, 0.0) * 6.0, false)
		arena.call("_flush_ember_drops")
	var lying: Array[Node] = get_tree().get_nodes_in_group("moon_embers")
	_check(lying.size() == arena.EMBER_CROWD, "a heap of kills leaves %d flames, not 24" % lying.size())
	var worth: float = 0.0
	var golden: int = 0
	for ember: MoonEmber in lying:
		worth += ember.charge
		golden += int(ember.elite)
		_check(ember.elite == (ember.charge >= 4.0), "a flame is golden from the worth of four on")
	_check(is_equal_approx(worth, 24.0), "worth as much as they were (%.1f)" % worth)
	_check(golden > 0, "some of them golden")
	arena.call("_drop_moon_ember", far + Vector2(-400.0, 0.0), false)
	arena.call("_flush_ember_drops")
	_check(get_tree().get_node_count_in_group("moon_embers") == arena.EMBER_CROWD + 1,
		"one that falls far from them lies by itself")
	await _drop(arena)


func _test_mimic() -> void:
	var arena: Node2D = await _new_arena()
	var detour: Detour = _stand(arena, Detour.Kind.MIMIC, 20.0)
	var player: Node2D = arena.get("_player") as Node2D
	var from: Vector2 = detour.position
	await _pass(1.9)
	_check(detour.stage == Detour.Stage.RUNNING, "a mimic runs once touched")
	_check(detour.position.distance_to(player.position) > from.distance_to(player.position),
		"and it runs away")
	player.position = detour.position
	await _pass(0.6)
	_check(detour.stage == Detour.Stage.SPENT, "touching it again ends it")
	await _drop(arena)


func _test_table() -> void:
	var arena: Node2D = await _new_arena()
	arena.call("_set_health", 3)
	var detour: Detour = _stand(arena, Detour.Kind.TABLE, 20.0)
	await _pass(1.0)
	_check(detour.beckons() and int(arena.get("_health")) == 3, "passing an altar costs nothing")
	await _pass(1.2)
	_check(int(arena.get("_health")) == 2, "an altar takes one heart")
	_check(not detour.beckons(), "an altar works once")
	for wait in 90:
		if get_tree().paused:
			break
		await get_tree().process_frame
	_check(get_tree().paused, "an altar gives a relic to choose")
	await _drop(arena)

	arena = await _new_arena()
	arena.call("_set_health", 1)
	detour = _stand(arena, Detour.Kind.TABLE, 20.0)
	await _pass(4.5)
	_check(int(arena.get("_health")) == 1, "an altar never takes the last heart")
	_check(detour.beckons(), "it waits for a better moment")
	await _drop(arena)


func _test_cart() -> void:
	var arena: Node2D = await _new_arena()
	arena.call("_set_health", 2)
	var detour: Detour = _stand(arena, Detour.Kind.CART, 20.0)
	await _pass(1.2)
	_check(int(arena.get("_health")) == 3, "the cart mends one heart")
	_check(not detour.beckons(), "the cart gives one potion")
	arena.call("_set_health", int(arena.get("_max_health")))
	_stand(arena, Detour.Kind.CART, 20.0)
	await _pass(1.2)
	_check(bool(arena.get("_moonfire_on")), "a whole hero drinks moonfire")
	await _drop(arena)


func _test_rabbit() -> void:
	var arena: Node2D = await _new_arena()
	var detour: Detour = _stand(arena, Detour.Kind.RABBIT, 90.0)
	var player: Node2D = arena.get("_player") as Node2D
	await _pass(2.4)
	_check(detour.stage == Detour.Stage.RUNNING, "a rabbit bolts when it notices the hero")
	_check(Room.PLAY.has_point(detour.position), "a rabbit stays in the map")
	player.position = detour.position
	await _pass(0.1)
	_check(detour.stage == Detour.Stage.SPENT, "a rabbit can be caught")
	await _drop(arena)


func _test_rabbit_escapes() -> void:
	var detour := Detour.new()
	var hero := Node2D.new()
	add_child(hero)
	add_child(detour)
	var gone: Array = []
	detour.escaped.connect(func(kind: Detour.Kind) -> void: gone.append(kind))
	hero.position = Room.PLAY.position + Vector2(40.0, 40.0)
	detour.stand(Detour.Kind.RABBIT, hero.position + Vector2(80.0, 60.0), hero)
	for tick in ceili((Detour.RUN_SECONDS + 1.0) * 60.0):
		detour.call("_physics_process", 1.0 / 60.0)
	_check(gone == [Detour.Kind.RABBIT], "a rabbit nobody follows slips away, once")
	_check(Room.PLAY.has_point(detour.position), "without leaving the map")
	detour.queue_free()
	hero.queue_free()
	await get_tree().process_frame


## In front of the chest is as near as behind it.
func _test_reach_all_round() -> void:
	var detour := Detour.new()
	add_child(detour)
	detour.position = Vector2(100.0, 100.0)
	var behind: float = detour.apart(Vector2(100.0, 100.0 - Detour.REACH))
	var before: float = detour.apart(Vector2(100.0, 100.0 + Detour.FEET + Detour.REACH))
	_check(is_equal_approx(behind, Detour.REACH) and is_equal_approx(before, Detour.REACH),
		"a chest is as easy to reach from the front as from behind")
	detour.queue_free()


func _test_quiet_while_busy() -> void:
	var arena: Node2D = await _new_arena()
	_stand(arena, Detour.Kind.CHEST, 300.0)
	await get_tree().process_frame
	await get_tree().process_frame
	var stars: Array = ((arena.get("_hud") as Control).get("minimap") as Minimap).marks.filter(
		func(mark: Dictionary) -> bool: return mark["sign"] == WaySigns.Mark.FIND)
	_check(stars.size() == 1 and not stars[0].get("wanted", false),
		"a detour is a star on the map that does not call")
	var embers: int = _embers(arena)
	arena.set("_over", true)
	arena.call("_on_detour_resolved", Detour.Kind.CHEST, Vector2.ZERO)
	_check(_embers(arena) == embers, "nothing is paid out after a run is over")
	arena.set("_over", false)
	await _drop(arena)


## Falling next to a chest must not open it behind the result screen.
func _test_waits_for_a_continue() -> void:
	var arena: Node2D = await _new_arena()
	var detour: Detour = _stand(arena, Detour.Kind.CHEST, 10.0)
	await _pass(0.2)
	arena.call("_finish", false)
	await _pass(1.5)
	_check(detour.beckons(), "a chest waits while the result is up")
	Vault.continue_coins = 1
	_check(bool(arena.call("continue_run")), "the run goes on")
	(arena.get("_player") as Node2D).position = detour.position + Vector2(10.0, 0.0)
	var embers: int = _embers(arena)
	await _pass(1.2)
	_check(not detour.beckons() and _embers(arena) >= embers + 4,
		"and the chest still pays after a continue")
	detour.hold_still(false)
	_check(not detour.is_physics_processing(), "a spent detour stays asleep")
	await _drop(arena)


## A chest set down where a mimic was hopping stands straight on the ground.
func _test_stands_straight() -> void:
	var arena: Node2D = await _new_arena()
	var detour: Detour = _stand(arena, Detour.Kind.CHEST, 300.0)
	var pose: Node2D = detour.get("_pose") as Node2D
	pose.rotation = 0.14
	pose.position.y = Detour.FEET - 9.0
	_stand(arena, Detour.Kind.TABLE, 300.0)
	_check(is_zero_approx(pose.rotation) and is_equal_approx(pose.position.y, Detour.FEET),
		"nothing of the last detour is left on the next")
	await _drop(arena)
