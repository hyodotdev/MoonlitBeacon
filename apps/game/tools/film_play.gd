extends "res://tools/play_bot.gd"

## Film the bot's night in the shape of a tablet, the tallest picture the game has, for short vertical clips.
##
## A film has the size of `window_width_override` and `window_height_override` in `project.godot`, whatever
## `--resolution` says. So film in a copy of the project with those two set, never here:
##
##     node scripts/godot-run.mjs --windowed --timeout 300 --fixed-fps 60 --write-movie /path/a.avi \
##         --quit-after 3600 res://tools/film_play.tscn -- runs=1 seed=5 said=1 size=2560x1920 lang=ko
##
## `size` is the same size again. `hud=0` leaves out everything but the night. The rest is `play_bot`'s. The clips are
## cut to 9:16 around the hero, who stands in the middle. In `tools/`, so never exported.

var _hud_shown: bool = true


func _ready() -> void:
	super()
	for raw in OS.get_cmdline_user_args():
		if raw.begins_with("size="):
			var bits: PackedStringArray = raw.trim_prefix("size=").split("x")
			get_window().borderless = true
			get_window().size = Vector2i(int(bits[0]), int(bits[1]))
		elif raw.begins_with("lang="):
			TranslationServer.set_locale(raw.trim_prefix("lang="))
		elif raw == "hud=0":
			_hud_shown = false


func _process(delta: float) -> void:
	super(delta)
	if not _hud_shown and _arena != null and is_instance_valid(_arena):
		(_arena.get_node("Ui") as CanvasLayer).visible = false
	keep_drawing(get_window())


## macOS stops drawing a window that lies behind another one, and the film then repeats its last picture.
static func keep_drawing(window: Window) -> void:
	if not window.can_draw():
		RenderingServer.force_draw(false)
