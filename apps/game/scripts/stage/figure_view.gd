class_name FigureView
extends SubViewport
## One figure of the 3D view on a sheet of its own, for the places that are not the night: a panel,
## the end of a journey, the lodge.
##
## The picture is clear around the figure and stands on the sheet's lower edge. Show it with
## `get_texture()`; nothing is drawn while that is out of sight.

## Pixels of the sheet for one of the screen: the game is shown at three times its size.
const FINE: int = 3
## How far the camera looks down.
const PITCH: float = 0.24
## Part of the sheet that stays free under the soles.
const UNDER: float = 0.07
const TURNING: float = 7.0

var figure: StageHero = null
var hero_id: String = ""
## Where the body looks: 0 is out of the picture, a quarter turn is to the right.
var yaw: float = 0.0
## Between two moves that show what the hands can do. 0 is never.
var show_every: float = 0.0
var _until_show: float = 0.0
var _aiming: float = 0.0


## `wide` is the sheet in pixels of the game, `body` the part of its height that the body fills.
func _init(wide: Vector2 = Vector2(96.0, 96.0), body: float = 0.74) -> void:
	size = Vector2i(wide * FINE)
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation.x = -PITCH
	camera.set_meta(&"body", body)
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.0, 0.0, 0.0, 0.0)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.86, 0.88, 1.0)
	air.ambient_light_energy = 0.8
	camera.environment = air
	add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.05
	add_child(sun)


## The file the figure comes from, for whoever must prove what is on the picture.
func model_path() -> String:
	return "" if figure == null else StageModel.FOLDER \
		+ ("people/" if hero_id in StageHero.PEOPLE else "heroes/") + hero_id + ".glb"


func show_hero(hero: Hero) -> void:
	show_person(hero.resource_path.get_file().get_basename(),
		WeaponRig.is_gun(hero.attack_profile), hero.accent)


func show_person(id: String, holds_gun: bool, accent: Color,
		more: PackedStringArray = []) -> void:
	if id == hero_id and figure != null:
		return
	if figure != null:
		figure.queue_free()
	hero_id = id
	figure = StageHero.for_hero(id, holds_gun, accent, more)
	figure.lean_back = 0.06
	figure.set_plain()
	add_child(figure)
	figure.rotation.y = yaw
	figure.settle_lean()
	var tall: float = 0.0
	for mesh: MeshInstance3D in figure.meshes:
		if not mesh.name.begins_with("Weapon"):
			tall = maxf(tall, mesh.get_aabb().end.y * StageHero.SIZE)
	var camera := get_node("Camera") as Camera3D
	camera.size = tall * cos(PITCH) / float(camera.get_meta(&"body"))
	camera.position = camera.basis.z * 20.0 + camera.basis.y * camera.size * (0.5 - UNDER)
	_until_show = show_every * 0.4


func _process(delta: float) -> void:
	if figure == null:
		return
	figure.face(yaw, delta * TURNING)
	figure.settle_lean()
	_aiming = maxf(_aiming - delta, 0.0)
	figure.aim(_aiming > 0.0, delta)
	if show_every > 0.0:
		_until_show -= delta
		if _until_show <= 0.0:
			_until_show = show_every
			show_hands()


## Bring the gun up for a moment, or cut the air once.
func show_hands() -> void:
	if figure.gun:
		_aiming = 1.5
	else:
		figure.swing(0.62)
