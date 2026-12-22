extends Node

## Film the moments combat is judged by, frame by frame, in the real arena.
##
##     node scripts/godot-run.mjs --windowed res://tools/shot_impact.tscn --fixed-fps 60 -- \
##         hero=warden scene=crowd out=/path/to/folder
##
## Scenes: crowd (a ring of ordinary spirits walks in), elite, heavy (one full moon / shell),
## guardian (its rest, its break and its fall), nova, moonstep. `every` is how many frames
## apart the pictures are, `count` how many. Lives in `tools/`, which `_runtime_fingerprint()`
## excludes.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const KINDS: Array[String] = ["drifter", "wisp", "ember", "caster", "weaver", "stalker", "swarm"]

var _arena: Node2D = null
var _player: Node2D = null
var _out: String = "res://../../builds/shots/impact"
var _hero: String = "warden"
var _scene: String = "crowd"
var _every: int = 3
var _count: int = 16
var _tag: String = ""


func _ready() -> void:
	if not OS.has_environment("MOONLIT" + "_VAULT" + "_TEST" + "_ROOT"):
		push_error("run me through godot-run.mjs")
		get_tree().quit(2)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=", true, 1)
		if parts.size() < 2:
			continue
		match parts[0]:
			"hero": _hero = parts[1]
			"scene": _scene = parts[1]
			"out": _out = parts[1]
			"every": _every = maxi(int(parts[1]), 1)
			"count": _count = int(parts[1])
			"tag": _tag = parts[1]
	seed(20261223)
	get_window().size = Vector2i(1616, 720)
	get_window().content_scale_size = Vector2i(808, 360)
	if _tag.is_empty():
		_tag = "%s_%s" % [_scene, _hero]
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	var request: FileAccess = FileAccess.open("user://test_hero.request", FileAccess.WRITE)
	request.store_string("res://resources/heroes/%s.tres" % _hero)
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
	for spirit in (_arena.get("_spirits") as Array).duplicate():
		if is_instance_valid(spirit):
			spirit.queue_free()
	(_arena.get("_spirits") as Array).clear()
	(_arena.get("_hud") as Node).call("set_banner_suppressed", true)
	await _frames(100)
	match _scene:
		"elite":
			_put(Vector2(52, 6), "stalker", 1.0, true)
			_ring(6, 96.0)
			await _frames(57)
		"heavy":
			_ring(9, 44.0, 2.5)
			await _frames(54)
			_arena.set("_full_moon_primed", true)
			_arena.set("_moonstep_primed", true)
		"nova":
			_ring(14, 84.0, 0.4)
			await _frames(56)
			_arena.set("_combo", 14)
			_arena.set("_combo_left", 3.0)
			_arena.call("_heat_up")
		"moonstep":
			_ring(5, 70.0, 6.0)
			await _frames(56)
			_player.call("dash", Vector2.RIGHT)
			_arena.set("_moonstep_spent", false)
			await _frames(2)
			# The shield would turn the blow away before the dash could.
			_arena.set("_invulnerable", 0.0)
			_arena.call("_on_player_hit", _player.global_position + Vector2(14, 0))
		"guardian", "fall":
			await _guardian()
		"late":
			# A built-up hero in a full crowd: what twenty minutes in looks like.
			for _i in 6:
				_arena.call("debug_upgrade_disc")
				_arena.call("debug_upgrade_full_moon")
				_arena.call("debug_upgrade_moon_dance")
			_arena.call("debug_boost_damage")
			for band in 3:
				_ring(11, 66.0 + 44.0 * float(band), 30.0)
			await _frames(80)
		_:
			_ring(10, 72.0)
			await _frames(57)
	await _film()
	get_tree().quit(0)


func _guardian() -> void:
	_arena.call("_summon_guardian")
	await _frames(80)
	var guardian: Node2D = _arena.get("_guardian") as Node2D
	guardian.position = _player.position + Vector2(74, -8)
	if _scene == "fall":
		await _frames(20)
		guardian.call("debug_slay")
		return
	guardian.call("_start_guardian_move", 3, 1.6)
	guardian.set("_break_filled", 1e9)
	# A streak carried into the fight, so the picture shows both gauges at once.
	_arena.set("_combo", 21)
	_arena.set("_novas_in_streak", 1)
	_arena.call("_heat_up")


func _ring(many: int, reach: float, tough: float = 1.0) -> void:
	for index in many:
		var angle: float = TAU * float(index) / float(many) + 0.3
		_put(Vector2.from_angle(angle) * (reach + 9.0 * float(index % 3)),
			KINDS[index % KINDS.size()], tough, false)


func _put(at: Vector2, kind: String, tough: float, elite: bool) -> void:
	var spirit: Node2D = _arena.call("_summon", _player.global_position + at,
		"res://resources/%s.tres" % kind, tough, elite) as Node2D
	spirit.set("elite", elite)


func _film() -> void:
	for shot in _count:
		await _frames(_every)
		# Drawn by force: with the display asleep the window never draws itself, and waiting for
		# it would wait for ever.
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png(
			"%s/%s_%02d.png" % [_out, _tag, shot])
	print("filmed ", _tag)


func _frames(many: int) -> void:
	for _i in many:
		var panel: Control = _arena.get("_relic") as Control
		if panel != null and panel.visible:
			panel.visible = false
		_arena.set("_owed", 0)
		get_tree().paused = false
		await get_tree().process_frame
