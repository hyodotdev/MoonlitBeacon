class_name Minimap
extends Control

## The whole place in the corner of the screen: where the hero is and what is left to do.
##
## The map is five screens large. An arrow at the edge says which way to go, but not how far, nor
## what lies in between, and arrows on the ground were in the way of the fight. This is looked at
## when it is wanted.

const WIDE: float = 112.0
const TALL: float = WIDE * 1180.0 / 1900.0
const SHADER: Shader = preload("res://shaders/minimap.gdshader")
const EDGE: Color = Color(0.98, 0.84, 0.56, 0.9)
const INK: Color = Color(0.1, 0.08, 0.2)
const FOE: Color = Color(1.0, 0.36, 0.5, 0.9)
const LIT: Color = Color(1.0, 0.62, 0.24)
const REDRAW: float = 1.0 / 20.0

## What is on it: `{at, sign, tint, wanted}`. The wanted one calls.
var marks: Array[Dictionary] = []
var foes: PackedVector2Array = PackedVector2Array()
var hero: Vector2 = Vector2.ZERO
var view: Rect2 = Rect2()

var _facing: float = -PI * 0.5
var _last: Vector2 = Vector2.ZERO
var _ground: ColorRect = null
var _marks: Control = null
var _frame: StyleBoxFlat = StyleBoxFlat.new()
var _clock: float = 0.0
var _wait: float = 0.0


func _init() -> void:
	name = "Minimap"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDE, TALL)
	size = custom_minimum_size
	_ground = ColorRect.new()
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground.size = size
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter("size", size)
	_ground.material = paint
	add_child(_ground)
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.size = size
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	_frame.draw_center = false
	_frame.set_border_width_all(2)
	_frame.border_color = EDGE
	_frame.set_corner_radius_all(8)
	_frame.shadow_color = Color(INK, 0.55)
	_frame.shadow_size = 2


## Take over the ground of another place.
func show_room(room: Room) -> void:
	var floor_paint: ShaderMaterial = room.floor_paint()
	if floor_paint == null:
		return
	var paint: ShaderMaterial = _ground.material as ShaderMaterial
	for piece: String in ["ground_tex", "road_tex", "water_tex", "road_mask", "water_mask"]:
		paint.set_shader_parameter(piece, floor_paint.get_shader_parameter(piece))
	paint.set_shader_parameter("margin",
		Vector2.ONE * Room.FLOOR_MARGIN / (Room.MAP + Vector2.ONE * Room.FLOOR_MARGIN * 2.0))


func follow(at: Vector2, seen: Rect2) -> void:
	if at.distance_squared_to(_last) > 9.0:
		_facing = lerp_angle(_facing, (at - _last).angle(), 0.5)
		_last = at
	hero = at
	view = seen


func _process(delta: float) -> void:
	_clock += delta
	_wait -= delta
	if _wait <= 0.0:
		_wait = REDRAW
		_marks.queue_redraw()


## A point of the place, on this map.
func spot(at: Vector2) -> Vector2:
	return (at / Room.MAP * _marks.size).clamp(Vector2.ONE * 5.0, _marks.size - Vector2.ONE * 5.0)


func _draw_marks() -> void:
	var share: Vector2 = _marks.size / Room.MAP
	var seen := Rect2(view.position * share, view.size * share).intersection(
		Rect2(Vector2.ONE * 2.0, _marks.size - Vector2.ONE * 4.0))
	_marks.draw_rect(seen, Color(1.0, 1.0, 1.0, 0.1))
	_marks.draw_rect(seen, Color(1.0, 1.0, 1.0, 0.45), false, 1.0)
	_marks.draw_style_box(_frame, Rect2(Vector2.ZERO, _marks.size))
	for foe: Vector2 in foes:
		_marks.draw_circle(spot(foe), 1.3, FOE)
	for mark: Dictionary in marks:
		_draw_mark(mark)
	var at: Vector2 = spot(hero)
	var way := Vector2.from_angle(_facing)
	var side: Vector2 = way.orthogonal()
	for layer: Array in [[7.4, 5.4, INK], [5.6, 3.7, Color(0.62, 0.95, 1.0)]]:
		_marks.draw_colored_polygon(PackedVector2Array([at + way * float(layer[0]),
			at - way * float(layer[0]) * 0.62 + side * float(layer[1]), at - way * float(layer[0]) * 0.2,
			at - way * float(layer[0]) * 0.62 - side * float(layer[1])]), layer[2])


func _draw_mark(mark: Dictionary) -> void:
	var at: Vector2 = spot(mark["at"])
	var tint: Color = mark["tint"]
	if mark.get("done", false):
		# Lit already: a small flame, and nothing more to do there.
		_marks.draw_circle(at, 3.2, INK)
		_marks.draw_circle(at, 2.2, LIT)
		return
	var large: float = 5.2
	if mark.get("wanted", false):
		var beat: float = fposmod(_clock * 0.9, 1.0)
		_marks.draw_arc(at, 5.0 + 8.0 * beat, 0.0, TAU, 24, Color(tint, 0.9 * (1.0 - beat)), 1.5, true)
		large = 6.4
	_marks.draw_circle(at, large + 1.2, INK)
	_marks.draw_circle(at, large, tint)
	BeaconCompass.stamp_sign(_marks, mark["sign"], at, large * 1.9)
