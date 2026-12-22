extends SceneTree
## The painted view behind the title fills every screen shape, and the hearth stands on the
## paved spot painted for it.

const FOREST: PackedScene = preload("res://scenes/gameplay/night_forest.tscn")
const VIEWS: Array[Vector2] = [
	Vector2(808, 360), Vector2(840, 360), Vector2(780, 360),
	Vector2(808, 455), Vector2(808, 538), Vector2(808, 606)]
## The paved spot in the picture, in its own pixels.
const PAVED: Vector2 = Vector2(735, 770)

var _checked: int = 0
var _failed: int = 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var forest: Node2D = FOREST.instantiate() as Node2D
	root.add_child(forest)
	var ground: Sprite2D = forest.get_node("Ground") as Sprite2D
	var picture := Rect2(ground.position, ground.texture.get_size() * ground.scale)
	_expect(not ground.centered, "the picture starts at its corner")
	_expect(picture.size.is_equal_approx(Screen.TITLE_VIEW) or (
			picture.size - Screen.TITLE_VIEW).abs() < Vector2.ONE,
		"the picture is the size the title counts on %s" % picture.size)
	for view in VIEWS:
		var shown: Rect2 = Screen.title_frame(view) * picture
		_expect(shown.grow(0.5).encloses(Rect2(Vector2.ZERO, view)),
			"%s has no bare edge %s" % [view, shown])
		_expect(absf(shown.end.y - view.y) < 1.0, "%s keeps the hilltop at the foot" % view)
	var paved: Vector2 = ground.position + PAVED * ground.scale
	# The menu needs autoloads a bare script run lacks, so its constant is read, not compiled.
	var found: RegExMatch = RegEx.create_from_string(
		"BEACON_POSITION: Vector2 = Vector2\\((\\d+), (\\d+)\\)").search(
			FileAccess.get_file_as_string("res://scripts/ui/title_menu.gd"))
	_expect(found != null, "the menu says where its hearth stands")
	var hearth := Vector2(float(found.get_string(1)), float(found.get_string(2)))
	_expect(hearth.distance_to(paved) < 8.0, "the hearth stands on the paved spot %s" % paved)
	_expect(forest.find_children("*", "Node", true, false).size() < 60, "the view stays light")
	forest.queue_free()
	await process_frame
	if _failed > 0:
		printerr("title-view test failed — ", _failed, "/", _checked, " case(s)")
		quit(1)
		return
	print("title-view test passed — ", _checked, " case(s)")
	quit(0)


func _expect(condition: bool, label: String) -> void:
	_checked += 1
	if condition:
		return
	_failed += 1
	printerr("  FAIL ", label)
