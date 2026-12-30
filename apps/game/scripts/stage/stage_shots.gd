class_name StageShots
extends Node3D
## Everything that flies, in the 3D view.
##
## The rules move it along the floor. Here it goes at the height of a belt (`Flight.HEIGHT`) with its
## shadow under it, hides behind whoever stands in front and shines through from behind, so that how
## far away it is reads as in any 3D game. One drawing for each shape, however many there are.

const SHOT_SHADER: Shader = preload("res://shaders/stage/shot.gdshader")
const EDGE_SHADER: Shader = preload("res://shaders/stage/edge.gdshader")
const GLOW_SHADER: Shader = preload("res://shaders/stage/glow.gdshader")
const MoonArrow := preload("res://scripts/actors/moon_arrow.gd")
const MoonMissile := preload("res://scripts/actors/moon_missile.gd")
const MoonBolt := preload("res://scripts/actors/moon_bolt.gd")
## The line round what hurts.
const DARK: Color = Color(0.16, 0.05, 0.22)
## The kinds of light in `glow.gdshader` that shots need.
enum Glow { SOFT = 0, TAIL = 2, HALO = 3 }
const MOST_GLOWS: int = 640
## The great shield of a finisher hangs so high: over the crown, and still inside the picture.
const GREAT_UP: float = 136.0
const MOST_ALARMS: int = 300
## The shapes the night throws, and how many of each are ready.
const HOSTILE: Dictionary = {"orb": 280, "burr": 120, "rocket": 12}
const OWN: Dictionary = {
	Hero.AttackProfile.WARDEN: "crescent", Hero.AttackProfile.DANCER: "petals",
	Hero.AttackProfile.KEEPER: "shell", Hero.AttackProfile.KNIGHT: "needle",
	Hero.AttackProfile.ECLIPSE: "ring", Hero.AttackProfile.SAGE: "star",
}
## What goes round each hero once the moon ring is found.
const GUARDS: Dictionary = {
	Hero.AttackProfile.WARDEN: "sword", Hero.AttackProfile.DANCER: "fan",
	Hero.AttackProfile.KEEPER: "lantern", Hero.AttackProfile.KNIGHT: "shield",
	Hero.AttackProfile.ECLIPSE: "dark_moon", Hero.AttackProfile.SAGE: "star",
}
## Those that do not take the colour of the hero's own shots: white steel would be a white blot, so the
## shields wear the blue of the cape, and a lantern burns warm.
const GUARD_TONES: Dictionary = {"shield": Color(0.36, 0.55, 1.0), "lantern": Color(1.0, 0.46, 0.14)}
const GUARD_SIZE: float = 0.7
const OWN_MOST: int = 96
## Shapes that turn like a wheel as they fly; the others go point first.
const WHEELS: PackedStringArray = ["crescent", "petals", "ring", "star"]
const SMALL: float = 0.56
const LARGE: float = 0.92
const ROCKET: float = 0.8
const OWN_LIGHT: float = 0.45
const OWN_SIZE: float = 0.62
## The colours of `BulletField.Tint`, deep enough for a lit body.
const TINTS: Array[Color] = [
	Color(1.0, 0.08, 0.36), Color(1.0, 0.2, 0.14), Color(1.0, 0.1, 0.56), Color(0.82, 0.08, 0.95), Color(1.0, 0.05, 0.26),
]
## A shot that will hit unless the hero moves says so this many seconds before.
const WARNS: float = 0.75
const ALERT: Color = Color(1.0, 0.92, 0.35)
## So many on the screen hush the floor.
const MANY: float = 14.0
## The floor is never louder than this: it is night.
const HUSH_LEAST: float = 0.45
## How near the hero a shot must be for a tree in front of it to give way.
const WATCHED: float = 190.0
const GOLD: Color = Color(1.0, 0.74, 0.3)

class Batch:
	var mesh: MultiMesh = null
	var used: int = 0

	func put(at: Transform3D, color: Color) -> void:
		if used >= mesh.instance_count or color.a <= 0.01:
			return
		mesh.set_instance_transform(used, at)
		mesh.set_instance_custom_data(used, color)
		used += 1

var shadows: StageSpots = null

var guard: String = "star"
var guard_tone: Color = Color.WHITE
var _shapes: Dictionary = {}
var _glows: MultiMesh = null
var _glows_used: int = 0
## Light of what can hurt: it shines through a tree or a body that hides the shot itself.
var _alarms: MultiMesh = null
var _alarms_used: int = 0
var _tails: MultiMesh = null
var _tails_used: int = 0
## How busy the air is, 0 to 1, slowly followed: the floor goes quiet with it.
var pressure: float = HUSH_LEAST
var _flying: int = 0
## Where the shots are that a hero has to watch. Nothing may stand in front of them.
var close: PackedVector2Array = PackedVector2Array()
var _facing: Basis = Basis.IDENTITY
var _clock: float = 0.0


func _ready() -> void:
	for shape: String in HOSTILE:
		_shapes[shape] = _batch(shape, HOSTILE[shape], true)
	_facing = Basis(Vector3.RIGHT, PI * 0.5 - StageSpace.PITCH)
	_glows = _soft(Glow.SOFT, MOST_GLOWS)
	_alarms = _soft(Glow.HALO, MOST_ALARMS)
	_tails = _soft(Glow.TAIL, MOST_ALARMS)


func _soft(kind: Glow, most: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	many.mesh = plane
	many.instance_count = most
	many.visible_instance_count = 0
	var paint := ShaderMaterial.new()
	paint.shader = GLOW_SHADER
	paint.set_shader_parameter("kind", int(kind))
	paint.render_priority = 6
	_show(many, paint)
	return many


## A shape the hero of this night shoots.
func prepare(shape: String) -> void:
	if not _shapes.has(shape):
		_shapes[shape] = _batch(shape, OWN_MOST, false)


func _batch(shape: String, most: int, hostile: bool) -> Batch:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	# The corners have their own colours, and the old graphics path loses them without this one.
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = ShotShapes.of(shape)
	many.instance_count = most
	for index in most:
		many.set_instance_color(index, Color.WHITE)
	many.visible_instance_count = 0
	_show(many, paint_for(hostile))
	var batch := Batch.new()
	batch.mesh = many
	return batch


## What a shot is painted with: its body and the line round it.
static func paint_for(hostile: bool) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = SHOT_SHADER
	paint.set_shader_parameter("heart", 1.0 if hostile else 0.0)
	var edge := ShaderMaterial.new()
	edge.shader = EDGE_SHADER
	edge.set_shader_parameter("kind", 2)
	edge.set_shader_parameter("ink", DARK)
	edge.set_shader_parameter("width", 0.075 if hostile else 0.05)
	edge.set_shader_parameter("own_light", 0.0 if hostile else 0.55)
	paint.next_pass = edge
	return paint


func _show(many: MultiMesh, paint: Material) -> void:
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.material_override = paint
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.custom_aabb = AABB(Vector3(-200.0, -5.0, -200.0), Vector3(400.0, 40.0, 400.0))
	add_child(shown)


func begin(delta: float) -> void:
	_clock += delta
	_glows_used = 0
	_alarms_used = 0
	_tails_used = 0
	_flying = 0
	close.clear()
	for shape: String in _shapes:
		(_shapes[shape] as Batch).used = 0


## Draw one of each, unseen, so that no fight waits for its paint.
func warm_up(at: Vector2) -> void:
	for shape: String in _shapes:
		(_shapes[shape] as Batch).put(Transform3D(Basis.from_scale(Vector3.ONE * 0.001),
			StageSpace.place(at, 20.0)), Color.WHITE)
	_glow(at, 1.0, Color(1.0, 1.0, 1.0, 0.02))
	_alarm(at, 1.0, Color(1.0, 1.0, 1.0, 0.02))
	_tail_of(at, Vector2.RIGHT, 1.0, 1.0, Color(1.0, 1.0, 1.0, 0.02))


## `delta` moves what follows slowly.
func finish(delta: float) -> void:
	_tails.visible_instance_count = _tails_used
	pressure = move_toward(pressure, clampf(float(_flying) / MANY, HUSH_LEAST, 1.0), delta * 0.9)
	for shape: String in _shapes:
		var batch: Batch = _shapes[shape]
		batch.mesh.visible_instance_count = batch.used
	_glows.visible_instance_count = _glows_used
	_alarms.visible_instance_count = _alarms_used


## One shot over the point `at` of the floor.
## `up` is how high, `dive` how far its point is turned to the floor.
func put(shape: String, at: Vector2, way: Vector2, size: float, color: Color, roll: float = 0.0,
		up: float = Flight.HEIGHT, dive: float = 0.0) -> void:
	if not _shapes.has(shape):
		prepare(shape)
	var turned: Basis = Basis(Vector3.UP, StageSpace.turn(way))
	if WHEELS.has(shape):
		# A wheel leans towards the camera, or it would be seen from the side.
		turned = Basis(Vector3.RIGHT, 0.45) * Basis(Vector3.UP, StageSpace.turn(way) + roll)
	else:
		turned = turned * Basis(Vector3.RIGHT, 0.16 if dive == 0.0 else dive) * Basis(Vector3.BACK, roll)
	(_shapes[shape] as Batch).put(
		Transform3D(turned.scaled(Vector3.ONE * size), StageSpace.place(at, up)), color)
	# The higher, the wider and the fainter its shadow.
	var far: float = clampf((up - Flight.HEIGHT) / 160.0, 0.0, 1.0)
	shadows.put(StageSpace.place(at) + Vector3(0.05, 0.0, -0.03), Vector2(0.95, 0.75) * size * (1.0 + 0.5 * far),
		Color(0.0, 0.0, 0.0, 0.5 * color.a * (1.0 - 0.6 * far)))


## Soft light at a shot's height; `wide` in map pixels.
func _glow(at: Vector2, wide: float, color: Color, up: float = Flight.HEIGHT) -> void:
	if _glows_used >= MOST_GLOWS or color.a <= 0.01:
		return
	_glows.set_instance_transform(_glows_used, Transform3D(
		_facing.scaled(Vector3.ONE * wide / StageSpace.PIXELS), StageSpace.place(at, up)))
	_glows.set_instance_color(_glows_used, color)
	_glows_used += 1


func _alarm(at: Vector2, wide: float, color: Color, up: float = Flight.HEIGHT) -> void:
	if _alarms_used >= MOST_ALARMS or color.a <= 0.01:
		return
	_alarms.set_instance_transform(_alarms_used, Transform3D(
		_facing.scaled(Vector3.ONE * wide / StageSpace.PIXELS), StageSpace.place(at, up)))
	_alarms.set_instance_color(_alarms_used, color)
	_alarms_used += 1


## A streak of light that ends in the shot.
func _tail_of(at: Vector2, way: Vector2, long: float, wide: float, color: Color) -> void:
	if _tails_used >= MOST_ALARMS or color.a <= 0.01:
		return
	var turned: Basis = _facing * Basis(Vector3.UP, -way.angle())
	_tails.set_instance_transform(_tails_used, Transform3D(
		turned * Basis.from_scale(Vector3(long, 1.0, wide) / StageSpace.PIXELS),
		StageSpace.place(at - way * long * 0.5, Flight.HEIGHT)))
	_tails.set_instance_color(_tails_used, color)
	_tails_used += 1


## Will it hit a hero who stays where they are, and how soon: 0 no, towards 1 now.
static func threat(at: Vector2, velocity: Vector2, hero: Vector2) -> float:
	var speed: float = velocity.length_squared()
	if speed < 1.0:
		return 0.0
	var ahead: float = (hero - at).dot(velocity) / speed
	if ahead < -0.05 or ahead > WARNS:
		return 0.0
	return 1.0 - maxf(ahead, 0.0) / WARNS \
		if Flight.inside(at + velocity * ahead, hero, Flight.HERO_REACH * 1.15) else 0.0


func _heed(at: Vector2, velocity: Vector2, hero: Vector2) -> float:
	_flying += 1
	if at.distance_squared_to(hero) < WATCHED * WATCHED:
		close.append(at)
	return threat(at, velocity, hero)


## The next shot of a spirit, growing round the body along the very way it will fly. `reach` is how
## far out it hangs, sideways and up and down. Just before it goes it is drawn in, like a string.
func bud(at: Vector2, angle: float, much: float, size: float, reach: Vector2, heavy: bool) -> void:
	var way: Vector2 = Vector2.from_angle(angle)
	var grown: float = 1.0 - pow(1.0 - clampf(much * 1.25, 0.0, 1.0), 2.0)
	var pulled: float = smoothstep(0.8, 1.0, much)
	var shiver: float = sin(_clock * 46.0 + angle * 5.0) * 1.6 * much * much
	var from: Vector2 = at + way * reach * lerpf(0.78 + 0.22 * grown, 0.74, pulled) \
		+ way.orthogonal() * shiver
	var large: float = (LARGE * 0.56 if heavy else SMALL * 0.9) * size * grown * (1.0 + 0.12 * pulled)
	put("burr" if heavy else "orb", from, way, large, TINTS[0].lerp(ALERT, 0.5 * pulled))
	_alarm(from, 26.0 * size * grown, Color(TINTS[0], 0.4 * much))


func follow_bullets(field: BulletField, hero: Vector2) -> void:
	var lead: float = Engine.get_physics_interpolation_fraction() \
		/ float(Engine.physics_ticks_per_second) * HostilePace.value
	for index in field._pos.size():
		var velocity: Vector2 = field._vel[index]
		var at: Vector2 = field._pos[index] + velocity * lead
		var color: Color = TINTS[field._tint[index]]
		var there: float = clampf(field._range_left[index] / BulletField.FADE_DISTANCE, 0.0, 1.0)
		var fresh: float = clampf(field._age[index] * 7.0, 0.35, 1.0)
		var way: Vector2 = velocity.normalized()
		color.a = there
		if field._missile[index] == 1:
			var shake: float = sin(_clock * 17.0 + float(index)) * 0.12
			_heed(at, velocity * HostilePace.value, hero)
			put("rocket", at, way, ROCKET * fresh, Color(1.0, 0.1, 0.24, there), shake)
			_exhaust(at, way, index, there)
			continue
		var soon: float = _heed(at, velocity * HostilePace.value, hero)
		var flash: float = soon * (0.5 + 0.5 * sin(_clock * 34.0))
		var beat: float = 1.0 + 0.05 * sin(_clock * 11.0 + float(index) * 1.7) + 0.22 * flash
		put("orb", at, way, SMALL * fresh * beat, color.lerp(ALERT, 0.55 * flash))
		# The light comes up only once they have drawn apart, or a ring just thrown would hide whoever threw it.
		var lit: float = there * smoothstep(0.22, 0.6, field._age[index])
		_tail_of(at, way, 30.0 * minf(field._age[index] * 3.0, 1.0), 11.0, Color(color, 0.85 * lit))
		_alarm(at, 34.0 + 22.0 * soon, Color(color.lerp(ALERT, flash), (0.6 + 0.4 * soon) * lit))


## The fire and the puffs a missile leaves behind.
func _exhaust(at: Vector2, way: Vector2, index: int, there: float) -> void:
	_alarm(at, 58.0, Color(1.0, 0.12, 0.26, 0.7 * there))
	for step in 5:
		var far: float = 13.0 + float(step) * 7.0 + fmod(_clock * 40.0 + float(index) * 3.0, 7.0)
		var left: float = 1.0 - far / 52.0
		_glow(at - way * far, 9.0 + far * 0.22,
			Color(Color(1.0, 0.86, 0.5).lerp(Color(1.0, 0.4, 0.55), 1.0 - left), 0.85 * left * there))


## Seconds that this picture is behind the last tick, for what the rules move in steps.
static func _behind() -> float:
	return (1.0 - Engine.get_physics_interpolation_fraction()) / float(Engine.physics_ticks_per_second)


func follow_bolt(bolt: MoonBolt, hero: Vector2) -> void:
	var at: Vector2 = bolt.global_position - bolt.heading() * bolt.pace() * _behind() * HostilePace.value
	var there: float = bolt.shown()
	var soon: float = _heed(at, bolt.heading() * bolt.pace() * HostilePace.value, hero)
	var flash: float = soon * (0.5 + 0.5 * sin(_clock * 34.0))
	var color := Color(TINTS[0].lerp(ALERT, 0.55 * flash), there)
	var grown: float = lerpf(0.6, 1.0, smoothstep(0.0, 0.25, bolt.age()))
	put("burr", at, bolt.heading(), LARGE * grown * (1.0 + 0.15 * flash), color, 0.0)
	# As with the small ones, no light while a whole volley still sits on one spot.
	var lit: float = there * smoothstep(0.25, 0.65, bolt.age())
	_tail_of(at, bolt.heading(), 58.0 * grown, 20.0, Color(TINTS[0], 0.9 * lit))
	_alarm(at, 60.0 + 24.0 * soon, Color(color, 0.8 * lit))


func follow_arrow(arrow: MoonArrow) -> void:
	var way: Vector2 = arrow.heading()
	var at: Vector2 = arrow.global_position - way * arrow.speed * _behind() + way.orthogonal() * arrow.sway()
	var shape: String = OWN[arrow.attack_profile]
	var tone: Color = _own_tone(arrow.profile_primary, arrow.awakened)
	var size: float = OWN_SIZE * minf(arrow.largeness(), 1.9)
	var there: float = arrow.shown()
	var roll: float = arrow.age() * (13.0 if WHEELS.has(shape) else 6.0)
	put(shape, at, way, size, Color(tone, there), roll)
	# The hero's own light stays behind what can hurt, and does not cover the hero as it leaves.
	var gone: float = there * clampf(arrow.age() * 5.0, 0.0, 1.0)
	_glow(at, 40.0 * size / OWN_SIZE, Color(tone, OWN_LIGHT * gone))
	_tail(arrow.trail(), at, way, tone, size, OWN_LIGHT * gone)


func follow_volley(volley: MoonMissile) -> void:
	var tone: Color = _own_tone(volley.profile_primary, volley.awakened)
	var size: float = 0.46 + 0.02 * float(clampi(volley.upgrade_rank, 0, 10))
	for lane: Array in volley.flying():
		put("firework", lane[0], lane[1], size, Color(tone, 1.0), float(lane[2]) * 5.0)
		_glow(lane[0], 34.0, Color(tone, OWN_LIGHT))
		_tail(lane[3], lane[0], lane[1], tone, size, OWN_LIGHT)


## What circles the hero. Each kind has its own way of going round.
func follow_guards(ring: MoonRing, hero: Vector2) -> void:
	var ahead: float = ring.pace() * Engine.get_physics_interpolation_fraction() \
		/ float(Engine.physics_ticks_per_second)
	var size: float = GUARD_SIZE * (1.18 if ring.evolved else 1.0)
	for index in ring.visible_count():
		var off: Vector2 = ring.spot(index, ahead)
		var before: Vector2 = ring.spot(index, ahead - 0.34)
		var way: Vector2 = (off - before).normalized()
		var spin: float = 0.0
		match guard:
			"sword", "shield":
				way = off.normalized()
			"fan":
				way = off.normalized()
				spin = 0.55 * sin(_clock * 6.0 + float(index) * 1.4)
			"star":
				spin = _clock * 3.0
			"lantern", "dark_moon":
				way = Vector2.DOWN
				spin = 0.16 * sin(_clock * 5.0 + float(index) * 2.0)
		var come: float = ring.arrived(index)
		if come < 1.0:
			if come > 0.0:
				_bring_guard(ring.gift_from, hero + off, come, way, size, spin)
			continue
		var grown: float = ring.grown(index)
		put(guard, hero + off, way, size * (grown + 0.7 * sin(PI * grown)), Color(guard_tone, 1.0), spin)
		_glow(hero + off, 30.0 * size / GUARD_SIZE, Color(guard_tone, 0.3))
		_glow(hero + before, 15.0, Color(guard_tone, 0.22))

	# One that was used up goes on through whoever ran into it, grows and is gone.
	for shard: MoonRing.Shard in ring.shards:
		var over: float = clampf(shard.age / MoonRing.SHARD_LIFE, 0.0, 1.0)
		put(guard, shard.at, shard.way, size * (1.25 + 0.75 * over), Color(guard_tone, 1.0 - over * over), over * 9.0)
		_tail_of(shard.at, shard.way, 54.0 * (1.0 - over), 24.0, Color(guard_tone, 0.9 * (1.0 - over)))
		_glow(shard.at, 40.0 + 40.0 * over, Color(guard_tone.lerp(Color.WHITE, 0.45), 0.8 * (1.0 - over)))


## One on its way from a chest to its place in the circle: up in a bow, turning over, with a tail of light.
func _bring_guard(from: Vector2, to: Vector2, come: float, way: Vector2, size: float, spin: float) -> void:
	var over: float = come * come * (3.0 - 2.0 * come)
	var at: Vector2 = from.lerp(to, over)
	var up: float = lerpf(ChestToss.RIM, Flight.HEIGHT, over) + ChestToss.BOW * 4.0 * over * (1.0 - over)
	var large: float = size * lerpf(0.55, 1.0, minf(come * 2.0, 1.0)) * (1.0 + 0.35 * sin(PI * come))
	put(guard, at, way, large, Color(guard_tone, 1.0), spin + TAU * (1.0 - over), up)
	_glow(at, 40.0, Color(guard_tone, 0.55), up)
	_glow(from.lerp(to, maxf(over - 0.12, 0.0)), 24.0, Color(guard_tone, 0.35), up)


## A finisher: what circled the hero, thrown. The dearer the hero, the more there is to see.
func follow_storm(storm: BladeStorm) -> void:
	match guard:
		"fan":
			_show_ribbons(storm)
		"lantern":
			_show_fires(storm)
		"shield":
			_show_bulwark(storm)
		"dark_moon":
			_show_eclipse(storm)
		"star":
			_show_star_map(storm)
	for piece: BladeStorm.Piece in storm.pieces:
		if piece.there <= 0.01:
			continue
		var pointed: bool = guard == "sword" or guard == "fan"
		var roll: float = piece.roll + (_clock * 5.0 if guard == "star" else 0.0)
		put(guard, piece.at, piece.way, GUARD_SIZE * piece.size, Color(guard_tone, piece.there), roll,
			piece.up, piece.dive if pointed else 0.0)
		_glow(piece.at, 44.0 * piece.size, Color(guard_tone, 0.42 * piece.there), piece.up)
		if piece.landed >= 0.0:
			# Light jumps out of the ground where it struck.
			var fresh: float = 1.0 - (storm.age - piece.landed) / 0.22
			if fresh > 0.0:
				_glow(piece.at, float(storm.style["radius"]) * (4.2 - 1.6 * fresh), Color(guard_tone, fresh), 6.0)
				_glow(piece.at, 46.0, Color(1.0, 1.0, 1.0, fresh), 14.0)
			continue
		if storm.is_rising():
			continue
		if float(storm.style.get("sky", 0.0)) > 0.0 and age_of(storm, piece) > 0.0:
			# The streak it draws down the sky.
			for step in 6:
				var over: float = 16.0 * float(step + 1)
				_glow(piece.at + Vector2(over * 0.16, 0.0), 30.0 - 3.4 * float(step),
					Color(guard_tone, 0.6 - 0.09 * float(step)), piece.up + over)


## Dancer: petals stream behind every fan.
func _show_ribbons(storm: BladeStorm) -> void:
	if storm.is_rising():
		return
	var hero: Vector2 = storm.heart_of_sweep()
	for piece: BladeStorm.Piece in storm.pieces:
		var off: Vector2 = piece.at - hero
		off.y /= MoonRing.SLANT
		for step in range(1, 6):
			var back: Vector2 = off.rotated(-0.13 * float(step)) * (1.0 - 0.035 * float(step))
			back.y *= MoonRing.SLANT
			var faint: float = piece.there * (0.75 - 0.13 * float(step))
			if step % 2 == 1:
				put("petals", hero + back, back.normalized(), 0.34 - 0.03 * float(step),
					Color(guard_tone.lerp(Color(1.0, 0.72, 0.9), 0.5), faint), _clock * 6.0 + float(step),
					piece.up + 3.0 * float(step))
			_glow(hero + back, 34.0 - 3.0 * float(step), Color(guard_tone, faint * 0.7), piece.up)


## Keeper: a pillar of fire where a lantern bursts, and embers thrown up from it.
func _show_fires(storm: BladeStorm) -> void:
	for piece: BladeStorm.Piece in storm.pieces:
		if piece.landed < 0.0:
			if not storm.is_rising():
				_glow(piece.at - piece.way * 9.0, 32.0, Color(1.0, 0.62, 0.2, 0.55), piece.up + 6.0)
			continue
		var share: float = clampf((storm.age - piece.landed) / BladeStorm.STAND, 0.0, 1.0)
		var tall: float = 96.0 * sin(PI * minf(share * 1.15 + 0.12, 1.0))
		for step in 7:
			var up: float = float(step) / 6.0
			var sway: float = 5.0 * up * sin(_clock * 17.0 + up * 5.0 + piece.angle)
			_glow(piece.at + Vector2(sway, 0.0), 58.0 - 38.0 * up,
				Color(1.0, 0.88 - 0.56 * up, 0.42 - 0.34 * up, (1.0 - share) * (0.9 - 0.35 * up)), 6.0 + tall * up)
		for spark in 7:
			var way: Vector2 = Vector2.from_angle(TAU * float(spark) / 7.0 + piece.to.x)
			_glow(piece.at + Vector2(way.x, way.y * 0.6) * 74.0 * sqrt(share), 13.0,
				Color(1.0, 0.8, 0.34, 1.0 - share), 12.0 + 150.0 * share * (1.0 - share) * 1.6)


## Knight: one great shield stands over them, comes down, and the wall runs out in two rows of light.
func _show_bulwark(storm: BladeStorm) -> void:
	var share: float = storm.course()
	var middle: Vector2 = storm.heart()
	if storm.is_rising():
		var grown: float = 1.0 - pow(1.0 - clampf(storm.age / BladeStorm.RISE, 0.0, 1.0), 3.0)
		put("shield", middle + Vector2(0.0, -4.0), Vector2.DOWN, 3.1 * grown, Color(guard_tone, 0.96), 0.0, GREAT_UP)
		_glow(middle, 250.0 * grown, Color(guard_tone, 0.4), GREAT_UP)
		return
	if share < 0.16:
		var drop: float = share / 0.16
		put("shield", middle, Vector2.DOWN, 3.1, Color(guard_tone, 1.0 - drop * 0.4), 0.0, lerpf(GREAT_UP, 12.0, drop * drop))
	_glow(middle, 330.0 * (0.4 + share), Color(1.0, 1.0, 1.0, 0.75 * pow(1.0 - share, 3.0)), 8.0)
	for piece: BladeStorm.Piece in storm.pieces:
		var off: Vector2 = piece.at - middle
		for step in 5:
			_glow(piece.at, 40.0 - 5.0 * float(step), Color(guard_tone.lerp(Color.WHITE, 0.35),
				piece.there * (0.7 - 0.12 * float(step))), 12.0 + 17.0 * float(step))
		var second: Vector2 = Vector2(off.x, off.y / GroundBurst.SQUASH).rotated(PI / float(storm.pieces.size()))
		second.y *= GroundBurst.SQUASH
		put("shield", middle + second * 0.66, piece.way, 0.8 + 0.4 * share, Color(guard_tone, piece.there * 0.6))


## Eclipse: a black sun hangs in the sky, drinks the light round it, comes down and shuts.
func _show_eclipse(storm: BladeStorm) -> void:
	var middle: Vector2 = storm.heart()
	var gold := Color(1.0, 0.76, 0.3)
	var shut: float = storm.shut_for()
	if shut >= 0.0:
		var gone: float = clampf(shut / BladeStorm.AFTERGLOW, 0.0, 1.0)
		_glow(middle, 420.0 * (0.5 + gone), Color(gold, 0.75 * (1.0 - gone)), 20.0)
		_glow(middle, 120.0 * (1.0 - gone), Color(1.0, 1.0, 1.0, 0.8 * (1.0 - gone)), 24.0)
		for ray in 14:
			var way: Vector2 = Vector2.from_angle(TAU * float(ray) / 14.0 + 0.2)
			for step in 5:
				_glow(middle + Vector2(way.x, way.y * 0.7) * (40.0 + 180.0 * sqrt(gone) - 13.0 * float(step)),
					22.0 - 3.0 * float(step), Color(gold, (1.0 - gone) * (0.9 - 0.15 * float(step))), 22.0)
		return
	var grown: float = 1.0 - pow(1.0 - clampf(storm.age / BladeStorm.RISE, 0.0, 1.0), 3.0)
	var course: float = storm.course()
	var up: float = lerpf(142.0, 34.0, course * course * course)
	var large: float = (3.0 + 1.3 * course) * grown
	for flare in 12:
		var way: Vector2 = Vector2.from_angle(TAU * float(flare) / 12.0 + _clock * 0.7)
		_glow(middle + Vector2(way.x * 44.0 * grown, 0.0), 62.0 + 16.0 * sin(_clock * 11.0 + float(flare) * 2.1),
			Color(gold, 0.42 * grown), up + way.y * 34.0 * grown)
	_glow(middle, 250.0 * grown, Color(gold, 0.5 * grown), up)
	put("dark_moon", middle, Vector2.DOWN, large, Color(guard_tone, 1.0), 0.0, up)
	if storm.is_rising():
		return
	for grain in 44:
		var near: float = fposmod(_clock * 1.25 + float(grain) * 0.381, 1.0)
		var turn: float = float(grain) * 2.4 + _clock * 1.6 + near * near * 3.6
		var out: Vector2 = Vector2.from_angle(turn) * 158.0 * (1.0 - near)
		out.y *= MoonRing.SLANT
		_glow(middle + out, 9.0 + 8.0 * near, Color(gold.lerp(Color.WHITE, near * 0.6), near * 0.95),
			Flight.HEIGHT + (up - Flight.HEIGHT) * near * near)


## Sage: the stars over the head are joined into a figure, a map of the sky turns on the ground, and
## when all of them have fallen the greatest one follows.
func _show_star_map(storm: BladeStorm) -> void:
	var pale: Color = guard_tone.lerp(Color.WHITE, 0.4)
	var grown: float = clampf(storm.age / (BladeStorm.RISE + BladeStorm.HANG), 0.0, 1.0)
	var fallen: float = storm.last_fallen()
	if storm.is_rising():
		for index in storm.pieces.size() - 1:
			var from: BladeStorm.Piece = storm.pieces[index]
			var to: BladeStorm.Piece = storm.pieces[index + 1]
			for step in range(1, 7):
				var along: float = float(step) / 7.0
				_glow(from.at.lerp(to.at, along), 9.0, Color(1.0, 0.9, 0.6, grown), lerpf(from.up, to.up, along))
	var middle: Vector2 = storm.heart()
	var lit: float = grown * (1.0 - clampf(fallen - 1.0, 0.0, 1.0))
	for circle: Array in [[150.0, 52, 0.5], [104.0, 36, -0.8]]:
		for dot in int(circle[1]):
			var way: Vector2 = Vector2.from_angle(TAU * float(dot) / float(circle[1]) + _clock * float(circle[2]))
			_glow(middle + Vector2(way.x, way.y * GroundBurst.SQUASH) * float(circle[0]) * grown, 10.0,
				Color(pale, 0.8 * lit), 3.0)
	for point in 8:
		var way: Vector2 = Vector2.from_angle(TAU * float(point) / 8.0 + _clock * 0.5)
		var next: Vector2 = Vector2.from_angle(TAU * float(point + 3) / 8.0 + _clock * 0.5)
		put("star", middle + Vector2(way.x, way.y * GroundBurst.SQUASH) * 150.0 * grown, Vector2.DOWN, 0.42,
			Color(1.0, 0.86, 0.45, lit), _clock * 2.0, 6.0)
		for step in range(1, 13):
			var line: Vector2 = way.lerp(next, float(step) / 13.0)
			_glow(middle + Vector2(line.x, line.y * GroundBurst.SQUASH) * 150.0 * grown, 7.0,
				Color(1.0, 0.88, 0.55, 0.6 * lit), 3.0)
	if fallen > 0.0 and fallen < 1.0:
		var high: float = 330.0 * (1.0 - fallen * fallen)
		put("star", middle, Vector2.DOWN, 3.4, Color(1.0, 0.9, 0.55, 1.0), _clock * 7.0, 14.0 + high)
		for step in 9:
			_glow(middle + Vector2(5.0 * float(step), 0.0), 128.0 - 11.0 * float(step),
				Color(pale, 0.7 - 0.07 * float(step)), 14.0 + high + 26.0 * float(step))
	elif fallen >= 1.0:
		var gone: float = clampf((fallen - 1.0) * BladeStorm.LAST_FALL / BladeStorm.AFTERGLOW, 0.0, 1.0)
		_glow(middle, 460.0 * (0.45 + gone), Color(pale, 1.0 - gone), 16.0)
		_glow(middle, 220.0 * (1.0 - gone), Color(1.0, 1.0, 1.0, 1.0 - gone), 20.0)
		for spark in 14:
			var way: Vector2 = Vector2.from_angle(TAU * float(spark) / 14.0)
			put("star", middle + Vector2(way.x, way.y * GroundBurst.SQUASH) * 190.0 * sqrt(gone), Vector2.DOWN,
				0.5 * (1.0 - gone * 0.6), Color(1.0, 0.88, 0.5, 1.0 - gone), _clock * 8.0, 14.0 + 130.0 * gone * (1.0 - gone))


static func age_of(storm: BladeStorm, piece: BladeStorm.Piece) -> float:
	return storm.age - piece.begins


## What comes down on a mark: the bow of something thrown, or a fall from the sky.
func follow_burst(burst: GroundBurst) -> void:
	var ahead: float = Engine.get_physics_interpolation_fraction() / float(Engine.physics_ticks_per_second)
	var spot: Vector3 = burst.falling(ahead)
	if spot == Vector3.INF:
		return
	var at := Vector2(spot.x, spot.y)
	var before: Vector3 = burst.falling(ahead - 0.05)
	var tone: Color = Color(burst.color, 1.0) if burst.is_friendly() else TINTS[0]
	var way: Vector2 = burst.global_position - at
	way = way.normalized() if way.length() > 1.0 else Vector2.DOWN
	# It looks along its way: up at first, then down.
	var dive: float = 0.01
	if before != Vector3.INF:
		dive = atan2(before.z - spot.z, maxf(Vector2(before.x, before.y).distance_to(at), 0.5))
	var size: float = clampf(burst.radius / 25.0, 0.8, 1.5)
	if burst.is_friendly():
		put("star", at, Vector2.DOWN, size, tone, _clock * 9.0, spot.z)
		_glow(at, 60.0 * size, Color(tone, 0.5), spot.z)
	elif burst.shape == "rocket":
		put("rocket", at, way, size * 1.1, Color(1.0, 0.1, 0.24), 0.0, spot.z, dive)
	else:
		put("burr", at, way, size * 1.2, tone, _clock * 9.0, spot.z, _clock * 7.0)
	if not burst.is_friendly():
		_alarm(at, 62.0 * size, Color(tone, 0.8), spot.z)
	for step in range(1, 6):
		var past: Vector3 = burst.falling(ahead - 0.035 * float(step))
		if past != Vector3.INF:
			_glow(Vector2(past.x, past.y), (26.0 - 3.6 * float(step)) * size,
				Color(tone.lerp(GOLD, 0.35), 0.7 - 0.11 * float(step)), past.z)


static func _own_tone(color: Color, awakened: bool) -> Color:
	return GOLD if awakened else color


func _tail(trail: Array, at: Vector2, way: Vector2, tone: Color, size: float, there: float) -> void:
	if trail.size() < 2:
		for step in 3:
			_glow(at - way * (8.0 + 7.0 * step), (17.0 - 4.0 * step) * size / OWN_SIZE,
				Color(tone, (0.5 - 0.14 * step) * there))
		return
	for step in trail.size():
		var left: float = 1.0 - float(step) / float(trail.size())
		_glow(trail[step], (11.0 + 15.0 * left) * size / OWN_SIZE, Color(tone, 0.8 * left * there))
