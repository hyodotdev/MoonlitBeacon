extends Node

## Capture a night's conversation at the real resolution (808×360), line by line. For inspection.
##
## Dialogue, layout and faces have to be fixable without playing thirty nights just to see how a
## line looks. Output lands under builds/shots, so it is not committed.
##
##     node scripts/godot-run.mjs --windowed --timeout 60 res://tools/shot_dialogue.tscn -- night=8 slot=end hero=warden locale=ko out=DIR

const DIALOGUE: PackedScene = preload("res://scenes/ui/dialogue_scene.tscn")


func _ready() -> void:
	var args: Dictionary = {"night": "1", "slot": "end", "hero": "warden", "locale": "ko",
		"out": ProjectSettings.globalize_path("res://../../builds/shots")}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	# Headless defaults to en. Inspection should use the Korean players actually read.
	TranslationServer.set_locale(args["locale"])
	get_window().size = Vector2i(808, 360)
	get_window().content_scale_size = Vector2i(808, 360)
	DirAccess.make_dir_recursive_absolute(args["out"])
	var rows: Array[Dictionary] = []
	for row in StoryNights.rows(int(args["night"]), args["slot"], args["hero"]):
		if not row.has("card"):
			rows.append(row)
	var scene: Control = DIALOGUE.instantiate() as Control
	add_child(scene)
	scene.play_rows(rows)
	for index in rows.size():
		# Look at the fully typed state, once the face has finished moving.
		scene.call("_advance")
		for _wait in 45:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(
			"%s/dialogue_%s_%s_%d.png" % [args["out"], args["night"], args["slot"], index + 1])
		scene.call("_advance")
	get_tree().quit(0)
