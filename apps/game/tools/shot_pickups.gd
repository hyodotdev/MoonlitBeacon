extends Node

## The boxes that decide a pick-up, laid over what is drawn: every hero, and a flame, a golden flame,
## a star and dew just out of touch on each side.
##
##     node scripts/godot-run.mjs --windowed res://tools/shot_pickups.tscn -- out=/folder

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const ITEMS: Array[String] = ["moon_ember", "moon_ember", "missile_core", "moon_dew"]

var _out: String = "user://"
var _boxes: Array = []


func _ready() -> void:
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			_out = word.trim_prefix("out=")
	_run.call_deferred()


func _run() -> void:
	for hero: String in Vault.HEROES:
		Vault.opened.assign(Vault.HEROES)
		Vault.chosen = hero
		var arena: Node2D = ARENA.instantiate()
		add_child(arena)
		await _wait(1.0)
		arena.set("_spawn_timer", 9999.0)
		var player := arena.get("_player") as Node2D
		var feet: Vector2 = player.global_position
		_boxes = [Rect2(feet + PickupMagnet.BODY.position, PickupMagnet.BODY.size)]
		var body: Rect2 = PickupMagnet.BODY
		for index in 4:
			var item: Node2D = load("res://scenes/items/%s.tscn" % ITEMS[index]).instantiate()
			if index == 1:
				item.set("elite", true)
			var drawn: Rect2 = item.get("DRAWN") if index > 1 else MoonEmber.DRAWN
			if index == 1:
				drawn = Rect2(drawn.position * 1.3, drawn.size * 1.3)
			var at: Vector2 = [Vector2(body.position.x - drawn.end.x - 1.0, -14.0), Vector2(body.end.x - drawn.position.x + 1.0, -14.0),
				Vector2(0.0, body.position.y - drawn.end.y - 1.0), Vector2(0.0, body.end.y - drawn.position.y + 1.0)][index]
			item.position = feet + at
			arena.add_child(item)
			item.set_physics_process(false)
			if index == 3:
				(item.get("_pop_tween") as Tween).kill()
			_boxes.append(Rect2(item.position + drawn.position, drawn.size))
		var over := Node2D.new()
		over.z_index = 100
		over.draw.connect(func() -> void:
			for box: Rect2 in _boxes:
				over.draw_rect(box, Color.YELLOW, false, 0.6))
		arena.add_child(over)
		await _wait(0.5)
		await RenderingServer.frame_post_draw
		var middle: Vector2 = get_viewport().get_canvas_transform() * feet
		var grain: float = get_viewport().get_screen_transform().get_scale().x
		get_viewport().get_texture().get_image().get_region(Rect2i(Vector2i(middle * grain) - Vector2i(190, 290), Vector2i(380, 420))).save_png(
			_out.path_join("pickup_%s.png" % hero.get_file().get_basename()))
		arena.queue_free()
		await _wait(0.2)
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
