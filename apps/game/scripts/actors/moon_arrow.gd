extends Node2D

## Moonlight arrow the player fires.
##
## Slash alone is a dull screen. Survivor fun is **several weapons firing
## themselves and visibly getting stronger** — that plane-game feeling when
## bullets go from one to three.
##
## Same bones as the enemy `moon_bolt`, but **pierce**. Upgrade and one shot
## goes through several. That is when the screen fills.

## Hits before it vanishes. 1 bursts on the first enemy.
var pierce: int = 1
var damage: int = 10
## How heavy it lands. Feel only; the arena sets it beside the damage.
var weight: Impact.Weight = Impact.Weight.SOLID
var speed: float = 210.0
## Seconds this shot may fly. Range is speed × flight, so short weapons die young.
var flight_time: float = LIFETIME
## Splash radius on burst or burnout. 0 flies clean; the knight's shell booms.
var blast_radius: float = 0.0
## Times invested in the Starfall line. Used only for visual rank.
var upgrade_rank: int = 0
## Look while moon embers are charged. Does not touch damage, pierce, or hitbox.
var awakened: bool = false

const LIFETIME: float = 2.4
const PROFILE_TRAIL_MAX: int = 10
const HIT_RADIUS: float = 7.0
const SPIN_SPEED: float = TAU / 0.5
## These shots have no front: they whirl. The rest fly point first with their painted tail.
const SPINNING: Array[int] = [Hero.AttackProfile.WARDEN, Hero.AttackProfile.ECLIPSE]
## World pixels per texel of an unimproved shot. The sheet has one cell for each hero.
const SHOT_SCALE: float = 0.2
const BURST: Texture2D = preload("res://assets/custom/items/fx/shot_burst.png")
## One tick of a straight moon wheel moves about 3.5px. A 64px cell is small
## enough to split 24–40 spirit centers at once while usually reading only one
## or two cells.
const BODY_CELL: float = 64.0

## During awakening, even a straight moon wheel has up to five live shots.
## If each shot re-reads spirit coords and size, the same work repeats dozens
## of times per physics tick, so build it once.
static var _shared_geometry_key: int = 0
static var _shared_geometry_frame: int = -1
static var _shared_bodies: Array[Node2D] = []
static var _shared_centers: PackedVector2Array = PackedVector2Array()
static var _shared_body_reaches: PackedVector2Array = PackedVector2Array()
static var _shared_body_cells: Dictionary = {}
static var _shared_max_body_radius: float = 0.0
## Work diagnostics. Same shape as the missile's: naive counts the full-scan
## equivalent, broadphase the candidates actually visited, and the cache pair
## splits rebuilds from shared reuse. Off in normal play.
static var _work_diagnostics: bool = false
static var _diagnostic_naive_checks: int = 0
static var _diagnostic_broadphase_checks: int = 0
static var _diagnostic_cache_builds: int = 0
static var _diagnostic_cache_scanned: int = 0
static var _diagnostic_cache_hits: int = 0
static var _diagnostic_detonations: int = 0

@onready var _sprite: Sprite2D = $Sprite

var attack_profile: Hero.AttackProfile = Hero.AttackProfile.WARDEN
var profile_primary: Color = Color(0.3, 0.68, 1.0, 1.0)
var profile_secondary: Color = Color(0.82, 0.95, 1.0, 1.0)
var vfx_tier: int = 0
var _direction: Vector2 = Vector2.RIGHT
var _base_direction: Vector2 = Vector2.RIGHT
var _age: float = 0.0
var _lane_offset: float = 0.0
var _lane_sign: float = 1.0
var _left: float = LIFETIME
## Do not count the same enemy twice. With pierce, overlap would hit several times.
var _hit: Array = []
var _trail: Array[Vector2] = []
var _candidates: Array[Node2D] = []
var _geometry_cache_key: int = 0
var _frame_bodies: Array[Node2D] = []
var _frame_centers: PackedVector2Array = PackedVector2Array()
var _frame_body_reaches: PackedVector2Array = PackedVector2Array()
var _frame_body_cells: Dictionary = {}
var _frame_max_body_radius: float = 0.0
var _dead: bool = false
## Last physics tick this shell popped a strike spark. Same-tick marks share
## one pop (see `_spark`); the detonation landing always flashes.
var _spark_frame: int = -1


func _ready() -> void:
	add_to_group("friendly_projectiles")


## The first tick also looks this far behind the muzzle, so a spirit pressed against the
## barrel is shot and not skipped.
var reach_back: float = 0.0


func set_candidates(candidates: Array[Node2D], shared_cache_key: int = 0) -> void:
	_candidates = candidates
	_geometry_cache_key = shared_cache_key if shared_cache_key != 0 else get_instance_id()


## Start/stop the work counters. No per-instance lane state to seed: arrows
## count only aggregate candidate visits, cache builds and detonations.
static func begin_work_diagnostics() -> void:
	_work_diagnostics = true
	_diagnostic_naive_checks = 0
	_diagnostic_broadphase_checks = 0
	_diagnostic_cache_builds = 0
	_diagnostic_cache_scanned = 0
	_diagnostic_cache_hits = 0
	_diagnostic_detonations = 0


static func end_work_diagnostics() -> Dictionary:
	var result: Dictionary = {
		"naive_checks": _diagnostic_naive_checks,
		"broadphase_checks": _diagnostic_broadphase_checks,
		"cache_builds": _diagnostic_cache_builds,
		"cache_scanned": _diagnostic_cache_scanned,
		"cache_hits": _diagnostic_cache_hits,
		"detonations": _diagnostic_detonations,
	}
	_work_diagnostics = false
	_diagnostic_naive_checks = 0
	_diagnostic_broadphase_checks = 0
	_diagnostic_cache_builds = 0
	_diagnostic_cache_scanned = 0
	_diagnostic_cache_hits = 0
	_diagnostic_detonations = 0
	return result


func configure_profile(
		profile: Hero.AttackProfile,
		primary: Color,
		secondary: Color,
		tier: int,
		lane_index: int = 0,
		lane_total: int = 1,
	) -> void:
	attack_profile = profile
	profile_primary = primary
	profile_secondary = secondary
	vfx_tier = clampi(tier, 0, 5)
	var total: int = maxi(lane_total, 1)
	_lane_offset = TAU * float(lane_index) / float(total)
	_lane_sign = -1.0 if lane_index % 2 == 1 else 1.0


## Contract tests/debug read so a profile cannot quietly widen the physics hit.
func collision_radius() -> float:
	return HIT_RADIUS


func profile_id() -> int:
	return int(attack_profile)


func motion_signature() -> StringName:
	match attack_profile:
		Hero.AttackProfile.DANCER: return &"spiral_twin_arc"
		Hero.AttackProfile.KEEPER: return &"heavy_lantern"
		Hero.AttackProfile.KNIGHT: return &"silver_fan"
		Hero.AttackProfile.ECLIPSE: return &"eclipse_orbit"
		Hero.AttackProfile.SAGE: return &"constellation_step"
		_: return &"round_boomerang"


func impact_signature() -> StringName:
	match attack_profile:
		Hero.AttackProfile.DANCER: return &"twin_arc"
		Hero.AttackProfile.KEEPER: return &"shock_ripple"
		Hero.AttackProfile.KNIGHT: return &"star_shards"
		Hero.AttackProfile.ECLIPSE: return &"ember_ring"
		Hero.AttackProfile.SAGE: return &"starburst_chain"
		_: return &"round_burst"


## Visual orbit angle, separate from the hit. Tests check that the six
## profiles look different without running a node for seconds. This does not
## change real aim.
func sample_motion_angle(age: float) -> float:
	return _profile_angle(maxf(age, 0.0))


func launch(direction: Vector2) -> void:
	_direction = direction.normalized()
	_base_direction = _direction
	_age = 0.0
	_left = maxf(flight_time, 0.05)
	rotation = _direction.angle()
	_sprite.position = _lift()
	_sprite.visible = not Flight.staged

	# **Stronger looks bigger and brighter.** Damage, pierce and rank all show; a log scale
	# keeps a late build from filling the screen with one shot.
	var heat: float = clampf(log(maxf(float(damage) / float(10), 1.0)) / log(64.0), 0.0, 1.0)
	var bore: float = clampf(float(pierce - 1) / 4.0, 0.0, 1.0)
	var growth: float = float(clampi(upgrade_rank, 0, 8))
	_sprite.frame = clampi(int(attack_profile), 0, _sprite.hframes - 1)
	_sprite.rotation = 0.0
	_sprite.scale = Vector2.ONE * SHOT_SCALE * (1.0 + 0.09 * growth + 0.3 * heat
		+ 0.12 * bore + (0.2 if awakened else 0.0))
	var light: float = 1.0 + 0.03 * growth + 0.12 * heat
	# A gold wash tells the moon-ember awakening even from far away.
	_sprite.modulate = Color(1.5, 1.25, 0.8) if awakened else Color(light, light, light)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_cache_body_geometry()
	_age += delta
	var from: Vector2 = global_position
	_direction = _profile_heading(delta)
	var destination: Vector2 = from + _direction * speed * delta
	global_position = destination
	rotation = _direction.angle()
	var visual_lateral: float = _visual_lateral_offset(_age)
	_sprite.position = Vector2(0.0, visual_lateral) + _lift()
	_sprite.visible = not Flight.staged
	_sweep(from - _direction * reach_back, destination)
	reach_back = 0.0
	if _dead:
		return
	if SPINNING.has(attack_profile):
		_sprite.rotation += SPIN_SPEED * delta
	if upgrade_rank > 0 or awakened or vfx_tier > 0:
		# Only the visual trail wobbles in the character's grammar. Hit center
		# always stays on the aimed segment, so a costly character cannot
		# become pay-to-lose by missing more.
		_trail.push_front(global_position + _direction.orthogonal() * visual_lateral)
		var keep: int = mini(
			2 + ceili(float(maxi(upgrade_rank, 0)) * 0.65)
				+ (1 if awakened else 0) + ceili(float(vfx_tier) * 0.55),
			PROFILE_TRAIL_MAX)
		if _trail.size() > keep:
			_trail.resize(keep)
	queue_redraw()
	_left -= delta
	if _left <= 0.0:
		# A shell with a blast still goes off where it falls, even on a clean miss.
		if blast_radius > 0.0 and not _dead:
			_finish()
		else:
			queue_free()


## Up on the screen, seen from a node that is turned the way it flies: a shot is drawn as high as it goes.
func _lift() -> Vector2:
	return Vector2(0.0, -Flight.HEIGHT).rotated(-rotation)


func heading() -> Vector2:
	return _direction


## How far beside its own way it is shown just now.
func sway() -> float:
	return _visual_lateral_offset(_age)


func age() -> float:
	return _age


## How large it is against an ordinary first shot, and how much of it is still there.
func largeness() -> float:
	return _sprite.scale.x / SHOT_SCALE


func shown() -> float:
	return modulate.a


func trail() -> Array[Vector2]:
	return _trail


func _profile_heading(_delta: float) -> Vector2:
	# Profile only changes look, afterglow, and hit glyph. Arena's chosen
	# aim must be kept through real travel so every hero hits at the same range.
	return _base_direction


func _visual_lateral_offset(age: float) -> float:
	# On-screen wobble alone makes profile personality. Real travel uses
	# `_profile_heading()` which keeps aim, so no hero's hit rate differs.
	#
	# At ±6px a "wide circling shot" and a "pistol-straight shot" were
	# indistinguishable. Spread to ±11px, short of looking off its own trail.
	return clampf(_profile_angle(age) * 14.0, -11.0, 11.0)


## How each hero's shot flies. The six branches must split at a glance or
## changing character has no payoff — a wide circling shot and a pistol-
## straight shot are the ends, the rest fill between.
func _profile_angle(age: float) -> float:
	match attack_profile:
		Hero.AttackProfile.DANCER:
			# Twin arcs coil. The largest left-right sway.
			return sin(age * 10.5 + _lane_offset) * 0.52 * _lane_sign
		Hero.AttackProfile.KEEPER:
			# Heavy lantern. Almost no wobble; it pushes through.
			return sin(age * 2.4 + _lane_offset) * 0.03
		Hero.AttackProfile.KNIGHT:
			# Silver crescent — a pistol-straight line. Wobble 0.
			return 0.0
		Hero.AttackProfile.ECLIPSE:
			# Eclipse ring orbit. Coils one way as it goes.
			return sin(age * 5.2 + _lane_offset) * 0.26 \
				+ age * 0.20 * _lane_sign
		Hero.AttackProfile.SAGE:
			# Angled constellation stairs. Not smooth; it kinks.
			var step: float = -1.0 if int(age / 0.16) % 2 == 0 else 1.0
			return step * 0.22 * _lane_sign
		_:
			# Moon wheel — a boomerang that draws a wide circle.
			return sin(age * 3.2 + _lane_offset) * 0.30 * _lane_sign


## Only an upgraded moon wheel leaves afterglow. One first card already
## tells it from the default shot.
##
## Afterglow sits only behind the real arrow. Two circles per sample would
## make thousands of primitives during awakening, so the same path is drawn
## twice as a thick outline and a thin core. Thickness does not change
## `HIT_RADIUS`, so VFX cannot quietly widen the hit.
func _draw() -> void:
	if (upgrade_rank <= 0 and not awakened and vfx_tier <= 0) or _trail.size() < 2 or Flight.staged:
		return
	draw_set_transform(_lift())
	var rank: float = float(clampi(upgrade_rank, 0, 8))
	var outer: Color = Color(1.0, 0.72, 0.3) if awakened else profile_primary
	var core: Color = Color(1.0, 0.95, 0.78) if awakened else profile_secondary
	var width: float = 5.0 + 0.5 * rank + 0.2 * float(vfx_tier) + (1.2 if awakened else 0.0)
	for step in _trail.size():
		var left: float = 1.0 - float(step) / float(_trail.size())
		var at: Vector2 = to_local(_trail[step])
		MoonLight.glow(self, at, width * (0.45 + 0.55 * left),
			Color(outer.lerp(core, 0.45 * left), 0.6 * left))


func _cache_body_geometry() -> void:
	var frame: int = Engine.get_physics_frames()
	if _geometry_cache_key != 0 \
			and _shared_geometry_key == _geometry_cache_key \
			and _shared_geometry_frame == frame:
		_frame_bodies = _shared_bodies
		_frame_centers = _shared_centers
		_frame_body_reaches = _shared_body_reaches
		_frame_body_cells = _shared_body_cells
		_frame_max_body_radius = _shared_max_body_radius
		if _work_diagnostics:
			_diagnostic_cache_hits += 1
		return
	if _work_diagnostics:
		_diagnostic_cache_builds += 1
		_diagnostic_cache_scanned += _candidates.size()

	_frame_bodies = []
	_frame_centers = PackedVector2Array()
	_frame_body_reaches = PackedVector2Array()
	_frame_body_cells = {}
	_frame_max_body_radius = 0.0
	for body in _candidates:
		if not is_instance_valid(body) or not body.has_method("take_damage") \
				or not body.is_attackable():
			continue
		_frame_bodies.append(body)
		var center: Vector2 = Impact.body_centre(body)
		_frame_centers.append(center)
		var body_reach: Vector2 = Impact.body_reach(body)
		_frame_body_reaches.append(body_reach)
		_frame_max_body_radius = maxf(_frame_max_body_radius, maxf(body_reach.x, body_reach.y))
		var cell := Vector2i(
			floori(center.x / BODY_CELL), floori(center.y / BODY_CELL))
		if _frame_body_cells.has(cell):
			var bucket: Array = _frame_body_cells[cell]
			bucket.append(_frame_bodies.size() - 1)
		else:
			_frame_body_cells[cell] = [_frame_bodies.size() - 1]

	if _geometry_cache_key != 0:
		_shared_geometry_key = _geometry_cache_key
		_shared_geometry_frame = frame
		_shared_bodies = _frame_bodies
		_shared_centers = _frame_centers
		_shared_body_reaches = _frame_body_reaches
		_shared_body_cells = _frame_body_cells
		_shared_max_body_radius = _frame_max_body_radius


## Compare this tick's travel segment to spirit body circles directly. If a
## physics tick stalls and it moves far in one frame, the whole segment is
## still seen, so a thin spirit is not tunneled.
func _sweep(from: Vector2, destination: Vector2) -> void:
	var low_x: float = minf(from.x, destination.x)
	var high_x: float = maxf(from.x, destination.x)
	var low_y: float = minf(from.y, destination.y)
	var high_y: float = maxf(from.y, destination.y)
	# Cells store centers only. Search expands to the largest body radius so
	# a spirit whose body only clips the segment across a cell edge is not
	# missed. Real hits re-check each spirit's exact radius below, so cell
	# size does not widen the hit.
	var cell_margin: float = HIT_RADIUS + _frame_max_body_radius
	var first_cell_x: int = floori((low_x - cell_margin) / BODY_CELL)
	var last_cell_x: int = floori((high_x + cell_margin) / BODY_CELL)
	var first_cell_y: int = floori((low_y - cell_margin) / BODY_CELL)
	var last_cell_y: int = floori((high_y + cell_margin) / BODY_CELL)
	while not _dead:
		var best: Node2D = null
		var best_at: Vector2 = Vector2.ZERO
		var best_t: float = INF
		if _work_diagnostics:
			_diagnostic_naive_checks += _frame_bodies.size()
		for cell_y in range(first_cell_y, last_cell_y + 1):
			for cell_x in range(first_cell_x, last_cell_x + 1):
				var bucket = _frame_body_cells.get(Vector2i(cell_x, cell_y))
				if bucket == null:
					continue
				if _work_diagnostics:
					_diagnostic_broadphase_checks += (bucket as Array).size()
				for candidate_index: int in bucket:
					var center: Vector2 = _frame_centers[candidate_index]
					var oval: Vector2 = _frame_body_reaches[candidate_index] + Vector2.ONE * HIT_RADIUS
					if center.x < low_x - oval.x or center.x > high_x + oval.x \
							or center.y < low_y - oval.y or center.y > high_y + oval.y:
						continue
					# Most on-screen spirits are other cells and never reach here.
					# Filter on stored numbers first, then pay Object validity,
					# method calls, and circle-segment hits only on nearby targets.
					var spirit: Node2D = _frame_bodies[candidate_index]
					if not is_instance_valid(spirit) or _hit.has(spirit) \
							or not spirit.is_attackable():
						continue
					# A tall body is an oval on the floor. Pressed flat along its length it is a circle.
					var press: Vector2 = Vector2(1.0, oval.x / oval.y)
					var entry_t: float = _circle_entry_t(
						from * press, destination * press, center * press, oval.x)
					if entry_t < 0.0 or entry_t >= best_t:
						continue
					best = spirit
					best_t = entry_t
					best_at = from.lerp(destination, entry_t)
		if best == null:
			return
		_strike(best, best_at)


## A piercing arrow must hit in the order it actually first touches on the
## travel segment, not candidate spawn order. Use first entry time on the
## circle edge, not the projected center.
func _circle_entry_t(
		from: Vector2, destination: Vector2, center: Vector2, radius: float) -> float:
	var offset: Vector2 = from - center
	var radius_sq: float = radius * radius
	if offset.length_squared() <= radius_sq:
		return 0.0
	var motion: Vector2 = destination - from
	var a: float = motion.length_squared()
	if a <= 0.000001:
		return -1.0
	var projection: float = -offset.dot(motion) / a
	var closest_t: float = clampf(projection, 0.0, 1.0)
	var closest_offset: Vector2 = offset + motion * closest_t
	var distance_sq_tolerance: float = 0.0000004 * maxf(radius_sq, 1.0)
	if closest_offset.length_squared() > radius_sq + distance_sq_tolerance:
		return -1.0
	var perpendicular: Vector2 = offset + motion * projection
	var half_t: float = sqrt(
		maxf(radius_sq - perpendicular.length_squared(), 0.0) / a)
	var entry_t: float = projection - half_t
	return clampf(entry_t, 0.0, 1.0)


func _strike(spirit: Node2D, at: Vector2) -> void:
	if spirit == null or not spirit.has_method("take_damage"):
		return
	if _hit.has(spirit):
		return
	if not spirit.is_attackable():
		return

	_hit.append(spirit)
	Impact.strike(spirit, damage, at, weight)
	# A blast shell that exhausts its pierce on this strike detonates later in
	# the same tick, and the 2.4x detonation flash lands within a body radius of
	# this mark, so the small strike pop would hide under it. Skipping the hidden
	# pop keeps a volley's pop count independent of which tick each pierce strike
	# landed on, so the late-game node peak stops swinging with wall-clock
	# scheduling. Same-tick multi-strike sharing in `_spark` is unchanged.
	if blast_radius <= 0.0 or pierce > 1:
		_spark(at)
	if get_tree() != null:
		get_tree().call_group(
			&"moonlit_combat_sfx", "combat_impact", at, false)

	pierce -= 1
	if pierce <= 0:
		_finish()


## A small spark bursts at the hit.
##
## A hit that only shows **on the hit side** is not enough. The striker needs
## a mark too or there is no feel. Pierce bursts at every place it passes,
## except marks landed in the same tick share one pop: same shell, same
## frame, same few pixels, so one flash reads exactly like three.
func _spark(at: Vector2, size_mult: float = 1.0, force: bool = false) -> void:
	if not force:
		var frame: int = Engine.get_physics_frames()
		if _spark_frame == frame:
			return
		_spark_frame = frame
	var flash: Sprite2D = Sprite2D.new()
	flash.texture = BURST
	flash.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	flash.light_mask = 0
	var flash_color: Color = profile_secondary if attack_profile \
		== Hero.AttackProfile.ECLIPSE else profile_primary.lerp(profile_secondary, 0.35)
	flash.modulate = _glow(flash_color, 3.2, 1.0)
	# At a 0.025 tier factor even the top-price hero's flash was 12% larger
	# than default, visible only side by side. "Costly characters should
	# feel chewy" means that gap must be seen at once, so spread it to 2×.
	flash.scale = Vector2.ONE * (0.2 + 0.04 * float(vfx_tier)) * size_mult
	flash.rotation = randf() * TAU
	flash.global_position = at - Vector2(0.0, Flight.HEIGHT)
	flash.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_parent().add_child(flash)

	var glyph := Line2D.new()
	glyph.name = &"ProfileImpact"
	glyph.points = _impact_points()
	glyph.closed = true
	glyph.width = 1.4 + 0.34 * float(vfx_tier)
	glyph.default_color = _glow(profile_primary, 2.4, 0.9)
	glyph.antialiased = true
	flash.add_child(glyph)

	var pop: Tween = flash.create_tween()
	pop.set_parallel(true)
	pop.tween_property(flash, "scale", flash.scale * 1.9, 0.16)
	pop.tween_property(flash, "modulate:a", 0.0, 0.16)
	pop.chain().tween_callback(flash.queue_free)


## Hero-unique mark left at the hit.
##
## Shapes were six-way from the start, but at 5–7px radius they **clumped
## into white dots on screen.** That is why "VFX should differ or there is
## no reason to buy a character" came up. Grow readable size instead of
## changing shape, and leave costly heroes a bit larger so tier also reads
## on the same mark.
func _impact_points() -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var scale: float = 1.75 + 0.11 * float(vfx_tier)
	match attack_profile:
		Hero.AttackProfile.DANCER:
			# Twin arcs coiling into an 8.
			for i in 16:
				var angle: float = TAU * float(i) / 16.0
				points.append(Vector2(
					sin(angle) * 5.4 * scale, sin(angle * 2.0) * 2.8 * scale))
		Hero.AttackProfile.KEEPER:
			# Lantern diamond. One heavy layer.
			points = PackedVector2Array([
				Vector2(0.0, -6.4) * scale, Vector2(5.2, 0.0) * scale,
				Vector2(0.0, 6.4) * scale, Vector2(-5.2, 0.0) * scale,
			])
		Hero.AttackProfile.KNIGHT:
			# Crescent fan — a sharp five-point star.
			for i in 10:
				var radius: float = (6.8 if i % 2 == 0 else 2.4) * scale
				points.append(Vector2.from_angle(-PI * 0.5 + TAU * float(i) / 10.0) * radius)
		Hero.AttackProfile.ECLIPSE:
			# Eclipse ring — a packed circle.
			for i in 18:
				points.append(Vector2.from_angle(TAU * float(i) / 18.0) * 6.2 * scale)
		Hero.AttackProfile.SAGE:
			# Constellation — the sharpest six points.
			for i in 12:
				var radius: float = (7.4 if i % 2 == 0 else 1.6) * scale
				points.append(Vector2.from_angle(TAU * float(i) / 12.0) * radius)
		_:
			# Moon wheel — default circle.
			for i in 12:
				points.append(Vector2.from_angle(TAU * float(i) / 12.0) * 5.0 * scale)
	return points


func _glow(color: Color, energy: float, alpha: float) -> Color:
	return Color(color.r * energy, color.g * energy, color.b * energy, alpha)


## Heavy-shell landing: every attackable body in the blast takes the shell's damage
## once, except bodies the shell already struck directly. One big flash.
func _detonate() -> void:
	if _dead:
		return
	_cache_body_geometry()
	if _work_diagnostics:
		_diagnostic_detonations += 1
		_diagnostic_naive_checks += _frame_bodies.size()
		_diagnostic_broadphase_checks += _frame_bodies.size()
	for index in _frame_bodies.size():
		var spirit: Node2D = _frame_bodies[index]
		if not is_instance_valid(spirit) or _hit.has(spirit) \
				or not spirit.is_attackable():
			continue
		var center: Vector2 = _frame_centers[index]
		if not Flight.inside(global_position, center,
				_frame_body_reaches[index] + Vector2.ONE * blast_radius):
			continue
		_hit.append(spirit)
		Impact.strike(spirit, damage, global_position, Impact.Weight.HEAVY)
	_spark(global_position, 2.4, true)
	if get_tree() != null:
		get_tree().call_group(
			&"moonlit_combat_sfx", "combat_impact", global_position, true)
	_burst()


## End of the flight: splash first when this shot carries a blast, then fade.
func _finish() -> void:
	if _dead:
		return
	if blast_radius > 0.0:
		_detonate()
		return
	_burst()


func _burst() -> void:
	if _dead:
		return
	_dead = true
	set_physics_process(false)
	set_physics_interpolation_mode(Node.PHYSICS_INTERPOLATION_MODE_OFF)
	var out: Tween = create_tween()
	out.set_parallel(true)
	out.tween_property(_sprite, "scale", _sprite.scale * 2.4, 0.12)
	out.tween_property(self, "modulate:a", 0.0, 0.12)
	out.chain().tween_callback(queue_free)
