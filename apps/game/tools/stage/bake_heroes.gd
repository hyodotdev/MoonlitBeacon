extends Node

## Bake the walking pictures and the standing figure of the six heroes from their 3D models.
##
## The night itself shows the models. The title, the shrine and the small cards show these sheets:
## 192 px cells, columns down, up, left, right, four steps from top to bottom, and one row of five
## poses. `figure.png` is the hero alone, 288 px, for the preview and the result. One source for both, with the weapon in the hand, so a hero looks the same everywhere.
##
##     node scripts/godot-run.mjs --windowed res://tools/stage/bake_heroes.tscn -- out=/some/folder
##
## Without `out=` the sheets in `assets/custom/actors/heroes/` are replaced.

const HEROES: Array[String] = ["warden", "dancer", "keeper", "knight", "eclipse", "sage"]
const CELL: int = 192
## Painted this many times larger, then made small, so that edges are soft.
const FINE: int = 3
const SOLE_ROW: int = 184
## How tall the body stands in its cell, weapon not counted.
const TALL: float = 144.0
const PITCH: float = 0.3
## Turns for down, up, left and right. Sideways the face still shows.
const TURNS: Array[float] = [0.0, PI, -0.8, 0.8]
const STEPS: int = 4
const FIGURE: int = 288
## The side from which each weapon shows best.
const FIGURE_TURNS: Dictionary = {
	"warden": -0.55, "dancer": 0.9, "keeper": 0.35, "knight": 0.35, "eclipse": 0.9, "sage": 0.35,
}
## Taken wider than a cell on either side.
const ROOM: int = 24
## Clear pixels kept between the picture and the edge of its cell.
const EDGE: int = 5
## A gun is carried half up, so that it points forward and not into the ground.
const RAISED: float = 0.62

var _view: SubViewport = null
var _camera: Camera3D = null
var _out: String = ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
	_view = SubViewport.new()
	_view.size = Vector2i(CELL + ROOM * 2, CELL) * FINE
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.rotation.x = -PITCH
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.0, 0.0, 0.0, 0.0)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.86, 0.88, 1.0)
	air.ambient_light_energy = 0.8
	_camera.environment = air
	_view.add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.05
	_view.add_child(sun)
	_run.call_deferred()


func _run() -> void:
	for id: String in HEROES:
		await _bake(id)
	print("baked ", HEROES.size(), " heroes")
	get_tree().quit()


func _bake(id: String) -> void:
	var picked := load("res://resources/heroes/%s.tres" % id) as Hero
	var hero := StageHero.for_hero(id, WeaponRig.is_gun(picked.attack_profile), Color.WHITE)
	hero.lean_back = 0.06
	hero.set_plain()
	_view.add_child(hero)
	await _measure(hero)
	var idle := Image.create_empty(CELL * 4, CELL * STEPS, false, Image.FORMAT_RGBA8)
	var walk := idle.duplicate() as Image
	for column in 4:
		var standing: Array = []
		var walking: Array = []
		for step in STEPS:
			standing.append(await _cell(hero, "idle", float(step) / STEPS * 0.5, TURNS[column]))
			walking.append(await _cell(hero, "run", (float(step) + 0.5) / STEPS, TURNS[column]))
		_lay(idle, column, standing)
		_lay(walk, column, walking)
	var poses := Image.create_empty(CELL * 5, CELL, false, Image.FORMAT_RGBA8)
	_lay(poses, 0, [await _cell(hero, "run", 0.35, -1.2)])
	_lay(poses, 1, [await _cell(hero, "run", 0.35, 1.2)])
	_lay(poses, 2, [await _cell(hero, "talk", 0.4, 0.0)])
	_lay(poses, 3, [await _cell(hero, "hit", 0.35, 0.2)])
	_lay(poses, 4, [await _cell(hero, "idle", 0.5, 0.3)])
	# The figure is one cell painted larger.
	hero.pose("idle", 0.0, RAISED)
	_view.size = Vector2i(CELL + ROOM * 2, CELL) * FINE * 2
	var large: Image = await _shot(hero, float(FIGURE_TURNS[id]))
	_view.size = Vector2i(CELL + ROOM * 2, CELL) * FINE
	var figure: Image = large.get_region(large.get_used_rect())
	var fit: float = minf(float(FIGURE - 4) / figure.get_width(), float(FIGURE - 4) / figure.get_height())
	figure.resize(roundi(figure.get_width() * fit), roundi(figure.get_height() * fit),
		Image.INTERPOLATE_LANCZOS)
	var plate := Image.create_empty(FIGURE, FIGURE, false, Image.FORMAT_RGBA8)
	plate.blit_rect(figure, Rect2i(Vector2i.ZERO, figure.get_size()),
		Vector2i((FIGURE - figure.get_width()) / 2, FIGURE - 2 - figure.get_height()))
	var folder: String = _out.path_join(id) if not _out.is_empty() \
		else ProjectSettings.globalize_path("res://assets/custom/actors/heroes/" + id)
	DirAccess.make_dir_recursive_absolute(folder)
	idle.save_png(folder.path_join("idle.png"))
	walk.save_png(folder.path_join("walk.png"))
	poses.save_png(folder.path_join("poses.png"))
	plate.save_png(folder.path_join("figure.png"))
	hero.queue_free()


## The body alone decides the scale, so a long weapon does not make its hero small.
func _measure(hero: StageHero) -> void:
	_show_weapon(hero, false)
	_camera.size = 4.0
	_camera.position = Vector3(0.0, 1.0, 0.0) + _camera.basis.z * 20.0
	hero.pose("idle", 0.0)
	var box: Rect2i = (await _shot(hero, 0.0)).get_used_rect()
	var unit: float = _camera.size / (CELL * FINE)
	var tall: float = box.size.y * unit
	_camera.size = tall * CELL / TALL
	# The soles come to their line, the body to the middle.
	var low: float = (CELL * FINE * 0.5 - box.end.y) * unit
	var sole: float = (0.5 - float(SOLE_ROW) / CELL) * _camera.size
	_camera.position += _camera.basis.y * (low - sole)


## One picture, how far it has to go down, and what it covers.
func _cell(hero: StageHero, clip: String, part: float, turn: float) -> Array:
	hero.pose(clip, part, 0.0 if clip == "hit" else RAISED)
	_show_weapon(hero, false)
	var box: Rect2i = (await _shot(hero, turn)).get_used_rect()
	_show_weapon(hero, true)
	var picture: Image = await _shot(hero, turn)
	var whole: Rect2i = picture.get_used_rect()
	whole.position.x -= ROOM * FINE
	# Every step touches the ground line, however high the clip lifts the body.
	var down: int = mini(SOLE_ROW * FINE - box.end.y, (CELL - 2) * FINE - whole.end.y)
	return [picture, down, whole]


## The steps of one column. A long barrel moves the pictures a little to the side rather than
## being cut off, all of them equally, so that the body does not slide while it walks.
func _lay(sheet: Image, column: int, steps: Array) -> void:
	var left: int = CELL * FINE
	var right: int = 0
	for step: Array in steps:
		left = mini(left, (step[2] as Rect2i).position.x)
		right = maxi(right, (step[2] as Rect2i).end.x)
	var aside: int = maxi(EDGE * FINE - left, 0) - maxi(right - (CELL - EDGE) * FINE, 0)
	for row in steps.size():
		var picture: Image = steps[row][0]
		var grounded := Image.create_empty(CELL * FINE, CELL * FINE, false, Image.FORMAT_RGBA8)
		grounded.blit_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()),
			Vector2i(aside - ROOM * FINE, steps[row][1]))
		grounded.resize(CELL, CELL, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(grounded, Rect2i(0, 0, CELL, CELL), Vector2i(column, row) * CELL)


func _show_weapon(hero: StageHero, shown: bool) -> void:
	for mesh: MeshInstance3D in hero.meshes:
		mesh.visible = shown or not mesh.name.begins_with("Weapon")


func _shot(hero: StageHero, turn: float) -> Image:
	hero.rotation.y = turn
	hero.settle_lean()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = _view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGBA8)
	picture.fix_alpha_edges()
	return picture
