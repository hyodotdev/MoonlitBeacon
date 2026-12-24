class_name MoonRabbits
extends MeshInstance3D
## The old story of the moon rabbits, far away on the last ridge of the title: under the cinnamon
## tree a big one and a small one pound rice in turn, and at every blow a little flour flies up.
##
## Nothing but a faint shadow on the light of the rising moon. The pieces come from one sheet
## (`tools/build_paper_pieces.py`) and lie in one mesh, laid anew every frame from the back to the
## front, so the whole play is a single thing to draw.

const SHEET: Texture2D = preload("res://assets/custom/ui/paper/moon_rabbits.svg")
const PLAY_SHADER: Shader = preload("res://shaders/stage/soft.gdshader")
## Where a piece was on the sheet it was drawn on (512 across), and where it lies on the sheet.
const PIECES: Dictionary = {
	"tree": [Rect2(0, 60, 260, 370), Vector2(0, 0)],
	"crown": [Rect2(60, 10, 330, 190), Vector2(430, 0)],
	"body": [Rect2(110, 250, 150, 166), Vector2(430, 200)],
	"head": [Rect2(160, 190, 110, 96), Vector2(590, 200)],
	"ear": [Rect2(170, 110, 60, 112), Vector2(710, 200)],
	"arm": [Rect2(200, 282, 100, 34), Vector2(780, 200)],
	"mortar": [Rect2(236, 292, 130, 124), Vector2(780, 0)],
	"pestle": [Rect2(260, 130, 50, 220), Vector2(920, 0)],
	"cake": [Rect2(250, 290, 90, 40), Vector2(780, 130)],
	"strand": [Rect2(280, 300, 30, 60), Vector2(880, 130)],
	"log": [Rect2(360, 370, 100, 50), Vector2(780, 250)],
	"star": [Rect2(0, 0, 40, 40), Vector2(900, 250)],
}
const DRAWN: float = 512.0
## Seconds from one blow of the big rabbit to its next. The small one strikes in between.
const BEAT: float = 1.5
const FLOOR := Vector2(195.0, 404.0)
const SHOULDER := Vector2(206.0, 299.0)
const NECK := Vector2(200.0, 274.0)
const EAR := Vector2(196.0, 214.0)
const HAND := Vector2(286.0, 299.0)
const MORTAR := Vector2(301.0, 312.0)
const SMALL: float = 0.7
const SPARKS: int = 9

var _paper: ImmediateMesh = null
var _clock: float = 0.0


func _init(place: Vector2, radius: float) -> void:
	_paper = ImmediateMesh.new()
	mesh = _paper
	scale = Vector3.ONE * radius
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Laid anew every frame: the box never has to be asked for.
	custom_aabb = AABB(Vector3(-2.0, -4.0, -0.1), Vector3(4.0, 6.0, 0.2))
	var paint := ShaderMaterial.new()
	paint.shader = PLAY_SHADER
	paint.set_shader_parameter("kind", 4)
	paint.render_priority = -4
	paint.set_shader_parameter("sheet", SHEET)
	paint.set_shader_parameter("grain", Paper.GRAIN)
	paint.set_shader_parameter("moon", place)
	paint.set_shader_parameter("moon_size", radius)
	material_override = paint
	play(BEAT * 0.45)


## How high a pestle is, 0 in the mortar to 1: a slow haul, a breath at the top, a drop.
static func lift(part: float) -> float:
	if part < 0.08:
		return 0.0
	if part < 0.68:
		return smoothstep(0.08, 0.68, part)
	if part < 0.86:
		return 1.0
	return 1.0 - pow((part - 0.86) / 0.14, 2.0)


func play(clock: float) -> void:
	_clock = clock
	var big: float = fposmod(clock / BEAT, 1.0)
	var small: float = fposmod(clock / BEAT + 0.5, 1.0)
	_paper.clear_surfaces()
	_paper.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_put("tree", Transform2D())
	_put("crown", _about(Vector2(150.0, 130.0), sin(clock * 0.8) * 0.018))
	_put("log", Transform2D())
	# A blow goes through the mortar as well.
	var blow: float = maxf(1.0 - big / 0.16, 0.0) + 0.6 * maxf(1.0 - small / 0.16, 0.0)
	var mortar: Transform2D = _about(Vector2(301.0, 412.0), 0.0, Vector2(1.0 + 0.05 * blow, 1.0 - 0.07 * blow))
	_put("mortar", mortar)
	_put("cake", mortar * _about(MORTAR, 0.0, Vector2(1.0 + 0.16 * blow, 1.0 - 0.45 * blow)))
	var turned := Transform2D(0.0, Vector2(-SMALL, SMALL), 0.0, Vector2(410.0 + FLOOR.x * SMALL, 380.0 - FLOOR.y * SMALL))
	_rabbit(true, small, turned, Vector2(26.0, -4.0), 0.62)
	_rabbit(false, big, Transform2D(), Vector2(-6.0, 0.0), 1.0)
	_sparks(big, 1.0)
	_sparks(small, 0.6)
	_paper.surface_end()


func _rabbit(little: bool, part: float, place: Transform2D, aside: Vector2, size: float) -> void:
	var up: float = lift(part)
	var hit: float = maxf(1.0 - part / 0.18, 0.0)
	# It rises on its toes with the pestle and comes down with its whole back.
	var body: Transform2D = _about(FLOOR, -0.10 * up + 0.13 * hit,
		Vector2(1.0 - 0.05 * up + 0.05 * hit, 1.0 + 0.09 * up - 0.07 * hit))
	if little:
		body = Transform2D(0.0, Vector2(0.0, -10.0 * sin(clampf((part - 0.5) / 0.4, 0.0, 1.0) * PI))) * body
	body = place * body
	var head: Transform2D = body * _about(NECK, -0.12 * up + 0.16 * hit)
	# The ears are always a little late.
	var late: float = lift(fposmod(part - 0.07, 1.0))
	var flop: float = 0.34 * (up - late) * 3.0
	var pestle := Transform2D(lerpf(0.05, -0.05, up) * (-1.0 if little else 1.0),
		Vector2(size, size), 0.0, MORTAR + aside + Vector2(0.0, 22.0 - 88.0 * up * size))
	var held: Transform2D = pestle * Transform2D(0.0, Vector2(-285.0, -345.0))
	var far_grip: Vector2 = held * Vector2(284.0, 196.0 if little else 214.0)
	var near_grip: Vector2 = held * Vector2(284.0, 250.0 if little else 262.0)
	_arm("arm", body, far_grip)
	_put("ear", head * _about(EAR, -0.42 - flop, Vector2(0.92, 0.94)))
	_put("body", body)
	_put("head", head)
	_put("ear", head * _about(EAR, -0.1 - flop * 0.8))
	if not little and up > 0.0 and part < 0.6:
		# The rice does not want to let go.
		var end: Vector2 = held * Vector2(285.0, 340.0)
		var long: float = MORTAR.y - end.y
		if long > 4.0:
			var thin: float = clampf(1.25 - long / 74.0, 0.0, 1.0)
			if thin > 0.12:
				_put("strand", Transform2D(0.0, Vector2(thin, long / 56.0), 0.0,
					Vector2(end.x - 295.0 * thin, end.y - 302.0 * long / 56.0)))
	_put("pestle", held)
	_arm("arm", body, near_grip)


## An arm from the shoulder to where the hand has to be.
func _arm(name_of: String, body: Transform2D, grip: Vector2) -> void:
	var there: Vector2 = body.affine_inverse() * grip - SHOULDER
	var rest: Vector2 = HAND - SHOULDER
	var long: float = there.length() / rest.length()
	_put(name_of, body * _about(SHOULDER, there.angle() - rest.angle(), Vector2(long, 1.0)))


## Flour of stars, thrown up by a blow.
func _sparks(part: float, much: float) -> void:
	var since: float = part * BEAT
	if since > 0.75:
		return
	for index in SPARKS:
		var luck: float = fposmod(sin(float(index) * 12.9898 + much * 7.0) * 43758.5, 1.0)
		var side: float = (float(index) / float(SPARKS - 1) - 0.5) * 2.0
		var at: Vector2 = MORTAR + Vector2(side * (90.0 + 60.0 * luck) * since * 1.6,
			-(170.0 + 130.0 * luck) * since * much + 330.0 * since * since)
		var size: float = (0.34 + 0.4 * luck) * much * (1.0 - since / 0.75)
		_put("star", Transform2D(luck * 6.0 + since * 5.0, Vector2(size, size), 0.0, at)
			* Transform2D(0.0, Vector2(-20.0, -20.0)))


static func _about(pivot: Vector2, turn: float, size: Vector2 = Vector2.ONE) -> Transform2D:
	return Transform2D(turn, size, 0.0, pivot) * Transform2D(0.0, -pivot)


func _put(piece: String, how: Transform2D, shown: float = 1.0) -> void:
	var drawn: Rect2 = PIECES[piece][0]
	var lies: Vector2 = PIECES[piece][1]
	var whole: Vector2 = SHEET.get_size()
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		var at: Vector2 = (how * (drawn.position + drawn.size * corner)) / (DRAWN * 0.5) - Vector2.ONE
		_paper.surface_set_color(Color(1.0, 1.0, 1.0, shown))
		_paper.surface_set_uv((lies + drawn.size * corner) / whole)
		_paper.surface_add_vertex(Vector3(at.x, -at.y, 0.0))
