extends Node

## Photograph every detour in the real arena: waiting, at its turning point and spent.
##
##     node scripts/godot-run.mjs --windowed res://tools/shot_detours.tscn --fixed-fps 60 -- out=/path locale=en

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const NAMES: Array[String] = ["chest", "mimic", "table", "cart", "rabbit"]

var _out: String = "res://../../builds/shots/detours"
var _locale: String = "ko"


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
	var arena: Node2D = ARENA.instantiate() as Node2D
	add_child(arena)
	await _wait(1.0)
	var player: Node2D = arena.get_node("Player") as Node2D
	var detour: Detour = arena.get("_detour") as Detour
	for kind in NAMES.size():
		get_tree().paused = false
		arena.set("_invulnerable", 60.0)
		arena.set("_health", 3)
		arena.call("_set_health", 3)
		arena.get("_relic").visible = false
		detour.stand(kind as Detour.Kind, player.position + Vector2(74.0, -10.0), player)
		await _wait(0.4)
		await _shot("%s_0" % NAMES[kind])
		player.position = detour.position + Vector2(-30.0, 6.0)
		await _wait(0.75 if kind < 2 else 0.6)
		await _shot("%s_1" % NAMES[kind])
		await _wait(0.9)
		await _shot("%s_2" % NAMES[kind])
		await _wait(1.0)
		await _shot("%s_3" % NAMES[kind])
	print("shot detours")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, tag])
