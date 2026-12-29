extends Node

## The camera stops at the edge of the map, so the hero can walk under what lies in a corner of the
## screen. It lets them through and is back at once when they leave.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")

var _failed: int = 0
var _checked: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var arena := ARENA.instantiate() as Node2D
	add_child(arena)
	for _i in 5:
		await get_tree().process_frame
	arena.set_process(false)
	arena.set_physics_process(false)
	var hud := arena.get("_hud") as Control
	var finisher := arena.get("_finisher_button") as Control
	var dash := arena.get("_dash_button") as Control
	var buttons: Array[Control] = [finisher, dash]
	var sheet := hud.get("_sheet") as Control
	var map := hud.get("minimap") as Control
	var tag := hud.get("hero_tag") as Control
	var middle := Rect2(hud.size * 0.5 - Vector2(20, 60), Vector2(40, 66))
	hud.call("make_way", middle, 9.0, buttons)
	_expect(sheet.modulate.a == 1.0 and float(map.get("thin")) == 1.0 and tag.modulate.a == 1.0, "nothing is in the way in the middle")
	hud.call("make_way", Rect2(sheet.get_global_rect().get_center(), Vector2(40, 66)), 9.0, buttons)
	_expect(sheet.modulate.a < 0.4 and float(map.get("thin")) < 0.4, "the map lets a hero through")
	_expect(map.modulate.a == 1.0, "but what blinks on it stays: nothing else says where to go")
	_expect(tag.modulate.a == 1.0 and finisher.self_modulate.a == 1.0, "and only the map")
	hud.call("make_way", Rect2(finisher.get_global_rect().get_center(), Vector2(40, 66)), 9.0, buttons)
	_expect(finisher.self_modulate.a < 0.4 and sheet.modulate.a == 1.0, "so do the buttons, and the map is back")
	hud.call("make_way", Rect2(tag.get_global_rect().get_center(), Vector2(40, 66)), 9.0, buttons)
	_expect(tag.modulate.a < 0.4 and finisher.self_modulate.a == 1.0, "and the hero's own corner")
	var seen: Rect2 = arena.call("_hero_seen")
	var player := arena.get("_player") as Node2D
	_expect(seen.has_point(get_viewport().get_canvas_transform() * player.global_position), "the hero is where they are drawn")
	print("corner way: %d checks, %d failed" % [_checked, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _expect(passed: bool, what: String) -> void:
	_checked += 1
	if passed:
		return
	_failed += 1
	push_error("corner way: " + what)
