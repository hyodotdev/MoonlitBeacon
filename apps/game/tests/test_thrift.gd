extends Node

## The battery: how often the game draws, how fine, and when the screen may go dark.
##
##     node scripts/godot-run.mjs --timeout 60 res://tests/test_thrift.tscn

const THRIFT: Script = preload("res://scripts/gameplay/thrift.gd")
const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")

var _checked: int = 0
var _failed: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for screen: Array in [[60.0, 0], [59.94, 0], [120.0, 60], [90.0, 60], [144.0, 72], [165.0, 55], [240.0, 60], [-1.0, 0]]:
		_expect(THRIFT.rate_for(screen[0], false) == screen[1],
			"a screen of %s is drawn %d times, not %d" % [screen[0], screen[1], THRIFT.rate_for(screen[0], false)])
		_expect(THRIFT.rate_for(screen[0], true) == 30, "and rests at 30")
	_expect(not THRIFT.is_resting(true, false, 9999.0), "a fight never rests, however still the thumb")
	_expect(not THRIFT.is_resting(true, true, 1.0) and THRIFT.is_resting(true, true, 3.0), "a stopped fight rests once its menu is open")
	_expect(not THRIFT.is_resting(false, false, 10.0) and THRIFT.is_resting(false, false, 20.0), "the title rests when it is left alone")
	_expect(is_equal_approx(THRIFT.scale_for(Vector2(2424, 1080)), 1.0), "a phone of 1080 lines shows all of them")
	_expect(is_equal_approx(THRIFT.scale_for(Vector2(3120, 1440)), 0.75), "one of 1440 draws the 3D at 1080")
	_expect(is_equal_approx(THRIFT.scale_for(Vector2(808, 360)), 1.0) and THRIFT.scale_for(Vector2.ZERO) <= 1.0, "never finer than the screen")
	_expect(not Thrift.fighting, "no fight yet")
	var arena := ARENA.instantiate() as Node2D
	add_child(arena)
	await get_tree().process_frame
	_expect(Thrift.fighting, "the arena is a fight")
	var lights := arena.find_children("*", "RoomLights", true, false)
	for light: Node in lights:
		_expect((light as CanvasItem).is_visible_in_tree() or not light.is_processing(), "light nobody sees is not worked out")
	_expect(not lights.is_empty(), "there is light to check")
	arena.queue_free()
	await get_tree().process_frame
	_expect(not Thrift.fighting, "and over when it is left")
	print("thrift: %d checks, %d failed" % [_checked, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _expect(passed: bool, what: String) -> void:
	_checked += 1
	if passed:
		return
	_failed += 1
	push_error("thrift: " + what)
