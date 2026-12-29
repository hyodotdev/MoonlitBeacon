extends Node

## The app icon, laid out of the game's own paper and one of its figures.
##
##     node scripts/godot-run.mjs --windowed res://tools/shot_icon.tscn -- out=/folder
##
## The sheet is 100 units wide. `sky` is what lies behind and `front` what stands before it, each
## with a clear background, because Android slides the two against each other.

const FINE: int = 2048
const SKY := Color(0.125, 0.165, 0.36)
const FAR := Color(0.2, 0.235, 0.47)
const LINE := Color(0.13, 0.11, 0.28)
## The mouth, as a part of the figure's picture.
const MOUTH := Vector2(0.4216, 0.5395)
const MOON := Color(1.0, 0.925, 0.72)

var _out: String = "user://"
var _figure: Texture2D = null
## Its shape, once as it is and once with the notches closed.
var _line: Texture2D = null
var _shade: Texture2D = null


func _ready() -> void:
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			_out = word.trim_prefix("out=")
	_run.call_deferred()


func _run() -> void:
	_figure = await _warden(0.45, "attack", 0.2, 0.02)
	# The square of the iPhone and the stores.
	await _sheet("square", 1024, 1.0, [_sky, func(page: Node2D) -> void: _hero(page, 1.0)])
	# Android cuts its own shape out of the middle two thirds, and slides the layers a little.
	await _sheet("back", 432, 2.0 / 3.0, [_sky])
	await _sheet("front", 432, 2.0 / 3.0, [func(page: Node2D) -> void: _hero(page, 0.87)])
	get_tree().quit()


func _warden(yaw: float, clip: String, part: float, pitch: float) -> Texture2D:
	var view := FigureView.new(Vector2(FINE, FINE) / 3.0, 0.72)
	view.yaw = yaw
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	view.show_hero(load("res://resources/heroes/warden.tres"))
	view.set_process(false)
	_take_off(view.figure)
	# As thick as in the game, the line would stand like splinters in the hair.
	for edge: ShaderMaterial in view.figure._edges:
		edge.set_shader_parameter("width", float(edge.get_shader_parameter("width")) * 0.45)
	view.figure.pose(clip, part)
	# At eye level. From above, as in the game, the hood hides half of the face.
	var camera := view.get_node("Camera") as Camera3D
	camera.rotation.x = -pitch
	camera.size *= 1.35
	camera.position = camera.basis.z * 20.0 + Vector3.UP * camera.size * 0.34
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var image: Image = view.get_texture().get_image()
	view.queue_free()
	# Free room all round, or the last row of the picture is drawn on beyond its edge.
	var used: Rect2i = image.get_used_rect()
	var page := Image.create_empty(used.size.x + 120, used.size.y + 60, false, image.get_format())
	page.blit_rect(image, used, Vector2i(60, 60))
	image = page
	_shade = _cut_round(image)
	var flat: Image = image.duplicate()
	for y in flat.get_height():
		for x in flat.get_width():
			flat.set_pixel(x, y, Color(1.0, 1.0, 1.0, flat.get_pixel(x, y).a))
	_line = ImageTexture.create_from_image(flat)
	return ImageTexture.create_from_image(image)


## The shape of the figure as scissors would follow it: the small notches of the outline are closed.
func _cut_round(image: Image) -> Texture2D:
	var small: Image = image.duplicate()
	small.resize(image.get_width() / 6, image.get_height() / 6, Image.INTERPOLATE_LANCZOS)
	var wide: Vector2i = small.get_size()
	var full := PackedByteArray()
	full.resize(wide.x * wide.y)
	for y in wide.y:
		for x in wide.x:
			full[y * wide.x + x] = 1 if small.get_pixel(x, y).a > 0.4 else 0
	for grow: bool in [true, false]:
		for _time in 5:
			var next: PackedByteArray = full.duplicate()
			for y in range(1, wide.y - 1):
				for x in range(1, wide.x - 1):
					var at: int = y * wide.x + x
					var near: int = full[at - 1] + full[at + 1] + full[at - wide.x] + full[at + wide.x]
					if grow and near > 0:
						next[at] = 1
					elif not grow and near < 4:
						next[at] = 0
			full = next
	for y in wide.y:
		for x in wide.x:
			small.set_pixel(x, y, Color(1.0, 1.0, 1.0, float(full[y * wide.x + x])))
	small.resize(wide.x / 3, wide.y / 3, Image.INTERPOLATE_LANCZOS)
	small.resize(image.get_width(), image.get_height(), Image.INTERPOLATE_CUBIC)
	# Soft from being enlarged, and scissors leave a sharp edge.
	for y in small.get_height():
		for x in small.get_width():
			small.set_pixel(x, y, Color(1.0, 1.0, 1.0, smoothstep(0.44, 0.56, small.get_pixel(x, y).a)))
	return ImageTexture.create_from_image(small)


## The white crook on top of the hood is a joke for whoever plays. On an icon it is a question mark.
func _take_off(figure: Node) -> void:
	for body: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		if body.name.begins_with("Weapon") or not body.mesh is ArrayMesh:
			continue
		var arrays: Array = body.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var root := PackedInt32Array()
		var same: Dictionary = {}
		for index in points.size():
			var key := Vector3i((points[index] * 5000.0).round())
			root.append(same.get(key, index))
			same[key] = same.get(key, index)
		for corner in range(0, corners.size(), 3):
			var first: int = _root(root, corners[corner])
			for other: int in [corners[corner + 1], corners[corner + 2]]:
				root[_root(root, other)] = first
		var tops: Dictionary = {}
		var feet: Dictionary = {}
		for index in points.size():
			var island: int = _root(root, index)
			tops[island] = maxf(tops.get(island, -INF), points[index].y)
			feet[island] = minf(feet.get(island, INF), points[index].y)
		var highest: int = tops.keys().reduce(func(a: int, b: int) -> int: return a if tops[a] > tops[b] else b)
		print("islands ", tops.size(), " highest ", feet[highest], "..", tops[highest], " all ", body.mesh.get_aabb())
		var kept := PackedInt32Array()
		for corner in range(0, corners.size(), 3):
			var island: int = _root(root, corners[corner])
			if feet[island] < feet[highest] - 0.02:
				kept.append_array(corners.slice(corner, corner + 3))
		arrays[Mesh.ARRAY_INDEX] = kept
		var bare := ArrayMesh.new()
		bare.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			body.mesh.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		var paint: Material = body.get_active_material(0)
		body.mesh = bare
		body.set_surface_override_material(0, paint)


func _root(root: PackedInt32Array, index: int) -> int:
	while root[index] != index:
		index = root[index]
	return index


## `part` is how much of the picture the 100 units of the drawing take, in the middle of it.
func _sheet(title: String, size: int, part: float, painters: Array[Callable]) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(FINE, FINE)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	for painter: Callable in painters:
		var page := Node2D.new()
		page.scale = Vector2.ONE * FINE * part / 100.0
		page.position = Vector2.ONE * FINE * (1.0 - part) * 0.5
		page.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		page.draw.connect(func() -> void: painter.call(page))
		view.add_child(page)
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var image: Image = view.get_texture().get_image()
	view.queue_free()
	# What is half clear comes out weighed by how much it covers.
	image.convert(Image.FORMAT_RGBA8)
	for y in FINE:
		for x in FINE:
			var seen: Color = image.get_pixel(x, y)
			if seen.a > 0.0 and seen.a < 1.0:
				image.set_pixel(x, y, Color(seen.r / seen.a, seen.g / seen.a, seen.b / seen.a, seen.a))
	image.resize(size, size, Image.INTERPOLATE_LANCZOS)
	image.save_png(_out.path_join("icon-%s.png" % title))


## A big round cut by hand: long soft bends, no corner twice the same.
func _round(at: Vector2, radius: float, seed_value: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var shape := PackedVector2Array()
	for step in 34:
		shape.append(at + Vector2.from_angle(TAU * step / 34.0) * radius * rng.randf_range(0.982, 1.014))
	return Cutout.worn(shape, 2)


func _night(to: RID, moon_at: Vector2, radius: float) -> void:
	# Another part of the sheet: the first one has a knot in the grain, like an eye in the sky.
	RenderingServer.canvas_item_add_set_transform(to, Transform2D(0.0, Vector2(-60.0, -40.0)))
	Paper.piece(to, [Vector2(30, 10), Vector2(190, 10), Vector2(190, 170), Vector2(30, 170)], SKY, 0.0)
	RenderingServer.canvas_item_add_set_transform(to, Transform2D.IDENTITY)
	Paper.piece(to, _round(moon_at, radius * 1.2, 2), FAR, 0.0)
	Paper.piece(to, _round(moon_at, radius, 5), MOON, 2.0)


## The beacon's fire, tongue by tongue, wide enough to stand behind somebody.
func _blaze(to: RID, foot: Vector2, wide: float, tall: float) -> void:
	var line := PackedVector2Array()
	for point: Vector2 in [Vector2(-0.34, 0.06), Vector2(-0.52, -0.2), Vector2(-0.5, -0.42), Vector2(-0.58, -0.64),
			Vector2(-0.39, -0.53), Vector2(-0.33, -0.74), Vector2(-0.36, -0.95), Vector2(-0.14, -0.78), Vector2(0.0, -0.86),
			Vector2(0.1, -1.08), Vector2(0.22, -0.8), Vector2(0.3, -0.68), Vector2(0.44, -0.82), Vector2(0.44, -0.6),
			Vector2(0.55, -0.4), Vector2(0.5, -0.16), Vector2(0.34, 0.06)]:
		line.append(foot + point * Vector2(wide, tall))
	for layer: Array in [[1.0, Color(0.93, 0.36, 0.15)], [0.76, Color(1.0, 0.66, 0.22)]]:
		var grown := PackedVector2Array()
		for point: Vector2 in line:
			grown.append(foot + (point - foot) * float(layer[0]))
		Paper.piece(to, Cutout.worn(grown, 2), layer[1], 1.6)


## The figure with the white of the sheet it was cut from round it.
func _stand(page: Node2D, foot: Vector2, tall: float, rim: float = 2.1) -> void:
	var size: Vector2 = _figure.get_size() * tall / _figure.get_size().y
	var box := Rect2(foot - Vector2(size.x * 0.5, size.y), size)
	page.draw_texture_rect(_shade, Rect2(box.position + Vector2(0.8, 2.2), size).grow(rim * 0.6), false, Color(0.05, 0.03, 0.1, 0.4))
	for step in 48:
		page.draw_texture_rect(_shade, Rect2(box.position + Vector2.from_angle(TAU * step / 48.0) * rim, size), false, Paper.PULP)
	for step in 32:
		page.draw_texture_rect(_line, Rect2(box.position + Vector2.from_angle(TAU * step / 32.0) * 0.75, size), false, LINE)
	page.draw_texture_rect(_figure, box, false)
	# The painted mouth is a grey dot at this distance.
	var smile := PackedVector2Array()
	for step in 13:
		var along: float = step / 12.0 * 2.0 - 1.0
		smile.append(box.position + size * MOUTH + Vector2(along * 2.3, 0.9 * (1.0 - along * along) - 0.2 * along) * tall / 129.0)
	page.draw_polyline(smile, Color(0.42, 0.16, 0.16), 0.75, true)


func _sky(page: Node2D) -> void:
	var to: RID = page.get_canvas_item()
	_night(to, Vector2(57, 42), 38.0)
	_blaze(to, Vector2(52, 108), 118.0, 68.0)
	# Under the flames, for what Android may show of the lower edge.
	Paper.piece(to, [Vector2(-30, 108), Vector2(130, 108), Vector2(130, 130), Vector2(-30, 130)], Color(0.93, 0.36, 0.15), 0.0)


func _hero(page: Node2D, large: float) -> void:
	# The smaller one moves to the right, so that a round mask leaves the sword whole.
	page.draw_set_transform(Vector2(50.0 + 20.0 * (1.0 - large), 50.0 - 6.0 * (1.0 - large)) - Vector2(50.0, 50.0) * large, 0.0, Vector2.ONE * large)
	_stand(page, Vector2(48.5, 141), 141.0)
