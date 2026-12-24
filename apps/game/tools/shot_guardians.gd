extends Node

## Photograph every guardian in its own room, live, at the game's own zoom.
##
## Each guardian runs its real move machine against a player who stands still. A picture is
## taken of each moment that has its own look: calm, winding up, about to strike, striking,
## worn out, and asleep after it is beaten. One board per run, a row for each guardian.
##
##     node scripts/godot-run.mjs --timeout 90 --windowed res://tools/shot_guardians.tscn -- out.png [id…]

const ROOM: PackedScene = preload("res://scenes/gameplay/room.tscn")
const PLAYER: PackedScene = preload("res://scenes/actors/player.tscn")
const SPIRIT: PackedScene = preload("res://scenes/actors/spirit.tscn")
const SpiritBody := preload("res://scripts/actors/spirit.gd")
const CENTRE: Vector2 = Vector2(950, 590)
const CROP: Vector2i = Vector2i(300, 230)

const IDS: PackedStringArray = [
	"forest", "forest_thorn", "field", "field_storm", "camp", "camp_siege",
	"frost", "frost_rime", "marsh", "marsh_glow", "ruins", "ruins_halo",
]
## [moves, how far into the move]; the first one that comes is taken.
const MOMENTS: Array = [
	[[SpiritBody.GuardianMove.CHASE], 0.3],
	[[SpiritBody.GuardianMove.CHARGE_WINDUP, SpiritBody.GuardianMove.VOLLEY_WINDUP], 0.25],
	[[SpiritBody.GuardianMove.VOLLEY_WINDUP, SpiritBody.GuardianMove.CHARGE_WINDUP], 0.85],
	[[SpiritBody.GuardianMove.CHARGE, SpiritBody.GuardianMove.RECOVER], 0.1],
	[[SpiritBody.GuardianMove.RECOVER], 0.7],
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

	var player: Player = PLAYER.instantiate() as Player
	holder.add_child(player)
	player.global_position = CENTRE + Vector2(74, 30)
	(player.get_node("Cam") as Camera2D).enabled = false
	player.call("set_bounds", Room.PLAY)
	var hero := load("res://resources/heroes/warden.tres") as Hero
	player.apply_hero_visual(hero)
	player.set_process(false)
	player.set_physics_process(false)
	_camera.make_current()
	var stage := StageView.new()
	holder.add_child(stage)
	stage.open(player, hero.id, hero, null, holder)
	stage.set_room(room)

	var spirit: Node2D = SPIRIT.instantiate() as Node2D
	spirit.set("kind", load("res://resources/guardian_%s.tres" % id))
	spirit.set("guardian_cycle", 1)
	# The arena does this for everybody it calls; the 3D view looks for them there.
	spirit.add_to_group("spirits")
	holder.add_child(spirit)
	spirit.global_position = CENTRE
	spirit.set("_target", player)
	spirit.set("_terrain_room", room)
	spirit.set("_materialized", true)

	await get_tree().create_timer(0.4).timeout
	var shots: Array[Image] = []
	for moment: Array in MOMENTS:
		var until: int = Time.get_ticks_msec() + 14000
		while Time.get_ticks_msec() < until:
			await RenderingServer.frame_post_draw
			player.global_position = CENTRE + Vector2(74, 30)
			if spirit.global_position.distance_to(CENTRE) > 60.0 \
					and int(spirit.get("_guardian_move")) == SpiritBody.GuardianMove.CHASE:
				spirit.global_position = CENTRE
			var left: float = float(spirit.get("_guardian_left"))
			var span: float = maxf(float(spirit.get("_guardian_move_duration")), 0.001)
			if (moment[0] as Array).has(int(spirit.get("_guardian_move"))) and 1.0 - left / span >= float(moment[1]):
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
	_camera.reset_physics_interpolation()
	await get_tree().physics_frame
	_camera.force_update_scroll()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var picture: Image = get_viewport().get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	var size: Vector2i = picture.get_size()
	return picture.get_region(Rect2i((size - CROP) / 2, CROP))
