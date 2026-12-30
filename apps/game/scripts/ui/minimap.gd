class_name Minimap
extends Control

## The whole place in the corner of the screen: where the hero is and what is left to do.
##
## The map is about ten screens large. Arrows on the ground and at the edge of the screen were in the
## way of the fight, so this alone says where to go: the next place blinks, and a line of dots runs
## to it from the hero.

const WIDE: float = 118.0
const TALL: float = WIDE * 1180.0 / 1900.0
const SHADER: Shader = preload("res://shaders/minimap.gdshader")
const INK: Color = Paper.INK
const FOE: Color = Color(0.78, 0.12, 0.14, 0.95)
const LIT: Color = Color(1.0, 0.62, 0.24)
const REDRAW: float = 1.0 / 20.0
## How often the next place blinks in a second, and how large it swells.
const BLINK: float = 1.25
const SWELL: float = 9.6
const DOTS: float = 6.0
const FONT: Font = preload("res://assets/third_party/fonts/Galmuri11-Bold-Multilingual.tres")

## What is on it: `{at, sign, tint, wanted, done, name}`. The wanted one blinks. A name is written
## beside it only where there are two to choose from.
var marks: Array[Dictionary] = []
var foes: PackedVector2Array = PackedVector2Array()
var hero: Vector2 = Vector2.ZERO
## Written beside the hero, only while the map is being explained.
var hero_name: String = ""
var view: Rect2 = Rect2()

## How much of the paper is there. Under a hero in the corner the map turns thin, but where to go
## stays: nothing else says it.
var thin: float = 1.0:
	set(value):
		thin = value
		_ground.modulate.a = value

var _facing: float = -PI * 0.5
var _last: Vector2 = Vector2.ZERO
var _ground: ColorRect = null
var _marks: Control = null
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
	_marks.draw_rect(seen, Color(1.0, 1.0, 1.0, 0.1 * thin))
	_marks.draw_rect(seen, Color(1.0, 1.0, 1.0, 0.45 * thin), false, 1.0)
	Paper.brushed_frame(_marks.get_canvas_item(), Rect2(Vector2.ZERO, _marks.size), Color(INK, INK.a * thin), 1.8, 6)
	for mark: Dictionary in marks:
		if mark.get("wanted", false):
			_draw_way(spot(hero), spot(mark["at"]))
	for foe: Vector2 in foes:
		_marks.draw_circle(spot(foe), 1.3, FOE)
	for mark: Dictionary in marks:
		_draw_mark(mark)
	for mark: Dictionary in marks:
		if mark.has("name"):
			_write(str(mark["name"]), spot(mark["at"]))
	var at: Vector2 = spot(hero)
	var way := Vector2.from_angle(_facing)
	var side: Vector2 = way.orthogonal()
	if not hero_name.is_empty():
		_write(hero_name, at)
	for layer: Array in [[7.4, 5.4, INK], [5.6, 3.7, Paper.PULP]]:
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
	if mark["sign"] == WaySigns.Mark.CHEST:
		# The chest itself, on no coin: it is something to take, not somewhere to go.
		WaySigns.stamp(_marks, mark["sign"], at, 15.0)
		return
	var large: float = 5.2
	if mark.get("wanted", false):
		# On, then off: a swell and a ring that leaves it, then a rest with a pale face.
		var beat: float = fposmod(_clock * BLINK, 1.0)
		var on: float = pow(maxf(cos(beat * TAU), 0.0), 0.6)
		large = lerpf(5.6, SWELL, on)
		tint = tint.lerp(Paper.PULP, 0.6 * (1.0 - on))
		_marks.draw_arc(at, SWELL + 9.0 * beat, 0.0, TAU, 28, Color(Paper.VERMILION, 0.95 * (1.0 - beat)), 2.2, true)
		_marks.draw_circle(at, large + 2.6, Color(Paper.VERMILION, on))
	_marks.draw_circle(at, large + 1.2, INK)
	_marks.draw_circle(at, large, tint)
	if mark["sign"] == WaySigns.Mark.BEACON:
		# Fire in the colours of fire. In ink alone it was taken for a drop of water.
		Cutout.flame(_marks.get_canvas_item(), at + Vector2(0.0, large * 0.72), large * 1.5, large * 1.15,
			int(_clock * 6.0))
	else:
		WaySigns.stamp(_marks, mark["sign"], at, large * 1.9)


## Dots that walk from the hero to where the way leads.
func _draw_way(from: Vector2, to: Vector2) -> void:
	var length: float = from.distance_to(to)
	var way: Vector2 = from.direction_to(to)
	var along: float = 9.0 + fposmod(_clock * 9.0, DOTS)
	while along < length - 8.0:
		_marks.draw_circle(from + way * along, 1.7, INK)
		_marks.draw_circle(from + way * along, 1.0, Paper.PULP)
		along += DOTS


## The name of a place next to its gate, turned towards the middle so it stays on the paper.
func _write(word: String, at: Vector2) -> void:
	const TALL_LETTERS: int = 9
	var wide: float = FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TALL_LETTERS).x
	var x: float = clampf(at.x - wide * 0.5, 3.0, _marks.size.x - wide - 3.0)
	var y: float = at.y + 20.0 if at.y < _marks.size.y * 0.5 else at.y - 12.0
	_marks.draw_string_outline(FONT, Vector2(x, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TALL_LETTERS, 4, Paper.PULP)
	_marks.draw_string(FONT, Vector2(x, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TALL_LETTERS, INK)
