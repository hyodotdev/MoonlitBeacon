extends Node

## Photograph or film the 3D view of a real night.
##
##     node scripts/godot-run.mjs --windowed res://tools/shot_stage.tscn --fixed-fps 60 -- \
##         hero=warden place=forest crowd=14 out=/path tag=look at=120 every=20 count=3
##
## `place` is one of the six, `crowd` how many spirits walk in, `guardian=1` calls its guardian,
## `walk=1` lets the hero stroll, `near=<piece>` starts beside a piece of the room, `beacon=1` or
## `gate=1` beside a lit beacon or an open gate. `hits=1` draws what a shot can hit over the picture,
## `rain=1` throws one of everything the night can throw, `solo=0..3` has a spirit play that tune and `answer=120`
## sends the bullets back at that frame. `finish=60` throws a full finisher at that frame, `toss=1` has things thrown. `high=1212` makes
## the window taller, as on a tablet, `save=9` saves up nine pieces and lets them go out quickly, and `png=1` saves without loss. `chest=0..4` lets a small
## chest turn up beside the hero, who opens it from frame 60 on; the number is what is in it (`Treasures.Inside`), 5 is the big
## moon chest and 6 the false one, whose first look is on frame 60. `hud=0` leaves only the night. Lives in `tools/`, so it is never exported.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const PLACES: Array[String] = ["forest", "field", "camp", "frost", "marsh", "ruins"]
const KINDS: Array[String] = ["drifter", "wisp", "ember", "caster", "weaver", "stalker", "swarm"]

var _args: Dictionary = {
	"hero": "warden", "place": "forest", "crowd": "12", "out": "", "tag": "stage", "at": "100",
	"every": "20", "count": "1", "guardian": "0", "walk": "0", "near": "", "beacon": "0",
	"gate": "0", "tough": "6", "seed": "20261223", "wide": "1616", "elite": "0", "light": "0", "debug": "0", "fall": "0",
	"hits": "0", "rain": "0", "solo": "", "answer": "0", "guards": "0", "lang": "en",
	"hud": "1", "finish": "0", "toss": "0", "high": "0", "png": "0", "save": "0", "chest": "",
}
var _arena: Node2D = null
var _player: Node2D = null


func _ready() -> void:
	if not OS.has_environment("MOONLIT" + "_VAULT" + "_TEST" + "_ROOT"):
		push_error("run me through godot-run.mjs")
		get_tree().quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=", true, 1)
		if parts.size() == 2 and _args.has(parts[0]):
			_args[parts[0]] = parts[1]
	seed(int(_args["seed"]))
	var wide: int = int(_args["wide"])
	var high: int = int(_args["high"])
	# A window with a title bar is kept inside the screen; a tall picture is often higher than that.
	get_window().borderless = high > 0
	get_window().size = Vector2i(wide, high if high > 0 else wide * 360 / 808)
	get_window().content_scale_size = Vector2i(808, 360)
	DirAccess.make_dir_recursive_absolute(_args["out"])
	var request: FileAccess = FileAccess.open("user://test_hero.request", FileAccess.WRITE)
	request.store_string("res://resources/heroes/%s.tres" % _args["hero"])
	request.close()
	_run.call_deferred()


func _run() -> void:
	TranslationServer.set_locale(_args["lang"])
	_arena = ARENA.instantiate() as Node2D
	add_child(_arena)
	await _frames(4)
	_player = _arena.get("_player") as Node2D
	_arena.call("debug_shield")
	_arena.set("_spawn_timer", 9999.0)
	_arena.set("_raid_left", 9999.0)
	(_arena.get("_hud") as Node).call("set_banner_suppressed", true)
	for debug: String in ["Ui/ArenaTools", "Ui/FrameMeter"]:
		(_arena.get_node(debug) as CanvasItem).modulate.a = float(_args["debug"])
	(_arena.get_node("Ui") as CanvasLayer).visible = _args["hud"] == "1"
	var place: int = PLACES.find(_args["place"])
	if place > 0:
		var route: Array = _arena.get("_route")
		route[int(_arena.get("_zone_index"))] = place
		_arena.call("_change_world", false)
		_arena.call("_place_beacons")
	for spirit in (_arena.get("_spirits") as Array).duplicate():
		if is_instance_valid(spirit):
			spirit.queue_free()
	(_arena.get("_spirits") as Array).clear()
	for _i in int(_args["light"]):
		_arena.call("debug_light_next_beacon")
		await _frames(4)
	_stand()
	await _frames(90)
	_ring(int(_args["crowd"]))
	if _args["guardian"] == "1":
		_arena.call("_summon_guardian")
		await _frames(80)
		var guardian: Node2D = _arena.get("_guardian") as Node2D
		guardian.position = _player.position + Vector2(92, 6)
		guardian.reset_physics_interpolation()
		if _args["fall"] == "1":
			guardian.call("debug_slay")
	for more in int(_args["guards"]):
		_arena.call("debug_upgrade_moon_dance")
	if _args["hits"] == "1":
		_outline_bodies()
	var at: int = int(_args["at"])
	var every: int = int(_args["every"])
	var stroll: float = 0.0
	for frame in at + every * (int(_args["count"]) - 1) + 1:
		if _args["walk"] == "1":
			stroll += 1.0 / 60.0
			_player.call("set_move_input", Vector2.from_angle(stroll * 0.8) * 0.8)
		if _args["rain"] == "1" and frame % 50 == 20:
			_throw(frame / 50)
		if _args["solo"] != "" and frame > 10:
			for spirit: Node2D in _arena.get("_spirits"):
				if spirit.call("can_play"):
					spirit.position = _player.position + Vector2(130, -20)
					spirit.call("play_solo", int(_args["solo"]))
					_args["solo"] = ""
					break
		if _args["chest"] != "":
			_open_chest(frame, int(_args["chest"]))
		if frame == int(_args["answer"]) and frame > 0:
			_arena.call("_moonlit_return")
		if frame == maxi(int(_args["finish"]) - 40, 1) and int(_args["finish"]) > 0:
			_arena.call("_charge_finisher", 999.0)
		if int(_args["save"]) > 0 and frame % 24 == 10:
			(_arena.get("_finisher") as Finisher).filled = (float(_args["save"]) + 0.5) / float(Finisher.PIECES)
			_arena.call("_sync_finisher")
			(_arena.get("_ring") as MoonRing).set("_rest", 0.0)
		if frame == int(_args["finish"]) and frame > 0:
			_arena.call("_on_finisher_pressed")
		var boss: Node2D = _arena.get("_guardian") as Node2D
		if _args["toss"] == "1" and frame % 70 == 10 and is_instance_valid(boss):
			# As it throws on the sixth night, with what flies on from the landing.
			boss.set("guardian_cycle", 6)
			for side: float in [-1.0, 0.0, 1.0]:
				boss.call("_toss", (_player.position - boss.position).normalized().orthogonal() * 78.0 * side, "rocket")
		elif _args["toss"] == "1" and frame % 70 == 10:
			for spirit: Node2D in _arena.get("_spirits"):
				if spirit.call("can_play") and spirit.position.distance_to(_player.position) > 60.0:
					spirit.call("_toss", Vector2(30, 0), "burr" if frame % 140 == 10 else "rocket")
					break
		await get_tree().process_frame
		if frame >= at and (frame - at) % every == 0:
			# A window nobody can see is not drawn by itself.
			RenderingServer.force_draw(false)
			var path: String = "%s/%s_%03d" % [_args["out"], _args["tag"], (frame - at) / every]
			var picture: Image = get_viewport().get_texture().get_image()
			if _args["png"] == "1":
				picture.save_png(path + ".png")
			else:
				picture.save_jpg(path + ".jpg", 0.92)
	get_tree().quit(0)


## The ovals a shot is compared with, where they are seen.
func _outline_bodies() -> void:
	var over := Node2D.new()
	over.z_index = 100
	_arena.add_child(over)
	over.draw.connect(func() -> void:
		var up := Vector2(0.0, -Flight.HEIGHT)
		_oval(over, _player.global_position + up, Flight.HERO_REACH, Color.RED)
		_oval(over, _player.global_position + up, Flight.HERO_REACH + Flight.GRAZE, Color.ORANGE)
		for body: Node2D in _arena.get("_spirits"):
			if is_instance_valid(body):
				_oval(over, Impact.body_centre(body) + up, Impact.body_reach(body), Color.CYAN)
				_oval(over, body.global_position, body.call("touch_reach"), Color(1.0, 1.0, 0.3, 0.5)))
	get_tree().process_frame.connect(over.queue_redraw)


func _oval(on: Node2D, at: Vector2, reach: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for step in 33:
		points.append(at + Vector2.from_angle(TAU * float(step) / 32.0) * reach)
	on.draw_polyline(points, color, 1.0)


func _throw(turn: int) -> void:
	var field := _arena.get("_bullets") as BulletField
	for tint in BulletField.TINTS.size():
		var from: Vector2 = _player.position + Vector2(-150.0 + 75.0 * tint, -110.0)
		field.fan(from, PI * 0.5, 4, 0.9, 70.0, tint, 400.0)
	field.ring(_player.position + Vector2(130.0, 60.0), 14, float(turn), 60.0, 3, 300.0)
	field.send_missile(_player.position + Vector2(-170.0, 40.0), -0.4)
	field.send_missile(_player.position + Vector2(170.0, -30.0), PI + 0.4)


func _stand() -> void:
	var room: Room = _arena.get("_room") as Room
	var spot: Vector2 = _player.position
	if _args["beacon"] == "1":
		spot = (_arena.get("_beacons") as Array)[0].position + Vector2(44, 34)
	elif _args["beacon"] == "2":
		# Some way off, as it is first seen.
		var fire: Vector2 = (_arena.get("_beacons") as Array)[0].position
		spot = fire + Vector2(-230 if fire.x > Room.MAP.x * 0.5 else 230, 70)
	elif _args["gate"] == "1":
		_arena.call("_open_escape")
		spot = (_arena.get("_gate") as Node2D).position + Vector2(-70, 30)
	for piece: Dictionary in room.standing:
		if piece["piece"] == _args["near"] and Room.PLAY.grow(-120.0).has_point(piece["at"]):
			spot = (piece["at"] as Vector2) + Vector2(0, 46)
			break
	_player.position = room.nearest_clear(spot, 6.0)
	_player.reset_physics_interpolation()


func _ring(count: int) -> void:
	for index in count:
		var way: Vector2 = Vector2.from_angle(TAU * float(index) / float(count) + 0.4)
		var spirit: Node2D = _arena.call("_summon", (_arena.get("_room") as Room).nearest_clear(
			_player.position + way * Vector2(randf_range(80, 170), randf_range(50, 105)), 10.0),
			"res://resources/%s.tres" % KINDS[index % KINDS.size()], float(_args["tough"])) as Node2D
		if spirit != null and index < int(_args["elite"]):
			spirit.call("_become_elite")


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


## It turns up, the hero goes there, and it holds what was asked for.
func _open_chest(frame: int, inside: int) -> void:
	if inside > Treasures.Inside.BURST:
		_open_moon_chest(frame, Detour.Kind.CHEST if inside == 5 else Detour.Kind.MIMIC)
		return
	var treasures: Treasures = _arena.get("_treasures") as Treasures
	if frame == 20:
		if inside == Treasures.Inside.HEART:
			_arena.call("_set_health", 1)
		var chest: Treasure = treasures.put(
			(_arena.get("_room") as Room).nearest_clear(_player.position + Vector2(78.0, 22.0), 20.0), _player)
		chest.pop_up()
		_arena.call("_on_treasure_turned_up", chest)
	if frame < 60 or treasures.shut().is_empty():
		return
	var chest: Treasure = treasures.shut()[0]
	var way: Vector2 = chest.position + Vector2(-27.0, 2.0) - _player.position
	(_arena.get("_stick") as Node).set("_value", way.normalized() if way.length() > 4.0 else Vector2.ZERO)
	for start in 2000:
		treasures.dice.seed = start
		if treasures.choose(_arena.call("_treasure_wants")) == inside:
			treasures.dice.seed = start
			break


## The big chest of a detour, or the one with teeth: the hero goes up to it and after it.
func _open_moon_chest(frame: int, kind: Detour.Kind) -> void:
	var find: Detour = _arena.get("_detour") as Detour
	if frame == 20:
		find.stand(kind, (_arena.get("_room") as Room).nearest_clear(_player.position + Vector2(96.0, 22.0), 24.0), _player)
	if frame < 60:
		return
	var way: Vector2 = find.position + Vector2(-30.0, 2.0) - _player.position
	(_arena.get("_stick") as Node).set("_value", way.normalized() if way.length() > 4.0 else Vector2.ZERO)
