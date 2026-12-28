extends Node

## The small map in the corner: it names what is left to do, it lies clear of what else is up
## there, and nothing on it falls over its edge.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")

var _failed: int = 0
var _checked: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var arena: Node2D = ARENA.instantiate() as Node2D
	add_child(arena)
	for _i in 6:
		await get_tree().process_frame
	var hud: Control = arena.get("_hud")
	var map: Minimap = hud.get("minimap")
	var room: Room = arena.get("_room")

	var paint: ShaderMaterial = (map.get("_ground") as ColorRect).material
	_expect(paint.get_shader_parameter("road_mask") == room.floor_paint().get_shader_parameter("road_mask"),
		"the map shows the roads of this place")

	arena.call("_draw_up_map")
	var beacons: Array = arena.get("_beacons")
	var shown: int = 0
	for beacon: Node2D in beacons:
		shown += int(beacon.visible)
	_expect(_count(map, BeaconCompass.Mark.BEACON) == shown, "every beacon of the place is on it")
	_expect(_wanted(map).size() == 1, "one beacon calls")
	_expect(_wanted(map)[0]["at"] == (arena.call("_nearest_dark_beacon") as Node2D).position,
		"it is the nearest one that is dark")

	var gate: Node2D = arena.get("_gate")
	arena.set("_escape_active", true)
	arena.call("_draw_up_map")
	_expect(_wanted(map).size() == 1 and _wanted(map)[0]["at"] == gate.position,
		"once the road is open the gate calls, and no beacon")
	arena.set("_escape_active", false)

	var guardian := Node2D.new()
	guardian.position = Vector2(700, 500)
	var before: Variant = arena.get("_guardian")
	arena.set("_guardian", guardian)
	arena.call("_draw_up_map")
	_expect(_wanted(map).size() == 1 and _wanted(map)[0]["sign"] == BeaconCompass.Mark.GUARDIAN,
		"in the guardian's fight only the guardian calls")
	arena.set("_guardian", before)
	guardian.free()

	var inside := Rect2(Vector2.ZERO, map.size)
	for corner: Vector2 in [Vector2.ZERO, Room.MAP, Vector2(-300, 90), Vector2(4000, 4000)]:
		_expect(inside.grow(-4.0).has_point(map.spot(corner)), "%s stays on the map" % corner)

	for wide: Vector2 in [Vector2(808, 360), Vector2(808, 606), Vector2(960, 360)]:
		hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
		hud.size = wide
		await get_tree().process_frame
		var own: Rect2 = Rect2(map.position, map.size)
		_expect(Rect2(Vector2.ZERO, wide).encloses(own), "on the screen at %s" % wide)
		_expect(not own.intersects((hud.get_node("RightPanel") as Control).get_rect()),
			"below the panel at %s" % wide)
		_expect(not own.intersects((hud.get_node("Boss") as Control).get_rect()),
			"beside the guardian's bar at %s" % wide)
		_expect(own.end.y < wide.y - 102.0, "above the dash button at %s" % wide)
	_expect(map.mouse_filter == Control.MOUSE_FILTER_IGNORE, "a thumb on it still steers")
	await _test_foot(hud)

	arena.queue_free()
	await get_tree().process_frame
	print("minimap: %d checks, %d failed" % [_checked, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _count(map: Minimap, sign_of: int) -> int:
	return map.marks.filter(func(mark: Dictionary) -> bool: return mark["sign"] == sign_of).size()


func _wanted(map: Minimap) -> Array:
	return map.marks.filter(func(mark: Dictionary) -> bool: return mark.get("wanted", false))


func _expect(ok: bool, what: String) -> void:
	_checked += 1
	if not ok:
		_failed += 1
		push_error("minimap: " + what)


## Whatever the foot of the map has to say, in any language, it says on the paper.
func _test_foot(hud: Control) -> void:
	var spoken: String = TranslationServer.get_locale()
	var row: Control = hud.get_node("RightPanel/Row")
	var paper: Control = null
	for child: Node in hud.get_children():
		if child is MapSheet:
			paper = child
	for locale: String in ["ko", "en", "ja", "zh_CN", "zh_TW"]:
		TranslationServer.set_locale(locale)
		for cycle: int in [1, 3, 24]:
			for seconds: float in [62.0, 754.0]:
				hud.call("set_cycle", cycle)
				hud.call("set_kills", 128)
				hud.call("set_survived", seconds)
				hud.call("set_beacons", 1, 3)
				await get_tree().process_frame
				await get_tree().process_frame
				var first: Control = row.get_node("BeaconIcons/B0")
				var last: Control = row.get_node("Time")
				var from: float = first.get_global_rect().position.x
				var to: float = last.get_global_rect().end.x
				_expect(from >= paper.get_global_rect().position.x + 3.0 and to <= paper.get_global_rect().end.x - 3.0,
					"the foot stays on the paper, %s round %d at %d s: %.0f to %.0f on %s" % [
						locale, cycle, int(seconds), from, to, paper.get_global_rect()])
	TranslationServer.set_locale(spoken)
