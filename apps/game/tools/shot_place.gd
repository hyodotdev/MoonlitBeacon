extends Node

## Leave a run in the middle and photograph what comes back, with the hero screen beside it.
##
##     node scripts/godot-run.mjs --windowed res://tools/shot_place.tscn -- out=/folder

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const SHRINE: PackedScene = preload("res://scenes/ui/shrine_panel.tscn")

var _out: String = "user://"


func _ready() -> void:
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			_out = word.trim_prefix("out=")
	TranslationServer.set_locale("ko")
	Journey.path = "user://shot_place.json"
	Journey.backup_path = "user://shot_place.json.bak"
	_run.call_deferred()


func _run() -> void:
	Vault.experience = {Vault.HEROES[0]: 2900, Vault.HEROES[1]: 400}
	Vault.opened.assign([Vault.HEROES[1]])
	Journey.begin_fresh()
	RunEntry.mark_from_title()
	var arena: Node2D = await _open()
	await _wait(6.0)
	arena.set("_survived", 700.0)
	arena.set("_level", 30)
	arena.call("_set_health", 3)
	var panel := arena.get_node("Ui/Relic") as Control
	for relic: String in ["sharp_moon", "twin_arrow", "moon_ring", "winter_bell"]:
		arena.call("_on_relic_picked", panel.call("take_named", "res://resources/relics/%s.tres" % relic), false)
	await _wait(1.0)
	await _shot("1_before")
	arena.notification(NOTIFICATION_APPLICATION_PAUSED)
	arena.queue_free()
	await get_tree().process_frame
	get_tree().paused = false
	Journey.begin_resume()
	RunEntry.mark_from_title()
	arena = await _open()
	await _wait(1.2)
	await _shot("2_after")
	Vault.experience[Vault.HEROES[0]] = 900 + 1050 + 1200 - 2
	arena.call("_learn", 3.0)
	for index in 5:
		await _wait(0.4)
		print("line ", index, " ", arena.get("_hud").get("_banner").modulate, " ", arena.get("_hud").get("_banner").text, " scale ", Engine.time_scale)
		await _shot("3_level_up%d" % index)
	arena.queue_free()
	get_tree().paused = false
	var layer := CanvasLayer.new()
	add_child(layer)
	var shrine: Control = SHRINE.instantiate()
	layer.add_child(shrine)
	shrine.call("open")
	await _wait(1.0)
	await _shot("4_heroes")
	get_tree().quit()


func _open() -> Node2D:
	var arena: Node2D = ARENA.instantiate()
	add_child(arena)
	await _wait(0.5)
	return arena


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(title + ".png"))
