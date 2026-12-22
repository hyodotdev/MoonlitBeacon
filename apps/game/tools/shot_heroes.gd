extends Node2D

## One picture of the six heroes, a row each: the resting weapon at eight aims, five moments of
## a blow or a shot, and the poses.
##
##     node scripts/godot-run.mjs --windowed res://tools/shot_heroes.tscn -- shot=/path.png

const PLAYER: PackedScene = preload("res://scenes/actors/player.tscn")
const HEROES: Array[String] = ["warden", "dancer", "keeper", "knight", "eclipse", "sage"]
const MOMENTS: Array[float] = [0.02, 0.2, 0.42, 0.65, 0.9]
const CELL := Vector2(66, 66)
const ZOOM: float = 1.75

var _shot: String = "res://../../builds/shots/heroes.png"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	var columns: int = 8 + MOMENTS.size() + Player.POSES.size()
	var size := Vector2i(CELL * Vector2(columns, HEROES.size()) * ZOOM)
	get_window().size = size
	get_window().content_scale_size = size
	scale = Vector2.ONE * ZOOM
	var back := ColorRect.new()
	back.color = Color(0.45, 0.62, 0.44)
	back.size = CELL * Vector2(columns, HEROES.size())
	add_child(back)
	for row in HEROES.size():
		var hero: Hero = load("res://resources/heroes/%s.tres" % HEROES[row])
		for column in columns:
			_pose(hero, column, row)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(_shot).get_base_dir())
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(_shot))
	get_tree().quit()


func _pose(hero: Hero, column: int, row: int) -> void:
	var player: Player = PLAYER.instantiate() as Player
	add_child(player)
	(player.get_node("Cam") as Camera2D).enabled = false
	player.position = CELL * Vector2(column + 0.5, row + 0.78)
	player.apply_hero_visual(hero)
	player.set_physics_process(false)
	var rig: WeaponRig = player.get("_rig") as WeaponRig
	var sprite: AnimatedSprite2D = player.get_node("Sprite") as AnimatedSprite2D
	if column < 8:
		var aim: Vector2 = Vector2.from_angle(TAU * column / 8.0)
		player.face_toward(aim)
		rig.rest_toward(aim)
		player.call("_seat_weapon")
	elif column < 8 + MOMENTS.size():
		var aim: Vector2 = Vector2.from_angle(-0.35 if row % 2 == 0 else PI + 0.35)
		player.face_toward(aim)
		if WeaponRig.is_gun(hero.attack_profile):
			rig.play_primary_shot(aim, 1.0)
		else:
			rig.play_primary_swing(aim, 1.0)
		rig.set("_attack_age", MOMENTS[column - 8])
		rig.set_process(false)
		player.call("_seat_weapon")
		player.call("_pose_body", 0.0)
	else:
		sprite.play(Player.POSES[column - 8 - MOMENTS.size()])
		rig.put_away = column - 8 - MOMENTS.size() in [2, 4]
	sprite.pause()
	rig.queue_redraw()
