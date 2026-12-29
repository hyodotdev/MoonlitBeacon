extends Node

## Photograph everything that tells a player where to go and what to pick up: the map held up on the
## first night, the small map with a beacon, two gates and a guardian to go to, embers on the ground and
## on their way into the pot, and a gift that opens in the frame the last one was taken.
##
##     node scripts/godot-run.mjs --windowed res://tools/shot_way.tscn --fixed-fps 60 -- out=/path locale=en

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")

var _out: String = "res://../../builds/shots/way"
var _locale: String = "ko"
var _arena: Node2D = null


func _ready() -> void:
	if not OS.has_environment("MOONLIT" + "_VAULT" + "_TEST" + "_ROOT"):
		push_error("run me through godot-run.mjs")
		get_tree().quit(2)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
		elif arg.begins_with("locale="):
			_locale = arg.trim_prefix("locale=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	TranslationServer.set_locale(_locale)
	_arena = ARENA.instantiate() as Node2D
	add_child(_arena)
	await _wait(0.5)
	Journey.armed = true
	await _wait(1.1)
	for step in 3:
		await _shot("guide_%d" % step)
		await _wait(0.27)
	var guide: MapGuide = _arena.get("_map_guide") as MapGuide
	if guide != null:
		await _wait(0.4)
		guide.put_away()
		await _wait(0.3)
		await _shot("guide_leaving")
	Journey.armed = false
	await _wait(0.6)
	for step in 4:
		await _shot("beacon_%d" % step)
		await _wait(0.2)
	await _embers()
	await _gifts()
	await _fork()
	_arena.call("debug_stage_guardian")
	await _wait(1.6)
	for step in 2:
		await _shot("guardian_%d" % step)
		await _wait(0.4)
	print("shot the way")
	get_tree().quit()


func _embers() -> void:
	var hero: Node2D = _arena.get_node("Player") as Node2D
	_arena.set("_ember_help_shown", true)
	for at: Vector2 in [Vector2(-90, -20), Vector2(-60, 34), Vector2(64, -34), Vector2(96, 16), Vector2(50, 44)]:
		_arena.call("_drop_moon_ember", hero.position + at, at.x == 96.0)
	await _wait(1.0)
	await _shot("ember_lying")
	for ember: Node2D in get_tree().get_nodes_in_group("moon_embers"):
		ember.set("_floating_position", hero.position + Vector2(8.0, 0.0))
	await _wait(0.2)
	for step in 3:
		await _shot("ember_taken_%d" % step)
		await _wait(0.1)


func _gifts() -> void:
	var gifts: Control = _arena.get("_relic") as Control
	gifts.call("open")
	await _wait(0.6)
	await _shot("gift_first")
	gifts.set("_choice_armed", true)
	gifts.call("_on_card_pressed", 0)
	gifts.call("open")
	await _wait(0.6)
	await _shot("gift_same_frame")
	gifts.set("_choice_armed", true)
	gifts.call("_on_card_pressed", 0)
	await _wait(0.4)


func _fork() -> void:
	_arena.set("_forks_enabled", true)
	_arena.set("_run_seed", 4_242_001)
	_arena.set("_cycle", 4)
	_arena.call("debug_light_next_beacon")
	await _wait(1.6)
	_arena.set("_owed", 0)
	for step in 2:
		await _shot("fork_%d" % step)
		await _wait(0.4)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, tag])
