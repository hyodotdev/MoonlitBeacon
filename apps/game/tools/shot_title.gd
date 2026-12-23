extends Node
## Photograph the hill of the title without its menu, at several moments of the evening.
##
##     node scripts/godot-run.mjs --timeout 60 --windowed res://tools/shot_title.tscn -- 1,4,9 808x360 still
##
## The first word is a list of seconds, the second the logical size. Pictures go to
## `builds/shots/title/`. With `moon` as the third word only the night is there, with the moon in the
## middle of it: the picture the game starts up with.

const OUT: String = "res://../../builds/shots/title"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var bits: PackedStringArray = (args[1] if args.size() > 1 else "808x360").split("x")
	var view := Vector2i(int(bits[0]), int(bits[1]))
	get_window().size = view * 2
	get_window().content_scale_size = view
	var stage := TitleStage.new()
	add_child(stage)
	if args.size() > 2 and args[2] == "still":
		stage.set_still(true)
	var folder: String = ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(folder)
	var clock: float = 0.0
	for moment: String in (args[0] if not args.is_empty() else "3").split(","):
		if float(moment) > clock:
			await get_tree().create_timer(float(moment) - clock).timeout
		clock = float(moment)
		if args.size() > 2 and args[2] == "moon":
			_only_the_moon(stage)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [folder, moment, view.y])
	get_tree().quit()


func _only_the_moon(stage: TitleStage) -> void:
	stage.set_process(false)
	stage._camera.rotate_object_local(Vector3.RIGHT, deg_to_rad(7.4))
	for part: Node in stage.get_children():
		if part is Node3D and part != stage._paper and part != stage._camera:
			(part as Node3D).visible = false
	for cloud: Dictionary in stage._clouds:
		(cloud["sheet"] as Node3D).visible = false
	var middle := Vector2(0.0, 0.6)
	var size: float = 9.2
	stage._moon.position = stage._paper.get_child(0).position + Vector3(middle.x, middle.y, 0.1)
	stage._moon.scale = Vector3.ONE * size
	var sky: ShaderMaterial = (stage._paper.get_child(0) as MeshInstance3D).material_override
	var play: ShaderMaterial = stage._moon.material_override
	for paint: ShaderMaterial in [sky, play]:
		paint.set_shader_parameter("moon", middle)
		paint.set_shader_parameter("moon_size", size)
		paint.set_shader_parameter("crest", 12.6)
