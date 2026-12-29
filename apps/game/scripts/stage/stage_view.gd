class_name StageView
extends Node3D
## The 3D view of a night, laid under the flat rules.
##
## Godot draws the 3D world of a viewport first and its canvas on top. So the arena stays as it
## is and this node stands inside it: it shows the place and everyone in it, and puts their
## painted pictures away. What flies is shown by `StageShots`. Rings, slashes, numbers and the HUD
## are still canvas, drawn over it at the same spots (`StageSpace`).

const BLOB_SHADER: Shader = preload("res://shaders/stage/soft.gdshader")
const POOL_SHADER: Shader = preload("res://shaders/stage/glow.gdshader")
const DISTANCE: float = 40.0
const DEPTH_NEAR: float = 12.0
const DEPTH_FAR: float = 54.0
const AMBIENT: Color = Color("97a2dc")
const AMBIENT_ENERGY: float = 1.05
const SUN: Color = Color("ffe6c4")
const SUN_ENERGY: float = 1.75
## How the sun is turned, in degrees.
const SUN_TURNED: Vector3 = Vector3(-46.0, -46.0, 0.0)

## How much light a place takes, by `RoomKind.encounter`: snow throws back far more than moss.
const PLACE_LIGHT: Array[Color] = [
	Color(1.06, 1.06, 1.06), Color(1.02, 1.0, 0.98), Color(0.96, 0.95, 0.98),
	Color(0.78, 0.8, 0.84), Color(1.0, 1.02, 1.0), Color(1.1, 1.06, 1.0),
]

var _light: Color = Color.WHITE
var _camera: Camera3D = null
var _place: StageRoom = null
var _cast: StageCast = null
var _props: StageProps = null
var _shots: StageShots = null
var _floor: StageFloor = null
var _shadows: StageSpots = null
var _glows: StageSpots = null
var _tone_of: CanvasItem = null
## Pictures left in which everything that may come later is drawn once, too small to be seen.
## A graphics chip prepares a paint when it first needs it, and that would stop the fight.
var _dim: float = 1.0
var _warm: int = 4


func _init() -> void:
	name = "Stage"
	# After the camera of the arena has settled for this frame.
	process_priority = 900
	process_physics_priority = 900
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## `tone_of` is the canvas layer whose colour says what time of night it is.
func open(player: Player, hero_id: String, hero: Hero, field: DefeatField, tone_of: CanvasItem) -> void:
	_tone_of = tone_of
	_build_light()
	_floor = StageFloor.new()
	add_child(_floor)
	_shadows = StageSpots.make(BLOB_SHADER, 0, 0.05)
	add_child(_shadows)
	_glows = StageSpots.make(POOL_SHADER, 1, 0.06)
	add_child(_glows)
	_props = StageProps.new()
	_props.shadows = _shadows
	_props.glows = _glows
	add_child(_props)
	_cast = StageCast.new()
	_cast.shadows = _shadows
	_cast.glows = _glows
	add_child(_cast)
	_cast.open(player, hero_id, hero, field)
	_shots = StageShots.new()
	_shots.shadows = _shadows
	add_child(_shots)
	_shots.prepare(StageShots.OWN[hero.attack_profile])
	_shots.prepare("firework")
	_shots.guard = StageShots.GUARDS[hero.attack_profile]
	_shots.guard_tone = StageShots.GUARD_TONES.get(_shots.guard, hero.projectile_primary)
	_shots.prepare(_shots.guard)
	if _shots.guard == "fan":
		_shots.prepare("petals")          # What streams behind the fans of the finisher
	Flight.staged = true
	get_viewport().canvas_cull_mask &= ~StageFloor.LAYER
	get_viewport().size_changed.connect(_reshape, CONNECT_DEFERRED)


func _exit_tree() -> void:
	Flight.staged = false
	StageLight.grade(0.0)
	get_viewport().canvas_cull_mask |= StageFloor.LAYER


func _notification(what: int) -> void:
	# The last blow before a card may have beaten somebody who still stands here.
	if what == NOTIFICATION_PAUSED and _cast != null:
		refresh.call_deferred()


## Show at once how things stand, also while the game is paused.
func refresh() -> void:
	if not is_inside_tree():
		return
	_physics_process(0.0)
	_physics_process(0.0)
	_process(1.0 if get_tree().paused else 0.0)


## A phone unfolds, a window grows: that also happens behind the pause menu.
func _reshape() -> void:
	if _camera != null and is_inside_tree():
		_look()
		_floor.look(get_viewport())


func props() -> StageProps:
	return _props


## Show another place. The old one goes at once.
func set_room(room: Room) -> void:
	if _place != null:
		_place.queue_free()
	_place = StageRoom.new()
	add_child(_place)
	_place.build(room, _floor.get_texture(), StageLight.travel(SUN_TURNED))
	room.put_painting_away()
	_light = PLACE_LIGHT[clampi(int(room.kind.encounter), 0, PLACE_LIGHT.size() - 1)]


func _build_light() -> void:
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("1a2a33")
	var world := WorldEnvironment.new()
	world.environment = air
	add_child(world)
	StageLight.put_out()
	StageLight.grade(1.0)
	_shine(Color.WHITE)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = DEPTH_NEAR
	_camera.far = DEPTH_FAR
	_camera.rotation.x = -StageSpace.PITCH
	_camera.cull_mask &= ~StageShade.LAYER
	add_child(_camera)
	_camera.make_current()


func _physics_process(_delta: float) -> void:
	if _cast != null:
		_cast.tick()
		_props.tick()


func _process(delta: float) -> void:
	if _cast == null:
		return
	var view: Rect2 = _look()
	_floor.look(get_viewport())
	_shadows.begin()
	_glows.begin()
	_cast.warming = _warm > 0
	_props.warm_up(_warm, view.get_center())
	_shots.begin(delta)
	if _warm > 0:
		_shots.warm_up(view.get_center())
	_warm = maxi(_warm - 1, 0)
	_cast.follow(delta)
	_props.hero_at = _cast.people[0]
	_props.follow(delta)
	_follow_shots(delta)
	_shadows.finish()
	_glows.finish()
	if _place != null:
		_place.see_past(_cast.people, _shots.close, view, delta)
	# The night goes dark round a finisher while it gathers.
	var gathers: bool = false
	for storm: Node in get_tree().get_nodes_in_group(BladeStorm.GROUP):
		# The two dearest keep it dark until their last blow.
		gathers = gathers or (storm as BladeStorm).is_rising() \
			or ((storm as BladeStorm).show_rank() >= 4 and (storm as BladeStorm).still_dark())
	_dim = move_toward(_dim, 0.42 if gathers else 1.0, delta * (6.0 if gathers else 2.4))
	var tone: Color = _tone_of.modulate * _light * Color(_dim, _dim, lerpf(1.0, _dim, 0.8))
	_shine(tone)


func _shine(tone: Color) -> void:
	StageLight.sky(AMBIENT * tone, AMBIENT_ENERGY)
	StageLight.sun(SUN * tone, SUN_ENERGY, SUN_TURNED)


func _follow_shots(delta: float) -> void:
	var hero: Vector2 = _cast.people[0]
	for field: Node in get_tree().get_nodes_in_group(BulletField.GROUP):
		_shots.follow_bullets(field as BulletField, hero)
	for bolt: Node in get_tree().get_nodes_in_group("hostile_projectiles"):
		if bolt is StageShots.MoonBolt:
			_shots.follow_bolt(bolt, hero)
	for shot: Node in get_tree().get_nodes_in_group("friendly_projectiles"):
		if shot is StageShots.MoonArrow:
			_shots.follow_arrow(shot)
		elif shot is StageShots.MoonMissile:
			_shots.follow_volley(shot)
	for guards: Node in get_tree().get_nodes_in_group(MoonRing.GROUP):
		_shots.follow_guards(guards as MoonRing, hero)
	for storm: Node in get_tree().get_nodes_in_group(BladeStorm.GROUP):
		_shots.follow_storm(storm as BladeStorm)
	for burst: Node in get_tree().get_nodes_in_group(GroundBurst.GROUP):
		_shots.follow_burst(burst as GroundBurst)
	for one: Array in _cast.charging:
		_shots.bud(one[0], one[1], one[2], one[3], one[4], one[5])
	_shots.finish(delta)
	if _place != null:
		_place.hush(_shots.pressure)


## Stand the camera where the flat one looks. Returns the part of the map on the screen.
func _look() -> Rect2:
	var screen: Rect2 = get_viewport().get_visible_rect()
	var to_map: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	var low: Vector2 = to_map * screen.position
	var view := Rect2(low, to_map * screen.end - low)
	_camera.size = maxf(view.size.y / StageSpace.PIXELS, 1.0)
	_camera.position = StageSpace.place(view.get_center()) + _camera.basis.z * DISTANCE
	return view
