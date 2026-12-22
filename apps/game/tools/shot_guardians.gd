extends Node

## Photograph every guardian in its own room, live, at the game's own zoom.
##
## Each guardian runs its real move machine against a player who stands still. A picture is
## taken of each moment that has its own drawing: calm, winding up, about to strike, striking,
## worn out, and asleep after it is beaten. One board per run, a row for each guardian.
##
##     node scripts/godot-run.mjs --timeout 90 --windowed res://tools/shot_guardians.tscn -- out.png [id…]

const ROOM: PackedScene = preload("res://scenes/gameplay/room.tscn")
const PLAYER: PackedScene = preload("res://scenes/actors/player.tscn")
const SPIRIT: PackedScene = preload("res://scenes/actors/spirit.tscn")
const CENTRE: Vector2 = Vector2(950, 590)
const CROP: Vector2i = Vector2i(300, 230)

const IDS: PackedStringArray = [
	"forest", "forest_thorn", "field", "field_storm", "camp", "camp_siege",
	"frost", "frost_rime", "marsh", "marsh_glow", "ruins", "ruins_halo",
]
## [animation, how far into the state]; the first one that comes is taken.
const MOMENTS: Array = [
	[["float_down"], 0.3],
	[["guardian_windup", "guardian_volley"], 0.25],
	[["guardian_volley", "guardian_windup"], 0.85],
	[["guardian_charge", "guardian_recover"], 0.1],
	[["guardian_recover"], 0.7],
]

var _camera: Camera2D = null


func _ready() -> void:
	get_window().size = Vector2i(808, 360)
	get_window().content_scale_size = Vector2i(808, 360)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://guardians.png"
	var ids: PackedStringArray = args.slice(1) if args.size() > 1 else IDS
	var columns: int = MOMENTS.size() + 1
	var board := Image.create(CROP.x * columns, CROP.y * ids.size(), false, Image.FORMAT_RGB8)
	for row in ids.size():
		var shots: Array[Image] = await _stage(ids[row])
		for column in shots.size():
			board.blit_rect(shots[column], Rect2i(Vector2i.ZERO, CROP),
				Vector2i(column * CROP.x, row * CROP.y))
	board.save_png(out)
	print("saved ", out)
	get_tree().quit(0)


func _stage(id: String) -> Array[Image]:
	var holder := Node2D.new()
	holder.y_sort_enabled = true
	add_child(holder)
	var room: Room = ROOM.instantiate() as Room
	holder.add_child(room)
	var room_kind: RoomKind = (load("res://resources/rooms/%s.tres"
		% id.get_slice("_", 0)) as RoomKind).duplicate() as RoomKind
	room_kind.obstacle_count = 0
	room.build(room_kind, 20260929)
	_camera = Camera2D.new()
	holder.add_child(_camera)
	_camera.zoom = Vector2.ONE * Room.WORLD_CAMERA_ZOOM

	var player: Node2D = PLAYER.instantiate() as Node2D
	holder.add_child(player)
	player.global_position = CENTRE + Vector2(74, 30)
	(player.get_node("Cam") as Camera2D).enabled = false
	player.call("set_bounds", Room.PLAY)
	player.call("apply_hero_visual", load("res://resources/heroes/warden.tres"))
	player.set_process(false)
	player.set_physics_process(false)
	_camera.make_current()

	var spirit: Node2D = SPIRIT.instantiate() as Node2D
	spirit.set("kind", load("res://resources/guardian_%s.tres" % id))
	spirit.set("guardian_cycle", 1)
	holder.add_child(spirit)
	spirit.global_position = CENTRE
	spirit.set("_target", player)
	spirit.set("_terrain_room", room)
	spirit.set("_materialized", true)
	var sprite: AnimatedSprite2D = spirit.get_node("Sprite") as AnimatedSprite2D

	await get_tree().create_timer(0.4).timeout
	var shots: Array[Image] = []
	for moment: Array in MOMENTS:
		var until: int = Time.get_ticks_msec() + 14000
		while Time.get_ticks_msec() < until:
			await RenderingServer.frame_post_draw
			player.global_position = CENTRE + Vector2(74, 30)
			if spirit.global_position.distance_to(CENTRE) > 60.0 \
					and str(sprite.animation) == "float_down":
				spirit.global_position = CENTRE
			var left: float = float(spirit.get("_guardian_left"))
			var span: float = maxf(float(spirit.get("_guardian_move_duration")), 0.001)
			if (moment[0] as Array).has(str(sprite.animation)) and 1.0 - left / span >= float(moment[1]):
				break
		shots.append(await _shoot(spirit))
	spirit.call("_perish_slowly")
	spirit.set("_perishing", true)
	await get_tree().create_timer(1.15).timeout
	shots.append(await _shoot(spirit))
	holder.queue_free()
	await get_tree().process_frame
	return shots


func _shoot(spirit: Node2D) -> Image:
	_camera.position = spirit.global_position + Vector2(0, -24)
	_camera.reset_smoothing()
	_camera.force_update_scroll()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var picture: Image = get_viewport().get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	var size: Vector2i = picture.get_size()
	return picture.get_region(Rect2i((size - CROP) / 2, CROP))
