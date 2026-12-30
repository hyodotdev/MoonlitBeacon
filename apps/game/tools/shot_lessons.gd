extends Node

## Every lesson on its slip, over a real night, and the pages of the book: one PNG each.
##
##     node scripts/godot-run.mjs --windowed res://tools/shot_lessons.tscn -- out=<absolute folder> locale=ko wide=808
##
## `only=<key>,<key>` for some of them. What is lit is a stand-in where the real thing is not there.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")

var _out: String = ""
var _locale: String = "ko"
var _wide: int = 808
var _only: PackedStringArray = PackedStringArray()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for raw in OS.get_cmdline_user_args():
		var parts: PackedStringArray = raw.split("=", true, 1)
		if parts.size() != 2:
			continue
		match parts[0]:
			"out": _out = parts[1]
			"locale": _locale = parts[1]
			"wide": _wide = int(parts[1])
			"only": _only = parts[1].split(",")
	get_window().size = Vector2i(_wide, 360) * 2
	TranslationServer.set_locale(_locale)
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var arena := ARENA.instantiate() as Node2D
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(arena)
	await get_tree().create_timer(3.0).timeout
	arena.call("debug_shield")
	arena.call("_charge_finisher", Finisher.full_at(1) * 0.6)
	var player := arena.get("_player") as Node2D
	arena.call("_summon", player.position + Vector2(90, -20), "res://resources/stalker.tres", 5000.0)
	await get_tree().create_timer(1.6).timeout
	get_tree().paused = true
	(arena.get_node("Ui/ArenaTools") as Control).hide()
	(arena.get_node("Ui/FrameMeter") as Control).hide()
	for key: String in Lessons.ORDER:
		if not _only.is_empty() and key not in _only:
			continue
		var spots: Array[Rect2] = []
		spots.assign(arena.call("_lesson_spots", key))
		if spots.is_empty():
			spots = [Rect2(player.get_global_transform_with_canvas().origin + Vector2(80, -70), Vector2(50, 60))]
		var card := LessonCard.new()
		(arena.get("_dialogue") as Node).add_sibling(card)
		var hero := arena.call("_hero_for_run") as Hero
		var guard: String = StageShots.GUARDS[hero.attack_profile]
		card.open(key, spots, guard, StageShots.GUARD_TONES.get(guard, hero.projectile_primary))
		await get_tree().create_timer(0.75, true).timeout
		_save("%02d_%s" % [Lessons.ORDER.find(key), key])
		card.free()
	if _only.is_empty():
		var book := LessonBook.new()
		(arena.get("_dialogue") as Node).add_sibling(book)
		for page in LessonBook.pages():
			await get_tree().create_timer(0.2, true).timeout
			_save("book_%d" % (page + 1))
			book.turn(1)
		book.free()
		get_tree().paused = false
		(arena.get("_pause") as Node).call("request_pause")
		await get_tree().create_timer(0.6, true).timeout
		_save("pause")
	get_tree().quit()


func _save(what: String) -> void:
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_out, _locale, what])
