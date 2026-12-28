class_name FirstFires
extends CanvasLayer
## What is on the screen while a phone gets the paints of the 3D stage ready.
##
## The first time the game runs on a phone, each shader takes it half a second or more, and nothing
## else moves meanwhile. All of them at once held one still picture for eleven seconds, and the first
## night held it again. So they are made here, one to a frame, and every one that is done lights a
## beacon on the hills of the opening picture, from the near ridge to the far one. The phone keeps
## what it made: from the second start on this is over in a blink and no beacon is drawn.

signal finished

## Every shader the title and the nights draw with. A new one belongs here too: `test_stage.gd` counts.
const PAINTS: Array[Shader] = [
	preload("res://shaders/stage/figure.gdshader"),
	preload("res://shaders/stage/edge.gdshader"),
	preload("res://shaders/stage/figure_hero.gdshader"),
	preload("res://shaders/stage/edge_hero.gdshader"),
	preload("res://shaders/stage/figure_behind.gdshader"),
	preload("res://shaders/stage/grown.gdshader"),
	preload("res://shaders/stage/ground.gdshader"),
	preload("res://shaders/stage/title_ground.gdshader"),
	preload("res://shaders/stage/paper.gdshader"),
	preload("res://shaders/stage/soft.gdshader"),
	preload("res://shaders/stage/glow.gdshader"),
	preload("res://shaders/stage/shot.gdshader"),
]
const LIT: Texture2D = preload("res://assets/custom/ui/menu/beacon_on.png")
const COLD: Texture2D = preload("res://assets/custom/ui/menu/beacon_off.png")
## Where the beacons stand, as a share of the picture, and how big, in logical pixels.
const PLACES: Array[Vector3] = [
	Vector3(0.150, 0.724, 27.0), Vector3(0.245, 0.708, 26.0), Vector3(0.665, 0.713, 25.0),
	Vector3(0.752, 0.640, 20.0), Vector3(0.806, 0.588, 19.0), Vector3(0.858, 0.586, 18.0),
	Vector3(0.850, 0.204, 14.0), Vector3(0.762, 0.183, 14.0), Vector3(0.672, 0.183, 13.0),
	Vector3(0.575, 0.177, 13.0), Vector3(0.455, 0.162, 12.0), Vector3(0.345, 0.209, 12.0),
]
## A step longer than this means the phone is really making the paint, not fetching it.
const SLOW_SECONDS: float = 0.2
## Time a fresh fire gets to leap up before the next paint stops everything again.
const LEAP_SECONDS: float = 0.11
const FADE_SECONDS: float = 0.4

## Once per run of the app: coming back from a night has nothing left to make.
static var done: bool = false

var _hills: Control = null
var _word: Label = null
var _lit: int = 0
var _leap: float = 1.0
var _slow: bool = false


## Hides `stage` until its paints are ready. Returns null when there is nothing to wait for.
static func before(stage: Node3D, host: Node) -> FirstFires:
	if done or DisplayServer.get_name() == "headless":
		return null
	var fires := FirstFires.new()
	host.add_child(fires)
	fires.kindle(stage)
	return fires


func _init() -> void:
	name = &"FirstFires"
	layer = 110


func _ready() -> void:
	add_child(NightVeil.sheet())
	_hills = Control.new()
	_hills.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hills.visible = false
	_hills.draw.connect(_draw_hills)
	add_child(_hills)
	_word = GateEntryStyle.make_label("gate.loading.kindling", 15, Paper.HANJI)
	_word.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_word.offset_top = -46.0
	_word.offset_bottom = -20.0
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hills.add_child(_word)


## Nothing behind the picture may be tapped.
func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func is_slow() -> bool:
	return _slow


func lit() -> int:
	return _lit


func kindle(stage: Node3D) -> void:
	var before_mode: Node.ProcessMode = stage.process_mode
	stage.visible = false
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	var tree: SceneTree = get_tree()
	# The picture first, or the wait would begin on an empty screen.
	for frame in 2:
		await tree.process_frame
	var camera: Camera3D = get_viewport().get_camera_3d()
	for shader: Shader in PAINTS:
		if not is_inside_tree():
			return
		var began: int = Time.get_ticks_usec()
		var speck: MeshInstance3D = _speck(shader, camera)
		await tree.process_frame
		await tree.process_frame
		if not is_inside_tree():
			return
		speck.queue_free()
		_lit += 1
		if float(Time.get_ticks_usec() - began) / 1000000.0 > SLOW_SECONDS:
			_slow = true
		if _slow:
			await _let_leap(tree)
	done = true
	if not is_inside_tree():
		return
	stage.process_mode = before_mode
	stage.visible = true
	# The stage itself comes up behind the picture.
	for frame in 3:
		await tree.process_frame
	finished.emit()
	var gone: Tween = create_tween()
	for sheet: Node in get_children():
		gone.parallel().tween_property(sheet, "modulate:a", 0.0, FADE_SECONDS)
	gone.chain().tween_callback(queue_free)


## A grain of the paint, right before the camera: enough for the phone to have to make it.
func _speck(shader: Shader, camera: Camera3D) -> MeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = shader
	var speck := MeshInstance3D.new()
	speck.mesh = QuadMesh.new()
	speck.material_override = paint
	speck.extra_cull_margin = 100.0
	add_child(speck)
	if camera != null:
		speck.global_transform = camera.global_transform * Transform3D(
			Basis.from_scale(Vector3.ONE * 0.01), Vector3(0.0, 0.0, -5.0))
	return speck


func _let_leap(tree: SceneTree) -> void:
	_hills.visible = true
	var began: int = Time.get_ticks_msec()
	_leap = 0.0
	while _leap < 1.0 and is_inside_tree():
		_leap = minf(float(Time.get_ticks_msec() - began) / 1000.0 / LEAP_SECONDS, 1.0)
		_hills.queue_redraw()
		await tree.process_frame


## The picture covers the screen from its middle, so the beacons have to be put where it puts them.
static func spot(place: Vector3, screen: Vector2) -> Vector2:
	var whole: Vector2 = NightVeil.PICTURE.get_size()
	whole *= maxf(screen.x / whole.x, screen.y / whole.y)
	return (screen - whole) * 0.5 + whole * Vector2(place.x, place.y)


func _draw_hills() -> void:
	for index in PLACES.size():
		var foot: Vector2 = spot(PLACES[index], _hills.size)
		var wide: float = PLACES[index].z
		var burning: bool = index < _lit
		if burning and index == _lit - 1:
			wide *= 1.0 + 0.35 * sin(_leap * PI)
		if burning:
			var heart: Vector2 = foot - Vector2(0.0, wide * 0.72)
			for ring in 6:
				_hills.draw_circle(heart, wide * (1.15 - 0.17 * ring), Color(1.0, 0.62, 0.25, 0.05))
		var far: float = clampf((PLACES[index].z - 12.0) / 15.0, 0.0, 1.0)
		var colour: Color = Color.WHITE if burning \
			else Color(0.36, 0.38, 0.62).lerp(Color(0.6, 0.6, 0.85), far)
		_hills.draw_texture_rect(LIT if burning else COLD,
			Rect2(foot - Vector2(wide * 0.5, wide * 0.97), Vector2.ONE * wide), false, colour)
