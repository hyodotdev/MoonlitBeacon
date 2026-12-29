extends Node

## What a night costs the graphics chip of a phone, which is most of what the battery pays for.
##
##     node scripts/godot-run.mjs --timeout 60 res://tests/test_night_cost.tscn
##
## Measured on an iPhone 13 mini: the floor alone was two fifths of the chip's work, because it asked
## seventeen pictures for every pixel, and a copy of the whole screen came on top of it.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const FLOOR: String = "res://shaders/stage/ground.gdshader"
const GRADED: Array[String] = ["ground", "figure", "figure_hero", "grown", "shot", "soft"]

var _checked: int = 0
var _failed: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_floor()
	for file: String in GRADED:
		_expect(FileAccess.get_file_as_string("res://shaders/stage/%s.gdshader" % file).contains("graded("),
			"%s wears the colour of the night itself" % file)
	await _test_arena()
	print("night cost: %d checks, %d failed" % [_checked, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


## Looks at a picture: how many every pixel of the floor takes, and how many there are at all.
func _test_floor() -> void:
	var always: int = 0
	var all: int = 0
	var deep: int = 0
	var inside: bool = false
	for line: String in FileAccess.get_file_as_string(FLOOR).split("\n"):
		line = line.get_slice("//", 0)
		if line.begins_with("void fragment"):
			inside = true
		if not inside:
			continue
		var looks: int = line.count("texture(") + line.count("textureLod(")
		all += looks
		if deep == 1:
			always += looks
		deep += line.count("{") - line.count("}")
	_expect(always > 0 and always <= 3, "every pixel of the floor looks at 3 pictures at most, not %d" % always)
	_expect(all <= 9, "the floor has 9 looks at most, not %d" % all)


func _test_arena() -> void:
	var arena := ARENA.instantiate() as Node2D
	add_child(arena)
	for _i in 30:
		await get_tree().process_frame
		# Nothing is drawn without a window, and what is drawn once waits for that.
		RenderingServer.frame_post_draw.emit()
	var stage := arena.get("_stage") as StageView
	_expect(stage != null, "a night has its 3D view")
	for node: Node in _all_of(arena):
		var item := node as CanvasItem
		if item != null and item.material is ShaderMaterial:
			_expect(not (item.material as ShaderMaterial).shader.code.contains("hint_screen_texture"),
				"%s does not copy the screen" % arena.get_path_to(node))
		_expect(not node is BackBufferCopy, "%s does not copy the screen" % arena.get_path_to(node))
	var busy: Array[String] = []
	for view: Node in stage.find_children("*", "SubViewport", true, false):
		if (view as SubViewport).render_target_update_mode != SubViewport.UPDATE_DISABLED:
			busy.append(str(view.name))
	_expect(busy.size() == 1 and busy[0].begins_with("Floor"), "only the marks on the floor are drawn anew, not %s" % [busy])
	_expect(stage.find_children("*", "StageShade", true, false).is_empty(), "the picture of the shadows is let go")
	var plans: Array[Node] = stage.find_children("*", "StagePlan", true, false)
	_expect(plans.size() == 1 and plans[0].get_child_count() == 0, "the plan is drawn and lets go of what it was drawn from")
	_expect(_grade() == 1.0, "the night wears its colour")
	arena.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(_grade() == 0.0, "and the title does not")


func _grade() -> float:
	return StageLight.graded


func _all_of(node: Node) -> Array[Node]:
	return node.find_children("*", "", true, false)


func _expect(passed: bool, what: String) -> void:
	_checked += 1
	if not passed:
		_failed += 1
		printerr("  FAIL: " + what)
