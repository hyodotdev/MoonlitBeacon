extends Node

## What a second of play costs, for the battery: pictures, processor time, draw calls and fill.
##
##     node scripts/godot-run.mjs --windowed res://tools/measure_power.tscn -- [size=2424x1080] [paused] [title] [seconds=12]
##
## Compare two versions on the same machine with the same arguments; the numbers are not a phone's.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")

var _seconds: float = 12.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var size := Vector2i(2424, 1080)
	var words: PackedStringArray = OS.get_cmdline_user_args()
	for word: String in words:
		if word.begins_with("size="):
			size = Vector2i(int(word.trim_prefix("size=").get_slice("x", 0)), int(word.get_slice("x", 1)))
		elif word.begins_with("seconds="):
			_seconds = float(word.trim_prefix("seconds="))
	get_window().borderless = true
	get_window().size = size
	seed(7)
	_run.call_deferred("paused" in words, "title" in words)


func _run(paused: bool, title: bool) -> void:
	var scene: Node
	if title:
		scene = (load("res://scenes/menus/production_entry.tscn") as PackedScene).instantiate()
	else:
		scene = ARENA.instantiate()
	add_child(scene)
	await _wait(3.0)
	if not title:
		scene.set("_invulnerable", 1.0e9)
		for relic: String in ["sharp_moon", "twin_arrow", "moon_ring"]:
			scene.call("_on_relic_picked",
				scene.get_node("Ui/Relic").call("take_named", "res://resources/relics/%s.tres" % relic), false)
		scene.call("debug_freeze_capture_progress")
	await _wait(6.0)
	if "parts" in OS.get_cmdline_user_args():
		await _parts(scene)
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("hide="):
			(scene.get_node(word.trim_prefix("hide=")) as CanvasItem).visible = false
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("shot="):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(word.trim_prefix("shot="))
	if paused:
		get_tree().paused = true
		await _wait(1.0)
	var root: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(root, true)
	var frames: int = 0
	var gpu: float = 0.0
	var draw: float = 0.0
	var draws: float = 0.0
	var script: float = 0.0
	var busy: int = _busy()
	var from: int = Time.get_ticks_usec()
	while Time.get_ticks_usec() - from < int(_seconds * 1e6):
		await RenderingServer.frame_post_draw
		frames += 1
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root)
		draw += RenderingServer.viewport_get_measured_render_time_cpu(root)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		script += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var real: float = (Time.get_ticks_usec() - from) / 1e6
	for kind: Array in [["3d", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE], ["flat", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS]]:
		print("  ", kind[0], " draw calls ", RenderingServer.viewport_get_render_info(root, kind[1],
			RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), " triangles ",
			RenderingServer.viewport_get_render_info(root, kind[1],
			RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	print("POWER ", {
		"window": get_window().size, "refresh": DisplayServer.screen_get_refresh_rate(),
		"cap": Engine.max_fps, "scale": get_viewport().scaling_3d_scale,
		"pictures_a_second": snappedf(frames / real, 0.1),
		"processor_percent": snappedf((_busy() - busy) / 10.0 / real, 0.1),
		"gpu_ms_a_picture": snappedf(gpu / frames, 0.01), "gpu_ms_a_second": snappedf(gpu / real, 0.1),
		"draw_ms": snappedf(draw / frames, 0.01), "draw_calls": roundi(draws / frames),
		"screen_kept_on": DisplayServer.screen_is_kept_on()})
	get_tree().paused = false
	get_tree().quit()


## Which flat pictures cost how many draw calls: every branch is hidden once.
func _parts(scene: Node) -> void:
	get_tree().paused = true
	await _wait(0.3)
	var found: Array = []
	var all: int = await _flat()
	var branches: Array[Node] = [scene]
	while not branches.is_empty():
		var at: Node = branches.pop_back()
		for child: Node in at.get_children():
			var is_layer: bool = child is CanvasLayer
			if not is_layer and not child is CanvasItem or not child.visible:
				if not is_layer and not child is CanvasItem:
					branches.append(child)
				continue
			child.visible = false
			var without: int = await _flat()
			child.visible = true
			if all - without >= 8:
				found.append([all - without, "%s  %s" % [scene.get_path_to(child), child.get_script().resource_path if child.get_script() else ""]])
				branches.append(child)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("all ", all)
	for one: Array in found:
		print("  %4d %s" % one)
	get_tree().paused = false


func _flat() -> int:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(),
		RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS,
		RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)


## Processor time of this program so far, in thousandths of a second.
func _busy() -> int:
	var said: Array = []
	OS.execute("ps", ["-o", "cputime=", "-p", str(OS.get_process_id())], said)
	var parts: PackedStringArray = str(said[0]).strip_edges().split(":")
	var sum: float = 0.0
	for part: String in parts:
		sum = sum * 60.0 + float(part)
	return int(sum * 1000.0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
