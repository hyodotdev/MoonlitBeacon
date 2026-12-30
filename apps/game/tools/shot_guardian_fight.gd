extends Node

## Pictures of three things a player asked about: a hero who goes on shooting at a guardian across the
## picture, a shield that answers a blow, and a circling piece that is used up on whoever runs into it.
##
##     node scripts/godot-run.mjs --windowed --timeout 90 res://tools/shot_guardian_fight.tscn -- out=<folder> hero=warden
##
## Six frames of each, a twelfth of a second apart.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")

var _out: String = ""
var _hero: String = "warden"
var _arena: Node2D = null
var _player: Node2D = null


func _ready() -> void:
	for raw in OS.get_cmdline_user_args():
		var parts: PackedStringArray = raw.split("=", true, 1)
		if parts[0] == "out" and parts.size() == 2:
			_out = parts[1]
		elif parts[0] == "hero" and parts.size() == 2:
			_hero = parts[1]
	get_window().size = Vector2i(1616, 720)
	_run.call_deferred()


func _run() -> void:
	var request: FileAccess = FileAccess.open("user://test_hero.request", FileAccess.WRITE)
	request.store_string("res://resources/heroes/%s.tres" % _hero)
	request.close()
	get_tree().root.set_meta("moonlit_test_boost", [30, 6])
	_arena = ARENA.instantiate() as Node2D
	add_child(_arena)
	_arena.call("debug_shield")
	await get_tree().create_timer(4.0).timeout
	_player = _arena.get("_player") as Node2D
	_sweep()
	_arena.set("_spawn_timer", 999.0)
	_arena.set("_raid_left", 999.0)
	var guardian: Node2D = await _place_guardian(Vector2(270.0, 10.0))
	await get_tree().create_timer(1.0).timeout
	await _strip("far")
	guardian.global_position = _player.global_position + Vector2(95.0, 5.0)
	guardian.set("_aegis_left", 99.0)
	await get_tree().create_timer(0.6).timeout
	await _strip("shield")
	_arena.set("_guardian", null)
	(_arena.get("_spirits") as Array).erase(guardian)
	guardian.queue_free()
	_sweep()
	var finisher: Finisher = _arena.get("_finisher")
	finisher.filled = 4.5 / float(Finisher.PIECES)
	_arena.call("_sync_finisher")
	await get_tree().create_timer(0.8).timeout
	# The blade in the hand would fell them first.
	_player.set("attack_cooldown_time", 99.0)
	_player.set("_attack_cooldown", 99.0)
	_arena.set("_arrow_timer", 99.0)
	for side in [Vector2(120.0, 6.0), Vector2(-120.0, -6.0)]:
		_arena.call("_summon", _player.global_position + side, "res://resources/stalker.tres", 6.0)
	var had: int = finisher.bumped
	for frame in 400:
		await get_tree().process_frame
		if finisher.bumped > had:
			break
	print("BUMPED %d" % (finisher.bumped - had))
	await _strip("bump")
	get_tree().quit()


func _place_guardian(offset: Vector2) -> Node2D:
	_arena.set("_cycle", 6)
	_arena.call("_summon_guardian")
	await get_tree().create_timer(1.6).timeout
	var guardian: Node2D = _arena.get("_guardian")
	guardian.set_physics_process(false)
	guardian.set("mutations", [Expedition.Mutation.AEGIS] as Array[int])
	guardian.global_position = _player.global_position + offset
	guardian.reset_physics_interpolation()
	_arena.call("_clear_hostile_projectiles")
	return guardian


func _sweep() -> void:
	(_arena.get("_raid_queue") as Array).clear()
	for spirit: Variant in (_arena.get("_spirits") as Array).duplicate():
		if is_instance_valid(spirit):
			(spirit as Node).queue_free()
	(_arena.get("_spirits") as Array).clear()


func _strip(label: String) -> void:
	for frame in 6:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [_out, label, frame])
		await get_tree().create_timer(0.083).timeout
	print("SHOT %s" % label)
