class_name StageCast
extends Node3D
## Everyone in the 3D view.
##
## The rules move flat bodies, and every squash, lean, hop and flash of the fight is already
## worked out on them. A figure here follows its body: where it stands, how flat it is, how
## high it hops, whether it glows from a blow. So the feel of the fight has one source, and the
## 3D view cannot disagree with what can hurt you.

const Spirit := preload("res://scripts/actors/spirit.gd")

## `[model, size, look, height above the ground, how it moves]`, by the name in `SpiritKind`.
const SPIRITS: Dictionary = {
	"stalker": ["spirits/stalker", 1.3, {"gait": 1.0, "lift": 1.6}, 0.0, "walk"],
	"swarm": ["spirits/swarm", 1.1, {"flap": 0.75, "flap_from": 0.12, "glow": 0.25, "lift": 1.6}, 7.0, "fly"],
	"ember": ["spirits/ember", 1.0, {"glow": 0.3, "lift": 1.5}, 0.0, "hop"],
	"wisp": ["spirits/wisp", 1.0, {"glow": 0.12, "lift": 1.3}, 4.0, "float"],
	"weaver": ["spirits/weaver", 1.25, {"flap": 0.55, "flap_from": 0.1, "flap_rate": 8.0, "lift": 1.3}, 6.0, "fly"],
	"caster": ["spirits/wraith", 1.2, {"glow": 0.15, "lift": 1.55}, 4.0, "float"],
	"drifter": ["spirits/sprite", 1.1, {"glow": 0.12, "lift": 1.55}, 2.0, "float"],
}
## `[model, size, facing, tint]`. The second of a pair is the same animal in other colours.
const GUARDIANS: Dictionary = {
	"forest": ["guardians/forest", 3.5, PI * 0.5, Color.WHITE],
	"forest_thorn": ["guardians/forest", 3.6, PI * 0.5, Color(1.0, 0.78, 1.25)],
	"field": ["guardians/field", 3.4, 0.0, Color.WHITE],
	"field_storm": ["guardians/field", 3.5, 0.0, Color(1.25, 1.08, 0.66)],
	"camp": ["guardians/camp", 3.5, 0.0, Color.WHITE],
	"camp_siege": ["guardians/camp", 3.6, 0.0, Color(1.25, 0.76, 0.68)],
	"frost": ["guardians/frost", 3.2, 0.0, Color.WHITE],
	"frost_rime": ["guardians/frost", 3.4, 0.0, Color(0.78, 0.88, 1.3)],
	"marsh": ["guardians/marsh", 3.4, 0.0, Color.WHITE],
	"marsh_glow": ["guardians/marsh", 3.6, 0.0, Color(1.16, 1.2, 0.68)],
	"ruins": ["guardians/ruins", 3.6, 0.0, Color.WHITE],
	"ruins_halo": ["guardians/ruins", 3.8, 0.0, Color(1.22, 1.1, 0.8)],
}
const GUARDIAN_LEAN: float = 0.2
## A guardian that hops along: seconds for one hop, and how high it goes.
const HOP_SECONDS: float = 0.8
const HOP_HEIGHT: float = 9.0
const LINE_SPIRIT: float = 0.016
const LINE_GUARDIAN: float = 0.03
const WHITE_HOT: Color = Color(1.0, 1.0, 1.0, 0.88)
## A guardian is struck three times a second and fills a good part of the picture.
const WHITE_GUARDIAN: Color = Color(1.0, 1.0, 1.0, 0.3)
## A step longer than this between two ticks is not a step: something was put somewhere else.
const LEAP: float = 44.0
## Whoever stands before the hero is drawn this thin.
const CROWD: float = 0.42
## And glows only this much from a blow: a pile of white bodies would hide the hero again.
const CROWD_FLASH: float = 0.35
## How much of the painted guardian's thinning its figure follows.
const GUARDIAN_VEIL: float = 0.45
const TURN_SPEED: float = 12.0

class Follower:
	var figure: StageModel = null
	var model: String = ""
	var node: Spirit = null
	var before: Vector2 = Vector2.ZERO
	var now: Vector2 = Vector2.ZERO
	var usual: float = 1.0
	var height: float = 0.0
	var way: String = ""
	var guardian: bool = false
	var clock: float = 0.0
	var thin: float = 1.0
	## How far a guardian leans back before it runs, and from what (`Spirit.recoil`).
	var recoil: Vector2 = Vector2.ZERO
	var roll: float = 0.0
	## How far it is in a small jump of its own; below 0 it is in none.
	var stride: float = -1.0
	var up: float = 0.0
	var tint: Color = Color.WHITE
	var fresh: bool = true

	func spot(part: float) -> Vector2:
		return before.lerp(now, part)

	func tick(at: Vector2) -> void:
		before = at if fresh or at.distance_squared_to(now) > LEAP * LEAP else now
		now = at
		fresh = false

## How far back a guardian sits before it runs, in map pixels.
const RECOIL: float = 13.0
const COLD: Color = Color(0.62, 0.88, 1.0)

var hero: StageHero = null
var shadows: StageSpots = null
var glows: StageSpots = null
## Feet of everyone who must not be hidden by a tree.
var people: PackedVector2Array = PackedVector2Array()
## The shots about to leave: whose place, which way (angle), how far it has come, size, reach, heavy.
var charging: Array[Array] = []

## Draw one of everything, unseen (see `StageView`).
var warming: bool = false

var _player: Player = null
var _hero_before: Vector2 = Vector2.ZERO
var _hero_now: Vector2 = Vector2.ZERO
var _hero_heading: float = 0.0
var _hero_blow: float = -1.0
var _hero_knock: float = 0.0
var _hero_flash: float = 0.0
var _hero_shape: Vector2 = Vector2.ONE
var _hero_glow: Color = Color.WHITE
var _field: DefeatField = null
var _followers: Dictionary = {}
## Figures waiting to be used again, by sheet.
var _spare: Dictionary = {}
## What a body of each sheet measures when nothing makes it larger.
var _usual: Dictionary = {}
var _beaten: Array[Dictionary] = []
## What draws the small spirits, by sheet.
var _crowds: Dictionary = {}


func open(player: Player, hero_id: String, picked: Hero, field: DefeatField) -> void:
	_player = player
	_field = field
	hero = StageHero.for_hero(hero_id, WeaponRig.is_gun(picked.attack_profile), picked.projectile_primary)
	add_child(hero)
	_hero_glow = Color(picked.projectile_primary.lerp(Color(1.0, 0.92, 0.78), 0.65), 0.22)
	_hero_now = _player.global_position
	_hero_before = _hero_now
	# The first of each kind is made now, not in the middle of a fight.
	for sheet: String in SPIRITS:
		_give_back(sheet, _figure_for(sheet))


func tick() -> void:
	var at: Vector2 = _player.global_position
	_hero_before = at if at.distance_squared_to(_hero_now) > LEAP * LEAP else _hero_now
	_hero_now = at
	for key: int in _followers:
		var one: Follower = _followers[key]
		if is_instance_valid(one.node) and one.node.is_inside_tree():
			one.tick(one.node.global_position)


func hero_spot() -> Vector2:
	return _hero_before.lerp(_hero_now, Engine.get_physics_interpolation_fraction())


func follow(delta: float) -> void:
	people.clear()
	charging.clear()
	for sheet: String in _crowds:
		(_crowds[sheet] as StageCrowd).begin(delta)
		if warming:
			(_crowds[sheet] as StageCrowd).put(Transform3D(Basis.from_scale(Vector3.ONE * 0.001),
				StageSpace.place(hero_spot(), 20.0)), Color.WHITE, 1.0, 0.0, 0.0)
	_follow_hero(delta)
	_meet_newcomers()
	var part: float = Engine.get_physics_interpolation_fraction()
	for key: int in _followers.keys():
		var one: Follower = _followers[key]
		if not is_instance_valid(one.node) or one.node.is_queued_for_deletion():
			_give_back(one.model, one.figure)
			_followers.erase(key)
			continue
		_follow_spirit(one, part, delta)
	_follow_beaten()
	for mark: Node in get_tree().get_nodes_in_group(GroundBurst.GROUP):
		if (mark as CanvasItem).visibility_layer != StageFloor.LAYER:
			StageFloor.lay(mark as CanvasItem)
	for sheet: String in _crowds:
		(_crowds[sheet] as StageCrowd).finish()


# --- the hero ----------------------------------------------------------------------


func _follow_hero(delta: float) -> void:
	var at: Vector2 = hero_spot()
	people.append(at)
	var rig: WeaponRig = _player._rig
	var pose: Node2D = _player._pose
	var speed: float = _player.velocity.length()
	var step: Vector2 = pose.position - Vector2(0.0, Player.FEET_Y)
	var hop: float = 0.0
	if _player._cheering():
		hop = -step.y
		step = Vector2.ZERO
	var blow: float = rig.attack_progress() if rig != null else -1.0
	var over: bool = _player._stopped_for_result
	var aims: bool = rig != null and not over and (blow >= 0.0 or _player._face_hold > 0.0
		or _player._since_aim < Player.AIM_MEMORY)
	if aims:
		_hero_heading = StageSpace.turn(rig.attack_aim())
	elif _player._cheering() or (over and _player._won):
		# Towards whoever is watching.
		_hero_heading = 0.0
	elif speed > 8.0 and _player._knock_left <= 0.0:
		_hero_heading = StageSpace.turn(_player.velocity)
	hero.face(_hero_heading, delta * (24.0 if aims else 15.0))
	if blow >= 0.0 and (_hero_blow < 0.0 or blow < _hero_blow) and not hero.gun:
		hero.swing(rig.attack_span())
	_hero_blow = blow
	hero.aim(aims, delta)
	if _player._knock_left > _hero_knock + 0.01:
		if not (hero.gun and aims):
			hero.jolt()
		_hero_flash = 0.14
	_hero_knock = _player._knock_left
	_hero_flash = maxf(_hero_flash - delta, 0.0)
	hero.set_flash(Color(1.0, 0.62, 0.54, 0.5) if _hero_flash > 0.0 else StageModel.NO_FLASH)
	if _player._stopped_for_result and not _player._won:
		hero.move("dead")
	elif speed > 8.0 and not _player._stopped_for_result:
		var pace: float = clampf(speed / Player.DEFAULT_SPEED, 0.7, 2.0)
		# Feet go backwards while the hero backs away from what is being hit.
		if aims and rig.attack_aim().dot(_player.velocity / speed) < -0.35:
			pace = -pace
		hero.move("run", pace * 1.15)
	else:
		hero.move("idle")
	_hero_shape = _hero_shape.lerp(pose.scale, minf(delta * 30.0, 1.0))
	hero.scale = Vector3(_hero_shape.x, _hero_shape.y, _hero_shape.x)
	hero.position = StageSpace.place(at + step, hop)
	hero.lean_back = move_toward(hero.lean_back, 0.1 if _player.is_dashing() else 0.42, delta * 5.0)
	hero.settle_lean(pose.rotation)
	if hero.gun and rig != null:
		_player.show_muzzle(StageSpace.seen(hero.muzzle()))
	hero.set_shown(_player.modulate.a if _player.visible else 0.0)
	hero.cast_shade(shadows, 0.55)
	# The light the hero stands in. Every bullet that only brushes past makes it warmer.
	var warm: float = maxf(_player.weave_filled, _player.weave_heat * 0.5)
	var light: Color = Color(_hero_glow, _hero_glow.a * 1.5).lerp(
		Color(1.0, 0.78, 0.3, 0.75 + 0.12 * sin(Time.get_ticks_msec() * 0.009)), warm)
	glows.put(hero.position, Vector2(6.4, 6.4) * (1.0 + 0.25 * warm), Color(light, light.a * hero._shown))


# --- spirits -----------------------------------------------------------------------


func _meet_newcomers() -> void:
	for node: Node in get_tree().get_nodes_in_group("spirits"):
		var spirit := node as Spirit
		if spirit == null or _followers.has(spirit.get_instance_id()) \
				or spirit.is_queued_for_deletion() or not spirit.is_node_ready():
			continue
		var sheet: String = spirit.kind.model
		if not SPIRITS.has(sheet) and not GUARDIANS.has(sheet):
			continue
		var one := Follower.new()
		one.model = sheet
		one.node = spirit
		one.guardian = GUARDIANS.has(sheet)
		one.figure = _figure_for(sheet)
		one.usual = spirit.kind.body_scale * Spirit.BODY_SCALE_GLOBAL \
			* (Spirit.GUARDIAN_BODY_SCALE if one.guardian else 1.0)
		if not one.guardian:
			one.height = SPIRITS[sheet][3]
			one.way = SPIRITS[sheet][4]
			_usual[sheet] = one.usual * Spirit.SPIRIT_ART_SCALE.x * spirit.kind.visual_scale
		one.clock = randf() * TAU
		one.tick(spirit.global_position)
		if spirit._target != null and is_instance_valid(spirit._target):
			one.figure.rotation.y = StageSpace.turn(
				spirit._target.global_position - spirit.global_position)
		_followers[spirit.get_instance_id()] = one


func _figure_for(sheet: String) -> StageModel:
	var waiting: Array = _spare.get(sheet, [])
	if not waiting.is_empty():
		return waiting.pop_back()
	var figure: StageModel
	if GUARDIANS.has(sheet):
		var entry: Array = GUARDIANS[sheet]
		figure = StageModel.make(entry[0], entry[1], entry[2],
			{"lift": 1.3, "tint": entry[3], "glow": 0.06}, LINE_GUARDIAN)
		figure.lean_back = GUARDIAN_LEAN
	else:
		if not _crowds.has(sheet):
			var entry: Array = SPIRITS[sheet]
			_crowds[sheet] = StageCrowd.make(entry[0], entry[1], entry[2], LINE_SPIRIT)
			add_child(_crowds[sheet])
		figure = StageSmall.one_of(_crowds[sheet])
	add_child(figure)
	return figure


func _give_back(sheet: String, figure: StageModel) -> void:
	figure.visible = false
	figure.set_flash(StageModel.NO_FLASH)
	if GUARDIANS.has(sheet):
		figure.queue_free()
		return
	if not _spare.has(sheet):
		_spare[sheet] = []
	_spare[sheet].append(figure)


## The shots it is about to let go hang round its body, over its head for those that will fly away
## from the camera, or the body itself would hide them.
func _gather(spirit: Spirit, one: Follower, at: Vector2, large: float) -> void:
	var box: Array = Flight.BODIES.get(one.model, Flight.PLAIN)
	for bud: Vector3 in spirit.buds():
		if bud.y <= 0.03:
			continue
		var reach := Vector2(18.0, 18.0)
		if one.guardian:
			reach = Vector2(float(box[0]) + 12.0, float(box[0]) * 0.6 + 10.0)
			if sin(bud.x) < 0.0:
				reach.y = maxf(float(box[2]) - Flight.HEIGHT + 14.0, reach.y)
			reach *= large
		charging.append([at, bud.x, bud.y, bud.z, reach, one.guardian])


func _follow_spirit(one: Follower, part: float, delta: float) -> void:
	var spirit: Spirit = one.node
	var figure: StageModel = one.figure
	var pose: Node2D = spirit._pose
	var at: Vector2 = one.spot(part)
	one.clock += delta
	if not spirit._perishing:
		people.append(at)
	var shape: Vector2 = pose.scale / spirit._art_scale
	var large: float = absf(spirit.scale.x) / one.usual
	var tall: float = absf(spirit.scale.y) / one.usual
	if one.guardian:
		large *= spirit._art_scale.x / spirit.kind.visual_scale
		tall *= spirit._art_scale.x / spirit.kind.visual_scale
	var speed: float = spirit.velocity.length()
	var held: bool = spirit._stagger_left > 0.0 or spirit._freeze_left > 0.0 or spirit._perishing
	if not held:
		var heading: Vector2 = spirit.velocity if speed > 6.0 else Vector2.ZERO
		var stares: bool = one.guardian and spirit._guardian_move != Spirit.GuardianMove.CHARGE
		if (stares or speed <= 6.0) and spirit._target != null and is_instance_valid(spirit._target):
			heading = spirit._target.global_position - spirit.global_position
		if heading.length_squared() > 1.0:
			figure.face(StageSpace.turn(heading), delta * (5.0 if one.guardian else TURN_SPEED))
	var up: float = one.height
	var roll: float = 0.0
	if one.guardian:
		up = maxf(spirit._guardian_foot() - pose.position.y, 0.0) * absf(spirit.scale.y)
		roll = pose.rotation
		if spirit._asleep:
			roll = 1.25
		one.roll = lerpf(one.roll, roll, minf(delta * 14.0, 1.0))
		roll = one.roll
		if figure.has_joints():
			var flies: bool = up > 2.0
			if not flies and speed > 6.0 and not held and one.stride < 0.0:
				one.stride = 0.0
			if one.stride >= 0.0 and not flies:
				# Even going somewhere is a string of small jumps.
				one.stride += delta / HOP_SECONDS
				figure.leap(one.stride)
				up += StageModel.leap_height(one.stride) * HOP_HEIGHT
				if one.stride >= 1.0:
					one.stride = -1.0
					figure.leap(-1.0)
			else:
				one.stride = -1.0
				figure.leap_after(up - one.up, flies, delta)
			one.up = up
	else:
		match one.way:
			"hop":
				var leap: float = absf(sin(one.clock * 7.0)) if speed > 6.0 and not held else 0.0
				up += leap * 6.0
				shape *= Vector2(1.0 - 0.07 * leap, 1.0 + 0.1 * leap)
			"float":
				up += 2.5 * sin(one.clock * 2.6)
				roll = 0.09 * sin(one.clock * 1.9)
			"fly":
				up += 3.5 * sin(one.clock * 3.3)
				roll = 0.07 * sin(one.clock * 2.1)
	var charge: float = spirit.charge()
	if charge > 0.05 and not one.guardian and spirit.buds().is_empty():
		charging.append([at, (people[0] - at).angle(), charge, 1.0, Vector2(12.0, 12.0), false])
	_gather(spirit, one, at, large)
	var solo: SpiritSolo = spirit.solo()
	if solo != null:
		# Whoever plays rises off the floor and swells with the beat.
		var breath: float = solo.breath()
		up += 9.0 * breath
		shape *= 1.0 + breath * (0.24 + 0.08 * sin(one.clock * 14.0))
		glows.put(StageSpace.place(at), Vector2(3.4, 3.4) * breath,
			Color(StageShots.TINTS[solo.tint()], 0.55 * breath))
	figure.scale = Vector3(large * shape.x, tall * shape.y, large * shape.x)
	var seat: Vector2 = at
	if one.guardian:
		# It leans back from where it is going to run, like a spring.
		one.recoil = one.recoil.lerp(spirit.recoil(), minf(delta * (12.0 if spirit.recoil() != Vector2.ZERO else 26.0), 1.0))
		seat += Vector2(pose.position.x, 0.0) - one.recoil * RECOIL
		roll += one.recoil.x * 0.16
	figure.position = StageSpace.place(seat, up)
	figure.settle_lean(roll)
	var white: bool = spirit._flash_left > 0.0 or (spirit._perishing and pose.modulate.g > 1.5)
	var glow: Color = WHITE_GUARDIAN if one.guardian else WHITE_HOT
	if one.thin < 0.9:
		glow.a *= CROWD_FLASH
	var sheen: Color = spirit.sheen()
	figure.set_flash(glow if white else sheen if sheen.a > 0.01 else StageModel.NO_FLASH)
	if not one.guardian and not white:
		var tone: Color = pose.modulate
		figure.set_tint(Color(tone.r, tone.g, tone.b).lerp(COLD, spirit.coldness() * 0.6))
	# Whoever stands between the hero and the camera thins out, so the hero is never lost.
	var thin: float = 1.0
	if not one.guardian:
		var off: Vector2 = at - people[0]
		if absf(off.x) < 12.0 + 12.0 * large and off.y > 2.0 and off.y < 34.0 * maxf(large, 1.0):
			thin = CROWD
	one.thin = move_toward(one.thin, thin, delta * 5.0)
	var alpha: float = spirit.modulate.a / maxf(spirit.kind.tint.a, 0.01)
	# The hero's shape shines through a guardian anyway, so it need not thin as far as the painting did.
	var veil: float = pose.self_modulate.a
	if one.guardian:
		veil = lerpf(1.0, veil, GUARDIAN_VEIL)
	figure.set_shown(clampf(alpha * veil, 0.0, 1.0) * one.thin
		if spirit.visible else 0.0)
	figure.cast_shade(shadows)
	figure.draw()


# --- beaten bodies -----------------------------------------------------------------


func _follow_beaten() -> void:
	if _field == null:
		return
	var frame: int = Engine.get_process_frames()
	for body: Dictionary in _field.bodies():
		if not body.has("figure"):
			var sheet: String = body["model"]
			if not SPIRITS.has(sheet):
				continue
			var figure: StageModel = _figure_for(sheet)
			figure.rotation.y = StageSpace.turn(-(body["velocity"] as Vector2) + Vector2(0.0, 0.1))
			var tone: Color = body["tone"]
			figure.set_tint(Color(tone.r, tone.g, tone.b))
			body["figure"] = figure
			body["flew"] = float(SPIRITS[sheet][3])
			body["usual"] = float(_usual.get(sheet, (body["size"] as Vector2).x))
			_beaten.append({"figure": figure, "sheet": sheet, "body": body})
		body["seen"] = frame
		var figure: StageModel = body["figure"]
		var age: float = body["age"]
		var left: float = clampf((DefeatField.LIFE - age) / (DefeatField.LIFE * 0.3), 0.0, 1.0)
		var large: float = (body["size"] as Vector2).x / float(body["usual"]) * lerpf(0.35, 1.0, left)
		var struck: bool = age < 0.03
		figure.scale = Vector3(1.25, 0.72, 1.25) * large if struck else Vector3.ONE * large
		figure.position = StageSpace.place(body["at"], float(body["height"])
			+ float(body["flew"]) * clampf(1.0 - age * 3.0, 0.0, 1.0))
		figure.tumble(float(body["turn"]))
		figure.set_flash(WHITE_HOT if struck else StageModel.NO_FLASH)
		figure.set_shown(1.0)
		figure.cast_shade(shadows)
		figure.draw()
	for index in range(_beaten.size() - 1, -1, -1):
		if int(_beaten[index]["body"].get("seen", 0)) != frame:
			_give_back(_beaten[index]["sheet"], _beaten[index]["figure"])
			_beaten.remove_at(index)
