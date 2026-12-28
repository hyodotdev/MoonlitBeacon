extends Node

## Film the moments combat is judged by, frame by frame, in the real arena.
##
##     node scripts/godot-run.mjs --windowed res://tools/shot_impact.tscn --fixed-fps 60 -- \
##         hero=warden scene=crowd out=/path/to/folder
##
## Scenes: crowd (a ring of ordinary spirits walks in), elite, heavy (one full moon / shell),
## guardian (its rest, its break and its fall), nova, moonstep, volley, late, awake (the awakening's
## circles), or relic:<name>x<how many> for one relic at work. `every` is how many frames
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
		_tag = "%s_%s" % [_scene.replace(":", "-"), _hero]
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
		"volley":
			# Eight seekers let go at spirits too far for the hand weapon.
			_ring(8, 150.0, 30.0)
			await _frames(6)
			var seekers: Node2D = (load("res://scenes/actors/moon_missile.tscn")
				as PackedScene).instantiate() as Node2D
			seekers.set("upgrade_rank", 4)
			_arena.call("_configure_hero_projectile", seekers)
			seekers.call("set_candidates", _arena.get("_spirits"), 0)
			_arena.add_child(seekers)
			seekers.global_position = _player.global_position + Vector2(0, -8)
			var marks: Array[Node2D] = []
			marks.assign(_arena.get("_spirits"))
			var shares: Array[int] = [4, 4, 4, 4, 4, 4, 4, 4]
			seekers.call("launch_volley", marks, 8, shares)
		"awake":
			_arena.call("debug_awaken")
			_ring(6, 90.0, 20.0)
			await _frames(40)
		_:
			if _scene.begins_with("relic:"):
				_hold(_scene.trim_prefix("relic:"))
			_ring(10, 72.0, 20.0 if _scene.begins_with("relic:") else 1.0)
			await _frames(57)
			# Whatever waits for its moment goes off as the filming starts.
			var skills: Node2D = _arena.get("_skills") as Node2D
			if skills != null:
				skills.set("_bell_wait", 0.02)
				skills.set("_comet_wait", 0.02)
				for pop: String in ["thorn", "burst"]:
					if _scene.contains(pop):
						skills.set("_%s_at" % pop, _player.global_position)
						skills.set("_%s_pop" % pop, 1.0)
				skills.queue_redraw()
	await _film()
	get_tree().quit(0)


## Hold one relic as if it had been picked: `moon_ringx3` is three of the ring.
func _hold(text: String) -> void:
	var parts: PackedStringArray = text.rsplit("x", true, 1)
	var many: int = int(parts[1]) if parts.size() > 1 and parts[1].is_valid_int() else 1
	var path: String = "res://resources/relics/%s.tres" % (parts[0] if many > 0 else text)
	var relic: Relic = (load(path) as Relic).duplicate()
	relic.set_meta("path", path)
	for _i in many:
		_arena.call("_on_relic_picked", relic)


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
