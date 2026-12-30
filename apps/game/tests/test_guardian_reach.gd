extends Node

## The hero keeps fighting for as long as a guardian can be seen.
##
## Players of late cycles wrote that the hero hardly attacked a guardian. Reach was counted to the middle
## of its feet, though its body is wider than most blades are long, and a shield made it no target at all.
## So the hands lay still for a quarter of those fights, once for 35 seconds. This stands every hero before
## a real guardian: at the side of its body, across the picture, and before its shield.

const ARENA_SCENE: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const HERO_IDS: Array[String] = ["warden", "dancer", "keeper", "knight", "eclipse", "sage"]
const GUARDIANS: Array[String] = ["forest_thorn", "field_storm", "camp_siege", "frost", "marsh", "ruins"]

var _failed: int = 0
var _checked: int = 0


func _ready() -> void:
	var root: String = OS.get_environment("MOONLIT" + "_VAULT" + "_TEST" + "_ROOT").simplify_path()
	if root.is_empty() or not ProjectSettings.globalize_path("user://").simplify_path().begins_with(root + "/"):
		printerr("guardian reach test aborted: user:// is not isolated")
		get_tree().quit(2)
		return
	_run.call_deferred()


func _run() -> void:
	CombatFeel.effects = false
	for index in HERO_IDS.size():
		await _test_hero(HERO_IDS[index], GUARDIANS[index])
	print("guardian reach: %d checks, %d failed" % [_checked, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _test_hero(hero_id: String, guardian_name: String) -> void:
	var arena: Node2D = ARENA_SCENE.instantiate() as Node2D
	add_child(arena)
	for frame in 2:
		await get_tree().process_frame
	arena.set_process(false)
	for spirit: Node in (arena.get("_spirits") as Array).duplicate():
		spirit.queue_free()
	(arena.get("_spirits") as Array).clear()
	arena.set("_run_hero", load("res://resources/heroes/%s.tres" % hero_id))
	arena.set("_run_hero_path", "res://resources/heroes/%s.tres" % hero_id)
	arena.call("_recompute")
	arena.call("_settle_rates")
	var player := arena.get_node("Player") as Node2D

	var guardian: Node2D = preload("res://scenes/actors/spirit.tscn").instantiate()
	guardian.set("kind", load("res://resources/guardian_%s.tres" % guardian_name))
	guardian.set("guardian_cycle", 8)
	arena.add_child(guardian)
	guardian.set_physics_process(false)
	guardian.set("_materialized", true)
	arena.set("_guardian", guardian)
	(arena.get("_spirits") as Array).append(guardian)
	var name_here: String = "%s before %s: " % [hero_id, guardian_name]
	var body: Vector2 = guardian.call("hit_reach")

	# At its side, a hand's breadth from what is drawn.
	guardian.global_position = player.global_position + Vector2(body.x + 10.0, 0.0)
	_true(Impact.apart(guardian, player.global_position) < 40.0, name_here + "it is near when its body is near")
	_same(arena.call("_nearest_spirit"), guardian, name_here + "the blade finds it")
	var before: int = _hurt(guardian)
	player.set("_attack_cooldown", 0.0)
	arena.call("_swing_at", guardian)
	_true(_hurt(guardian) > before, name_here + "and cuts it")

	# Across the picture: whoever sees it shoots at it, and the shot arrives.
	guardian.global_position = player.global_position + Vector2(290.0, 0.0)
	await _clear_shots()
	before = _hurt(guardian)
	arena.set("_arrow_timer", 0.0)
	arena.call("_fire_arrows", 0.016)
	_true(float(arena.get("_arrow_timer")) > 0.0, name_here + "a shot leaves for it across the picture")
	for step in 200:
		await get_tree().physics_frame
		if _hurt(guardian) > before:
			break
	_true(_hurt(guardian) > before, name_here + "and arrives")
	guardian.global_position = player.global_position + Vector2(600.0, 0.0)
	arena.set("_arrow_timer", 0.0)
	arena.call("_fire_arrows", 0.016)
	_true(float(arena.get("_arrow_timer")) <= 0.0, name_here + "far outside the picture the shot is saved")

	# Its shield: the hands go on, nothing hurts, and what is used up by a hit is kept.
	guardian.global_position = player.global_position + Vector2(body.x + 10.0, 0.0)
	await _clear_shots()
	guardian.set("_aegis_left", 2.0)
	before = _hurt(guardian)
	_same(arena.call("_nearest_spirit"), guardian, name_here + "the blade goes on against a shield")
	arena.call("_swing_at", guardian)
	_same(_hurt(guardian), before, name_here + "which nothing passes")
	_true(float(guardian.get("_aegis_ping")) > 0.5, name_here + "and which lights up")
	_true(not Impact.can_hurt(guardian), name_here + "a saved blade waits")
	var saved: Finisher = arena.get("_finisher")
	saved.filled = 1.0
	arena.call("_on_finisher_pressed")
	_true(saved.is_ready(), name_here + "and so does the finisher")

	# Without it the finisher finds a guardian wherever its button says so.
	guardian.set("_aegis_left", 0.0)
	var far: float = BladeStorm.reach_of(arena.get("_run_hero").attack_profile)
	guardian.global_position = player.global_position + Vector2(far + body.x * 0.5, 0.0)
	_true(arena.call("_nearest_in", far) == guardian, name_here + "the finisher's button sees it")
	before = _hurt(guardian)
	arena.call("_on_finisher_pressed")
	_true(not saved.is_ready(), name_here + "and throws")
	for step in 240:
		await get_tree().physics_frame
		if _hurt(guardian) > before:
			break
	_true(_hurt(guardian) > before, name_here + "and what is thrown comes down on it")

	arena.queue_free()
	for frame in 2:
		await get_tree().process_frame


func _hurt(guardian: Node2D) -> int:
	return int(guardian.get("_guardian_full_health")) - int(guardian.get("_health")) \
		+ ceili(float(guardian.get("_guardian_deferred_damage")))


func _clear_shots() -> void:
	for shot in get_tree().get_nodes_in_group("friendly_projectiles"):
		shot.queue_free()
	await get_tree().process_frame


func _same(actual: Variant, expected: Variant, label: String) -> void:
	_checked += 1
	if actual != expected:
		_failed += 1
		printerr("  failed: ", label, " — expected ", expected, ", got ", actual)


func _true(value: bool, label: String) -> void:
	_same(value, true, label)
