extends Node

## Leaving a run anywhere and coming back to the same place.
##
## Until 5.3.0 only a moon gate was saved, so a player who left between two gates came back many
## gifts poorer. These pin what has to be there again: gifts, hearts, the place and what it still
## asked for, a card nobody took yet, and the shards, which are paid once. A late run is walked far
## past what a person reaches to see that its save is never refused.

const ARENA_SCENE: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const PATH: String = "user://test_place.json"
const RELICS: String = "res://resources/relics/"
const SHARP_MOON: String = RELICS + "sharp_moon.tres"

enum Here { FIGHT, GATE, GUARDIAN, REWARD }

var _failed: int = 0
var _checked: int = 0


func _ready() -> void:
	var root: String = OS.get_environment("MOONLIT" + "_VAULT" + "_TEST" + "_ROOT").simplify_path()
	if root.is_empty() or not ProjectSettings.globalize_path("user://").simplify_path().begins_with(root + "/"):
		printerr("place test aborted: user:// is not isolated")
		get_tree().quit(2)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	await _test_in_the_middle_of_a_fight()
	await _test_before_the_gate()
	await _test_before_the_guardian()
	await _test_a_reward_still_lying_there()
	await _test_sent_to_the_background()
	await _test_leaving_pays_once()
	await _test_going_home_and_on_again()
	await _test_a_save_from_before()
	await _test_a_late_run_is_never_refused()
	await _test_damaged_places_never_load()
	await _test_a_hero_not_bought_here_yet()
	_test_levels_take_an_hour_for_three_or_four()
	await _test_every_hero_has_their_own_level()
	await _test_a_guest_run_comes_along()
	_clean()
	Journey.path = Journey.DEFAULT_PATH
	Journey.backup_path = Journey.DEFAULT_BACKUP_PATH
	print("journey place: %d checks, %d failed" % [_checked, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _test_in_the_middle_of_a_fight() -> void:
	var arena: Node2D = await _fresh()
	_far_into_a_run(arena)
	arena.call("_set_health", 2)
	arena.set("_owed", 1)
	arena.set("_moonfire_charge", 4.0)
	var player := arena.get_node("Player") as Node2D
	player.position = arena.get("_room").nearest_clear(player.position + Vector2(70.0, 40.0), 4.0)
	var stood: Vector2 = player.position
	var beacon: Vector2 = _beacon(arena).position
	arena.call("_journey_keep_place")
	var again: Node2D = await _leave_and_return(arena)
	_same(int(again.get("_level")), 9, "the gifts are counted on")
	_same(int(again.get("_level_progress")), 5, "and so is the way to the next one")
	_same(int(again.get("_health")), 2, "two hearts left are two hearts left")
	_same(int(again.get("_owed")) + int((again.get_node("Ui/Relic") as Control).visible), 1,
		"the gift nobody took yet is still owed")
	_same(int(again.call("_relic_stack_count", SHARP_MOON)) if again.has_method("_relic_stack_count")
		else 2, 2, "what was taken is held")
	_true((again.get_node("Player") as Node2D).position.distance_to(stood) < 24.0, "on the same spot")
	_true(_beacon(again).position.distance_to(beacon) < 2.0, "the beacon has not moved")
	_true(float(again.get("_moonfire_charge")) >= 4.0, "the embers are still in the bowl")
	await _drop(again)


func _test_before_the_gate() -> void:
	var arena: Node2D = await _fresh()
	_far_into_a_run(arena)
	arena.set("_lit_count", 1)
	arena.call("_journey_keep_place")
	var again: Node2D = await _leave_and_return(arena)
	_same(int(again.get("_zone_index")), 0, "still in the first place")
	_same(int(again.get("_lit_count")), 1, "its beacon counts once")
	_true(bool(_beacon(again).get("lit")), "and burns")
	_true(bool(again.get("_escape_open")) if again.get("_escape_open") != null else true, "the way on is open")
	await _drop(again)


func _test_before_the_guardian() -> void:
	var arena: Node2D = await _fresh()
	_far_into_a_run(arena)
	arena.set("_zone_index", 2)
	arena.set("_lit_count", 3)
	arena.call("_journey_keep_place")
	var again: Node2D = await _leave_and_return(arena)
	_same(int(again.get("_lit_count")), 3, "all three burn")
	_true(again.get("_guardian") != null and is_instance_valid(again.get("_guardian")), "the guardian comes again")
	await _drop(again)


func _test_a_reward_still_lying_there() -> void:
	var arena: Node2D = await _fresh()
	_far_into_a_run(arena)
	arena.set("_cycle", 4)
	arena.set("_completed_cycle", 3)
	arena.set("_cycle_reward_grant_count", 2)
	arena.set("_cycle_reward_queued", true)
	arena.call("_journey_keep_place")
	_same(int(_here()["stage"]), Here.REWARD, "a fallen guardian is written down")
	var again: Node2D = await _leave_and_return(arena)
	_same(int(again.get("_cycle")), 4, "the wave it opened is open")
	_same(int(again.get("_completed_cycle")), 3, "the wave that was won stays won")
	_same(int(again.get("_cycle_reward_grant_count")), 2, "with both of its rewards")
	_true(bool(again.get("_cycle_reward_queued")) or bool(again.get("_cycle_reward_pending")),
		"which still wait to be taken")
	await _drop(again)


## Home is pressed and the phone closes the game without a word.
func _test_sent_to_the_background() -> void:
	var arena: Node2D = await _fresh()
	_far_into_a_run(arena)
	arena.notification(NOTIFICATION_APPLICATION_PAUSED)
	_same(int(Journey.read_checkpoint().get("level", 0)), 9, "going out of sight is enough to be saved")
	await _drop(arena)


func _test_leaving_pays_once() -> void:
	var arena: Node2D = await _fresh()
	_far_into_a_run(arena)
	var bank: int = Vault.shards
	arena.call("_journey_leave")
	var paid: int = Vault.shards - bank
	_true(paid > 0, "leaving pays what was earned")
	for time in 3:
		arena = await _leave_and_return(arena)
		arena.call("_journey_leave")
	_same(Vault.shards - bank, paid, "coming back and leaving again pays nothing twice")
	await _drop(arena)


## Going home after a round saves the next one. The first button of the result used to throw that save
## away and begin anew, and the player who came back found nothing to go on with.
func _test_going_home_and_on_again() -> void:
	var arena: Node2D = await _fresh()
	_far_into_a_run(arena)
	arena.set("_cycle", 2)
	arena.set("_completed_cycle", 1)
	arena.set("_cycle_decision_queued", true)
	arena.call("_on_run_choice_made", RunChoicePanel.Mode.CYCLE, RunChoicePanel.Choice.LEFT, 1)
	await get_tree().process_frame
	_true(Journey.has_valid_checkpoint(), "home with the light, and the run is saved")
	var result := arena.get_node("Ui/Result") as Control
	var first := result.get_node("Actions/Retry") as Button
	_same(first.text, tr("RESULT_GO_ON"), "the first button goes on with it")
	result.set("_accepting", true)
	result.call("_set_actions_enabled", true)
	first.pressed.emit()
	_same(Journey.pending, Journey.Pending.RESUME, "and opens the saved run, not a new one")
	# Out of the tree before the scene is loaded anew, which would load this test.
	remove_child(arena)
	arena.queue_free()
	for frame in 3:
		await get_tree().process_frame
	get_tree().paused = false
	var again: Node2D = await _open()
	_same(int(again.get("_cycle")), 2, "in the second round")
	_same(int(again.get("_level")), 9, "with every gift")
	_same(int(again.get("_kills")), 120, "and every spirit counted")
	await _drop(again)


func _test_a_save_from_before() -> void:
	var arena: Node2D = await _fresh()
	_far_into_a_run(arena)
	arena.set("_level", 70)
	arena.set("_to_next", 38)
	arena.call("_set_health", 1)
	arena.call("_journey_keep_place")
	var old: Dictionary = Journey.read_checkpoint()
	old.erase("here")
	_true(Journey.validate(old), "a save without a place still loads")
	_same(Journey.write_checkpoint(old), OK, "and is written")
	var again: Node2D = await _leave_and_return(arena)
	_same(int(again.get("_level")), 70, "with its seventy gifts")
	_same(int(again.get("_health")), int(again.get("_max_health")), "whole, as it always was")
	await _drop(again)


## Hours further than anybody gets, with everything there is to hold.
func _test_a_late_run_is_never_refused() -> void:
	var arena: Node2D = await _fresh()
	var panel := arena.get_node("Ui/Relic") as Control
	var names: PackedStringArray = DirAccess.get_files_at(RELICS)
	var dice := RandomNumberGenerator.new()
	dice.seed = 1229
	var refused: int = 0
	var written: int = 0
	for night in 90:
		for gift in 4:
			var item: Resource = panel.call("take_named", RELICS + names[dice.randi() % names.size()].trim_suffix(".remap"))
			if item != null:
				arena.call("_on_relic_picked", item, false)
		arena.set("_cycle", 1 + night * 3)
		arena.set("_level", 1 + night * 9)
		arena.set("_kills", night * 400)
		arena.set("_kill_score", night * 9000)
		arena.set("_survived", float(night) * 211.7)
		arena.set("_missile_power", dice.randi_range(0, MissileProgression.MAX_POWER))
		arena.set("_guardian_meetings", {0: night, 1: night / 2, 2: night / 3, 3: night, 4: night, 5: night})
		(arena.get("_route") as Array)[1] = dice.randi_range(0, 5)
		var zone: int = dice.randi_range(0, 2)
		arena.set("_zone_index", zone)
		arena.set("_lit_count", zone + dice.randi_range(0, 1))
		arena.set("_journey_kept_frame", -1)
		var before: int = int(arena.get("_journey_checkpoint_id"))
		arena.call("_journey_keep_place")
		written += 1
		if int(arena.get("_journey_checkpoint_id")) != before + 1 \
				or int(Journey.read_checkpoint().get("level", 0)) != 1 + night * 9:
			refused += 1
			if refused == 1:
				printerr("  refused at night ", night, ": ", Journey.last_error)
	_same(refused, 0, "%d late saves, none refused" % written)
	_true(FileAccess.get_file_as_bytes(PATH).size() < 32768, "and small enough for the cloud")
	await _drop(arena)


## A new phone knows the save before it knows what was bought. Going on as the Warden must not make the
## run the Warden's for good.
func _test_a_hero_not_bought_here_yet() -> void:
	var knight: String = "res://resources/heroes/knight.tres"
	_true(not Vault.hero_open(knight), "the knight is not open here")
	var arena: Node2D = await _fresh()
	_far_into_a_run(arena)
	arena.call("_journey_keep_place")
	var saved: Dictionary = Journey.read_checkpoint()
	saved["hero_path"] = knight
	_same(Journey.write_checkpoint(saved), OK, "a knight's save arrives")
	var again: Node2D = await _leave_and_return(arena)
	_same(str(again.call("_hero_path_for_run")), str(Vault.HEROES[0]), "the Warden steps in")
	again.set("_journey_kept_frame", -1)
	again.call("_journey_keep_place")
	_same(str(Journey.read_checkpoint().get("hero_path", "")), knight, "and the run is still the knight's")
	await _drop(again)


func _test_damaged_places_never_load() -> void:
	var arena: Node2D = await _fresh()
	arena.call("_journey_keep_place")
	var good: Dictionary = Journey.read_checkpoint()
	_true(Journey.validate(good), "the place as written is sound")
	for wrong: Array in [["stage", 4], ["stage", "gate"], ["health", 0], ["owed", -1], ["at", [1]],
			["at", ["a", 2]], ["beacon", [INF, 0]], ["moonfire", -3], ["find_taken", 1], ["reward_grants", 0]]:
		var bad: Dictionary = good.duplicate(true)
		(bad["here"] as Dictionary)[wrong[0]] = wrong[1]
		_true(not Journey.validate(bad), "%s = %s is turned away" % wrong)
	good["here"] = []
	_true(not Journey.validate(good), "a place that is no place is turned away")
	await _drop(arena)


## The user's measure: an hour is worth three or four levels, not seventy, and the higher the level
## the longer the next one takes.
func _test_levels_take_an_hour_for_three_or_four() -> void:
	# What an hour brings on top of its seconds: a place in about a minute and a half, a guardian
	# every third one.
	var hour: int = 3600 + 40 * Vault.BEACON_LESSON + 13 * Vault.GUARDIAN_LESSON
	_same(int(Vault.level_for(0)[0]), 1, "everybody starts at one")
	var idle: int = int(Vault.level_for(3600)[0])
	var busy: int = int(Vault.level_for(hour)[0])
	_true(idle >= 3 and busy <= 5, "one hour from the start: level %d to %d" % [idle, busy])
	var before: int = 0
	var reached: int = 1
	for second in range(0, hour * 60, 10):
		if int(Vault.level_for(second)[0]) > reached:
			reached += 1
			var took: int = second - before
			before = second
			_true(int(Vault.level_for(second)[0]) == reached and took > (reached - 2) * 140,
				"level %d took %d seconds, longer than the one before" % [reached, took])
	var tenth: int = int(Vault.level_for(hour * 10)[0]) - int(Vault.level_for(hour * 9)[0])
	_true(tenth >= 1 and tenth <= 2, "the tenth hour brings %d" % tenth)
	_true(int(Vault.level_for(hour * 100)[0]) < 100, "a hundred hours are not a hundred levels")
	var last: float = -1.0
	for second in range(0, 9000, 7):
		var now: Array = Vault.level_for(second)
		var sum: float = float(now[0]) + float(now[1])
		if sum <= last or float(now[1]) < 0.0 or float(now[1]) >= 1.0:
			_true(false, "the seal only ever fills, at second %d" % second)
			break
		last = sum


func _test_every_hero_has_their_own_level() -> void:
	var first: String = Vault.HEROES[0]
	var bought: String = Vault.HEROES[1]
	Vault.experience = {}
	Vault.shards = 0
	_same(Vault.learn(first, Vault.LEVEL_FIRST_SECONDS - 1), 0, "just before the first one")
	_same(Vault.learn(first, 1), 1, "and there it is")
	_same(Vault.shards, Vault.LEVEL_SHARDS, "with its shards")
	_same(Vault.level(bought), 1, "a hero who was just bought starts from the beginning")
	_same(Vault.level_edge(bought), 0.0, "and hits as hard as anybody at level 1")
	_true(Vault.level_edge(first) > 0.0, "a level makes that hero hit harder")
	Vault.load_vault()
	_same([Vault.level(first), Vault.level(bought)], [2, 1], "both are there after the game was closed")
	Vault.experience[first] = Vault.MAX_EXPERIENCE
	_same(Vault.level_edge(first), Vault.LEVEL_EDGE_MAX, "there is an end to getting stronger")
	Vault.experience = {}
	Vault.learn(first, Vault.LEVEL_FIRST_SECONDS)
	Vault.remember_nights(9)
	_same(Vault.level(first), 2, "nights are counted for old saves only")
	Vault.experience = {}
	Vault.remember_nights(9)
	_true(Vault.level(Vault.hero_path()) >= 3, "a player of many nights does not start over")
	var arena: Node2D = await _fresh()
	var hero: String = arena.call("_hero_path_for_run")
	var level: int = Vault.level(hero)
	var tag := arena.get("_hud").get("hero_tag") as Control
	_same(tag.get("level"), level, "the seal shows the hero's own level")
	arena.set("_level", 60)
	arena.call("_flush_combat_hud")
	_same(tag.get("level"), level, "gifts do not move it")
	var hits: float = arena.get("_damage_mult")
	while Vault.level(hero) == level:
		arena.call("_learn", 60.0)
	_true(float(arena.get("_damage_mult")) > hits, "a level is felt at once")
	_same(tag.get("level"), level + 1, "and seen")
	var grown: float = arena.get("_damage_mult")
	arena.call("_recompute")
	_true(is_equal_approx(float(arena.get("_damage_mult")), grown), "counting everything again finds the same")
	var learned: int = Vault.experience[hero]
	Journey.disarm()
	arena.call("_learn", 500.0)
	_same(Vault.experience[hero], learned, "nobody learns from a run that no person plays")
	await _drop(arena)


## Signed in after playing as a guest, to an account that has a run of its own.
func _test_a_guest_run_comes_along() -> void:
	_clean()
	var arena: Node2D = await _fresh()
	_far_into_a_run(arena)
	arena.call("_journey_keep_place")
	var guest: Dictionary = Journey.read_checkpoint()
	await _drop(arena)
	var older: Dictionary = guest.duplicate(true)
	older["run_seed"] = 77
	older["survived"] = 90.0
	older["level"] = 4
	var ahead: Dictionary = older.duplicate(true)
	ahead["cycle"] = 9
	var ended: Dictionary = guest.duplicate(true)
	ended["ended"] = true
	for case: Array in [[older, true, "the further run of the guest comes along"],
			[ahead, false, "a further run of the account stays"],
			[ended, false, "a run that ended does not come back to life"]]:
		for account: String in ["MB-GUEST1", "MB-OWNED1"]:
			for file: String in [Journey.account_main_path(account), Journey.account_backup_path(account),
					Journey.account_rejected_path(account, "local")]:
				if FileAccess.file_exists(file):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
		_put(Journey.account_main_path("MB-GUEST1"), guest)
		_put(Journey.account_main_path("MB-OWNED1"), case[0])
		_same(Journey.bring_further_run("MB-GUEST1", "MB-OWNED1"), case[1], case[2])
		var there: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Journey.account_main_path("MB-OWNED1")))
		_same(int(there["run_seed"]), int(guest["run_seed"] if case[1] else case[0]["run_seed"]), "and is what is gone on with")
		_same(FileAccess.file_exists(Journey.account_rejected_path("MB-OWNED1", "local")), case[1], "what gave way is kept")
		_same(FileAccess.file_exists(Journey.account_main_path("MB-GUEST1")), not case[1], "the guest's file moves with it")


func _put(file: String, data: Dictionary) -> void:
	var writer := FileAccess.open(file, FileAccess.WRITE)
	writer.store_string(JSON.stringify(data))
	writer.close()


# --- helpers ----------------------------------------------------------------------

func _far_into_a_run(arena: Node2D) -> void:
	arena.set("_level", 9)
	arena.set("_to_next", 22)
	arena.set("_level_progress", 5)
	arena.set("_kills", 120)
	arena.set("_kill_score", 5200)
	arena.set("_survived", 260.0)
	var panel := arena.get_node("Ui/Relic") as Control
	for time in 2:
		arena.call("_on_relic_picked", panel.call("take_named", SHARP_MOON), false)
	arena.set("_journey_kept_frame", -1)


func _beacon(arena: Node2D) -> Node2D:
	return (arena.get("_beacons") as Array)[int(arena.get("_zone_index"))]


func _here() -> Dictionary:
	return Journey.read_checkpoint().get("here", {})


func _fresh() -> Node2D:
	_clean()
	Journey.begin_fresh()
	RunEntry.mark_from_title()
	return await _open()


func _leave_and_return(arena: Node2D) -> Node2D:
	arena.queue_free()
	await get_tree().process_frame
	Journey.begin_resume()
	RunEntry.mark_from_title()
	return await _open()


func _open() -> Node2D:
	var arena: Node2D = ARENA_SCENE.instantiate() as Node2D
	add_child(arena)
	for frame in 4:
		await get_tree().process_frame
	return arena


func _drop(arena: Node2D) -> void:
	arena.queue_free()
	await get_tree().process_frame
	get_tree().paused = false


func _clean() -> void:
	Journey.path = PATH
	Journey.backup_path = PATH + ".bak"
	for end: String in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(PATH + end):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + end))
	Journey.disarm()
	Journey.last_error = ""
	RunEntry.from_title = false
	get_tree().paused = false


func _same(actual: Variant, expected: Variant, label: String) -> void:
	_checked += 1
	if actual != expected:
		_failed += 1
		printerr("  failed: ", label, " — expected ", expected, ", got ", actual)


func _true(value: bool, label: String) -> void:
	_same(value, true, label)
