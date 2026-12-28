extends Node

## Every place raids in its own shape.
##
## Runs the real arena on each terrain's room and reads what a raid queues, so the shape is
## checked as positions and not as a promise in a comment: Frost Pass sends a wall with a gap
## in it, Mirewood Marsh three pods with wide gaps between them, Moonlit Ruins a group ahead and,
## a few seconds later, one from behind. The three older shapes are checked for the basics only
## (they are pinned by the game tests that already cover them).

const ARENA_SCENE: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const CENTER: Vector2 = Vector2(950, 590)
const SEED: int = 730_421
const PLACES: Array[Dictionary] = [
	{"room": "res://resources/rooms/forest.tres", "id": "forest"},
	{"room": "res://resources/rooms/field.tres", "id": "field"},
	{"room": "res://resources/rooms/camp.tres", "id": "camp"},
	{"room": "res://resources/rooms/frost.tres", "id": "frost"},
	{"room": "res://resources/rooms/marsh.tres", "id": "marsh"},
	{"room": "res://resources/rooms/ruins.tres", "id": "ruins"},
]

var _failed: int = 0
var _checked: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	if not _is_isolated():
		get_tree().quit(2)
		return
	var arena: Node2D = ARENA_SCENE.instantiate() as Node2D
	add_child(arena)
	await get_tree().process_frame
	await get_tree().process_frame
	arena.call("debug_shield")
	# Nothing may eat the queue while the test reads it.
	arena.set_process(false)
	await _test_every_place_raids(arena)
	_test_arriving_is_not_a_raid(arena)
	_test_first_relic_is_not_another(arena)
	_test_ember_help_waits_for_the_fire_to_end(arena)
	_test_traits_stand_clear_of_the_break_gauge(arena)
	_test_pointers_know_the_small_map(arena)
	await _test_squall(arena)
	await _test_tide(arena)
	await _test_vigil(arena)
	arena.queue_free()
	await get_tree().process_frame
	_finish()


## Build `path` with no structures in it (so no spirit is nudged off its mark), stand the player
## at `at` and empty the queue.
func _stand(arena: Node2D, path: String, at: Vector2, velocity: Vector2 = Vector2.ZERO) -> void:
	var kind: RoomKind = (load(path) as RoomKind).duplicate() as RoomKind
	kind.obstacle_count = 0
	(arena.get("_room") as Room).build(kind, SEED)
	var player: CharacterBody2D = arena.get("_player") as CharacterBody2D
	player.position = at
	player.velocity = velocity
	(arena.get("_raid_queue") as Array).clear()


func _offsets(arena: Node2D) -> Array[Vector2]:
	var player: Node2D = arena.get("_player") as Node2D
	var found: Array[Vector2] = []
	for queued in arena.get("_raid_queue") as Array:
		found.append((queued as Dictionary)["at"] as Vector2 - player.position)
	return found


func _test_every_place_raids(arena: Node2D) -> void:
	for place in PLACES:
		_stand(arena, str(place["room"]), CENTER)
		_expect_equal(str(arena.call("_analytics_terrain_id")), str(place["id"]),
			"%s reports its own id" % place["id"])
		arena.call("_announce_world_rule")
		arena.call("_raid")
		var offsets: Array[Vector2] = _offsets(arena)
		# A vigil queues its first group now and the second a few seconds later.
		var least: int = 4 if str(place["id"]) == "ruins" else 5
		_expect_true(offsets.size() >= least, "%s raid queues a pack (%d)" % [place["id"], offsets.size()])
		for offset in offsets:
			var at: Vector2 = CENTER + offset
			_expect_true(Room.PLAY.grow(1.0).has_point(at),
				"%s raid stays inside the play area %s" % [place["id"], at])
			_expect_true(offset.length() >= 140.0,
				"%s raid never spawns on top of you (%.0f)" % [place["id"], offset.length()])
		(arena.get("_raid_queue") as Array).clear()
		await get_tree().process_frame
	# A ruins vigil schedules its second beat; leave that place so it cannot land in the next test.
	arena.set("_zone_serial", int(arena.get("_zone_serial")) + 1)


## The way in says what to expect; only a raid shouts that somebody is attacking.
func _test_arriving_is_not_a_raid(arena: Node2D) -> void:
	var banner: Label = (arena.get("_hud") as Control).get("_banner") as Label
	var before: String = TranslationServer.get_locale()
	for locale in ["ko", "en", "ja", "zh_CN", "zh_TW"]:
		TranslationServer.set_locale(locale)
		var said: Array[String] = []
		for place in PLACES:
			_stand(arena, str(place["room"]), CENTER)
			arena.call("_announce_world_rule")
			var arriving: String = banner.text
			arena.call("_raid")
			_expect_true(not arriving.contains("_") and arriving != banner.text,
				"%s arriving does not sound like its raid in %s (%s)" % [place["id"], locale, arriving])
			_expect_true(arriving not in said, "%s has a line of its own in %s" % [place["id"], locale])
			said.append(arriving)
			(arena.get("_raid_queue") as Array).clear()
	TranslationServer.set_locale(before)
	arena.set("_zone_serial", int(arena.get("_zone_serial")) + 1)


func _test_first_relic_is_not_another(arena: Node2D) -> void:
	var before: String = TranslationServer.get_locale()
	for locale in ["ko", "en", "ja", "zh_CN", "zh_TW"]:
		TranslationServer.set_locale(locale)
		var first: String = arena.call("_relic_gained_line", "Moon Ward", 1)
		var second: String = arena.call("_relic_gained_line", "Moon Ward", 2)
		_expect_true(first.contains("Moon Ward") and not first.contains("1"),
			"the first relic is not counted in %s (%s)" % [locale, first])
		_expect_true(second.contains("Moon Ward") and second.contains("2"),
			"the second one is in %s (%s)" % [locale, second])
	TranslationServer.set_locale(before)


func _test_ember_help_waits_for_the_fire_to_end(arena: Node2D) -> void:
	var banner: Label = (arena.get("_hud") as Control).get("_banner") as Label
	arena.set("_ember_help_shown", false)
	arena.set("_moonfire_on", true)
	banner.text = ""
	arena.call("_on_ember_collected", 1.0, CENTER)
	_expect_equal(banner.text, "", "nobody ablaze is told how to get ablaze")
	arena.set("_moonfire_on", false)
	arena.set("_moonfire_charge", 0.0)
	arena.call("_on_ember_collected", 1.0, CENTER)
	_expect_equal(banner.text, tr("EMBER_HELP") % 1, "the first ember after it explains itself")


func _test_traits_stand_clear_of_the_break_gauge(arena: Node2D) -> void:
	var hud: Control = arena.get("_hud") as Control
	hud.call("set_boss", true, 1.0, "Mirewood Toad", Color.GREEN, "Echo, Aegis")
	hud.call("set_break", 0.5, false)
	var line: Label = hud.get("_boss_detail") as Label
	var font: Font = line.get_theme_font("font")
	var foot: float = line.position.y + font.get_height(line.get_theme_font_size("font_size"))
	_expect_true((hud.get("_break_bar") as Control).position.y >= foot,
		"the break gauge lies under the letters (%.1f)" % foot)
	var gauge: Rect2 = (hud.get("_break_bar") as Control).get_global_rect()
	_expect_true(gauge.end.y <= BeaconCompass.GUARDIAN_HUD_SAFE_Y - 23.0,
		"the arrow to a guardian stays off that gauge (%.1f)" % gauge.end.y)
	hud.call("set_boss", false)


func _test_pointers_know_the_small_map(arena: Node2D) -> void:
	arena.call("_point_compass", 0.0)
	var cover: Rect2 = (arena.get("_compass") as BeaconCompass).cover
	var map: Control = (arena.get("_hud") as Control).get("minimap") as Control
	_expect_true(cover.encloses(map.get_global_rect()), "the pointers know where the small map lies")


## A wall: one row (or more) straight across the approach, with a two-lane gap that is not at
## either end, so there is always a place to slip through. A tree in a lane may hold its
## walker a few steps back, never in another lane.
func _test_squall(arena: Node2D) -> void:
	for attempt in 12:
		_stand(arena, "res://resources/rooms/frost.tres", CENTER)
		arena.call("_queue_squall", 9)
		var offsets: Array[Vector2] = _offsets(arena)
		_expect_equal(offsets.size(), 9, "a squall of nine queues nine")
		if offsets.size() != 9:
			return
		# The wall runs across one axis: every walker is far out along it.
		var least := Vector2(INF, INF)
		for offset in offsets:
			least = least.min(offset.abs())
		var wall_is_vertical: bool = least.x > least.y
		var lanes: Dictionary = {}
		for offset in offsets:
			var across: float = offset.y if wall_is_vertical else offset.x
			var lane: int = roundi(across / 34.0)
			_expect_true(absf(across - float(lane) * 34.0) < 0.5,
				"a walker stands in the middle of its lane (%.1f)" % across)
			_expect_true(absf(offset.x if wall_is_vertical else offset.y) >= 224.0,
				"nobody stands closer than the wall")
			lanes[lane] = true
		_expect_equal(lanes.size(), 7, "nine lanes less a two-lane door hold walkers")
		var empty: Array[int] = []
		for lane in range(-4, 5):
			if not lanes.has(lane):
				empty.append(lane)
		_expect_equal(empty.size(), 2, "two lanes are open")
		if empty.size() == 2:
			_expect_equal(empty[1] - empty[0], 1, "the open lanes are one door")
			_expect_true(empty[0] > -4 and empty[1] < 4, "the door is not at an end")
		(arena.get("_raid_queue") as Array).clear()


## Three pods with a wide gap between each pair: sorted by angle, the three largest gaps all
## exceed 60 degrees and no pod is wider than 40.
func _test_tide(arena: Node2D) -> void:
	for many in [7, 9, 10, 13, 21]:
		_stand(arena, "res://resources/rooms/marsh.tres", CENTER)
		arena.call("_queue_tide", many)
		var offsets: Array[Vector2] = _offsets(arena)
		_expect_equal(offsets.size(), many, "a tide of %d queues %d" % [many, many])
		var angles: Array[float] = []
		for offset in offsets:
			angles.append(offset.angle())
		angles.sort()
		var gaps: Array[float] = []
		for index in angles.size():
			var gap: float = angles[0] + TAU - angles[index] if index == angles.size() - 1 \
				else angles[index + 1] - angles[index]
			gaps.append(rad_to_deg(gap))
		gaps.sort()
		gaps.reverse()
		_expect_true(gaps[0] > 60.0 and gaps[1] > 60.0 and gaps[2] > 60.0,
			"a tide of %d leaves three wide gaps (%.0f %.0f %.0f)" % [many, gaps[0], gaps[1], gaps[2]])
		# The fourth-largest gap is inside a pod: pods are tight.
		if gaps.size() > 3:
			var shown: PackedStringArray = PackedStringArray()
			for offset in offsets:
				shown.append("%.0f@%.0f" % [offset.length(), rad_to_deg(offset.angle())])
			_expect_true(gaps[3] < 40.0, "a pod of a tide of %d is tight (%.0f) %s" % [
				many, gaps[3], ", ".join(shown)])
		(arena.get("_raid_queue") as Array).clear()


## Two beats: the group ahead is queued now, the group behind a few seconds later, and only if
## the place is still the one it was called in.
func _test_vigil(arena: Node2D) -> void:
	_stand(arena, "res://resources/rooms/ruins.tres", CENTER, Vector2(150, 0))
	arena.call("_queue_vigil", 9)
	var first: Array[Vector2] = _offsets(arena)
	_expect_equal(first.size(), 5, "the first beat is a little over half the raid")
	for offset in first:
		_expect_true(offset.x > 0.0 and absf(rad_to_deg(offset.angle())) < 62.0,
			"the first group is ahead of you %s" % offset)
	await get_tree().create_timer(3.6).timeout
	var both: Array[Vector2] = _offsets(arena)
	_expect_equal(both.size(), 9, "the second beat arrives, making the whole raid")
	if both.size() == 9:
		for index in range(5, 9):
			_expect_true(both[index].x < 0.0, "the second group comes from behind %s" % both[index])

	# A raid that outlived its place is dropped, like every queued one.
	_stand(arena, "res://resources/rooms/ruins.tres", CENTER, Vector2(150, 0))
	arena.call("_queue_vigil", 9)
	arena.set("_zone_serial", int(arena.get("_zone_serial")) + 1)
	await get_tree().create_timer(3.6).timeout
	_expect_equal(_offsets(arena).size(), 5, "a second beat for a place you left never arrives")
	(arena.get("_raid_queue") as Array).clear()


func _finish() -> void:
	if _failed > 0:
		printerr("raid-formations test failed — ", _failed, "/", _checked, " case(s)")
		get_tree().quit(1)
		return
	print("raid-formations test passed — ", _checked, " case(s)")
	get_tree().quit(0)


func _is_isolated() -> bool:
	var expected_root: String = OS.get_environment(
		"MOONLIT" + "_VAULT" + "_TEST" + "_ROOT").simplify_path()
	var user_root: String = ProjectSettings.globalize_path("user://").simplify_path()
	var safe: bool = not expected_root.is_empty() and user_root.begins_with(expected_root + "/")
	if not safe:
		printerr("raid-formations test aborted: user:// path is not isolated — ", user_root)
	return safe


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	_checked += 1
	if actual == expected:
		return
	_failed += 1
	printerr("  failed: ", label, " — expected ", expected, ", got ", actual)


func _expect_true(value: bool, label: String) -> void:
	_expect_equal(value, true, label)
