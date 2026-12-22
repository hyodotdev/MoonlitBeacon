extends Node

## Photograph whole places from above, and three real camera views of each.
##
##   node scripts/godot-run.mjs --windowed res://tools/shot_maps.tscn -- <tag> [seed] [place]
##
## The whole-map picture is how a layout is judged: where the road goes, whether the
## water divides anything, whether any corner is a lawn. The camera views are what a
## player sees. Output lands under `builds/shots/maps/`, which is not committed.

const ROOM: PackedScene = preload("res://scenes/gameplay/room.tscn")
const PLAYER: PackedScene = preload("res://scenes/actors/player.tscn")
const BEACON: PackedScene = preload("res://scenes/objectives/beacon.tscn")
const GATE: PackedScene = preload("res://scenes/objectives/moon_gate.tscn")
const VIGNETTE: PackedScene = preload("res://scenes/ui/night_vignette.tscn")
const GRADE: PackedScene = preload("res://scenes/ui/night_grade.tscn")
const PLACES: Array[String] = ["forest", "field", "camp", "frost", "marsh", "ruins"]
## What the arena multiplies the room by on the first night.
const NIGHT: Color = Color(0.90, 0.93, 1.04)


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var tag: String = args[0] if args.size() > 0 else "now"
	var seed_value: int = int(args[1]) if args.size() > 1 else 20260929
	var out: String = ProjectSettings.globalize_path("res://../../builds/shots/maps")
	DirAccess.make_dir_recursive_absolute(out)
	for place in PLACES:
		if args.size() > 2 and args[2] != place:
			continue
		var holder := Node2D.new()
		add_child(holder)
		var tone := Node2D.new()
		tone.modulate = NIGHT
		holder.add_child(tone)
		var room: Room = ROOM.instantiate() as Room
		tone.add_child(room)
		var began: int = Time.get_ticks_usec()
		room.build(load("res://resources/rooms/%s.tres" % place) as RoomKind, seed_value)
		print("%s built in %.1f ms, %d solids, %d nodes" % [
			place, float(Time.get_ticks_usec() - began) / 1000.0,
			room.terrain_obstacle_count(), room.find_children("*", "", true, false).size()])
		var sites: Array[Vector2] = room.beacon_sites()
		var spots: Array[Vector2] = [
			Room.MAP * 0.5, sites[0] + Vector2(50, 16), Vector2(Room.PLAY.end.x - 150, 590)]
		var actors := Node2D.new()
		actors.y_sort_enabled = true
		holder.add_child(actors)
		for index in sites.size():
			var beacon: Node2D = BEACON.instantiate() as Node2D
			actors.add_child(beacon)
			beacon.position = sites[index]
			beacon.set("lit", index != 1)
		var gate: Node2D = GATE.instantiate() as Node2D
		actors.add_child(gate)
		gate.position = Vector2(Room.PLAY.end.x - 34, 590)
		gate.call("open")
		var player: Node2D = PLAYER.instantiate() as Node2D
		actors.add_child(player)
		room.watched = player

		var camera := Camera2D.new()
		holder.add_child(camera)
		camera.make_current()
		var ui := CanvasLayer.new()
		holder.add_child(ui)
		ui.add_child(GRADE.instantiate())
		var frame: Node = VIGNETTE.instantiate()
		ui.add_child(frame)

		get_window().size = Vector2i(1900, 1180)
		get_window().content_scale_size = Vector2i(1900, 1180)
		player.position = spots[0]
		camera.position = Room.MAP * 0.5
		camera.zoom = Vector2.ONE
		await _shoot("%s/%s_%s_map.png" % [out, tag, place])
		# Three device pixels per interface pixel, as on the phone.
		get_window().size = Vector2i(1616, 720)
		get_window().content_scale_size = Vector2i(808, 360)
		camera.zoom = Vector2.ONE * Room.WORLD_CAMERA_ZOOM
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = int(Room.MAP.x)
		camera.limit_bottom = int(Room.MAP.y)
		for index in spots.size():
			player.position = room.nearest_clear(spots[index], 6.0)
			player.reset_physics_interpolation()
			camera.position = player.position
			camera.reset_physics_interpolation()
			await _shoot("%s/%s_%s_%d.png" % [out, tag, place, index])
		holder.queue_free()
		await get_tree().process_frame
	get_tree().quit(0)


func _shoot(path: String) -> void:
	for _wait in 24:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
