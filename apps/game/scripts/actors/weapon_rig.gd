class_name WeaponRig
extends Node2D

## The weapon in the hero's hand, and the flash each blow or shot leaves on it.
##
## Every hero is shown with the weapon already in the hand, by the 3D figure as well as by the
## sheets baked from it. This node keeps the aim, the timing of every blow and the place a shot
## leaves from, and draws the flashes. With `painted` on it also draws the weapon by itself, from
## a sheet that has a fist on the grip (`tools/pack_storybook_heroes.py`), for a body without one.
## The Player puts this node beside the body and tells it where to aim.
##
## * A **swing** cocks back, sweeps through the aim in the first half of its span and drifts
##   home. Damage lands on the frame it starts, so the wind-up is a snap and not a wait.
## * A **shot** kicks back along the aim and tips the muzzle, then settles.
## * At rest a blade leans up and forward and a gun lies level, so neither looks like a blow.
##
## The Dancer carries one dagger in each hand and swings them in turn.
##
## The weapon turns about its seat: the handle of a blade, or, for a gun, the point on the
## barrel line above the hand. That keeps the painted muzzle on the line of fire, exactly
## `muzzle_length` from the node, which is also where the projectile starts.
##
## Aims to the left mirror the sheet, so sights and lamps never hang upside down.
## Flashes and motions run out by themselves and freeze with the tree.

## Flash kinds. Cut ticks ride melee swings; muzzle kinds ride ranged volleys.
const CUT: StringName = &"cut"
const TWIN_CUT: StringName = &"twin_cut"
const RING_PULSE: StringName = &"ring_pulse"
const MUZZLE_RIFLE: StringName = &"muzzle_rifle"
const MUZZLE_SCATTER: StringName = &"muzzle_scatter"
const MUZZLE_CANNON: StringName = &"muzzle_cannon"
const MUZZLE_SPARK: StringName = &"muzzle_spark"

const FLASH_SECONDS: float = 0.16
const CANNON_FLASH_SECONDS: float = 0.22

## Sheet texels per world pixel. `HELD` in the baker.
const TEXTURE_SCALE: float = 4.0
const DRAW_SCALE: float = 1.0 / TEXTURE_SCALE

const SHEET_WARDEN: Texture2D = preload("res://assets/custom/items/weapons/warden.png")
const SHEET_DANCER: Texture2D = preload("res://assets/custom/items/weapons/dancer.png")
const SHEET_KEEPER: Texture2D = preload("res://assets/custom/items/weapons/keeper.png")
const SHEET_KNIGHT: Texture2D = preload("res://assets/custom/items/weapons/knight.png")
const SHEET_ECLIPSE: Texture2D = preload("res://assets/custom/items/weapons/eclipse.png")
const SHEET_SAGE: Texture2D = preload("res://assets/custom/items/weapons/sage.png")

## Middle of the painted fist and the business end, in sheet texels. The baker prints them
## (`--points`); `test_painted_weapons` finds both in the pictures again.
const GRIP: Dictionary = {
	"warden": Vector2(19, 18), "dancer": Vector2(18, 14), "eclipse": Vector2(50, 59),
	"keeper": Vector2(18, 21), "knight": Vector2(13, 35), "sage": Vector2(36, 24),
}
const TIP: Dictionary = {
	"warden": Vector2(95, 18), "dancer": Vector2(69, 14), "eclipse": Vector2(135, 59),
	"keeper": Vector2(84, 14), "knight": Vector2(76, 24), "sage": Vector2(112, 18),
}
## Where the spark of a hero without a gun starts, past the candle.
const SPARK_SEAT: float = 9.0

## Same as `Player.HERO_READABILITY_TINT`: the sheet shows as it was painted.
const PAINT_TINT: Color = Color(3.175, 2.857, 1.754, 1.0)
## Flames are drawn brighter than the night tint they sit under.
const FLASH_BOOST: Vector3 = Vector3(2.4, 2.4, 2.5)

const ATK_NONE: int = 0
const ATK_SWING: int = 1
const ATK_SHOT: int = 2

## How long one blow or shot moves the weapon, seconds. A blow never takes longer than nine
## tenths of the live attack interval (`attack_span_for`), so blows do not overlap.
const SWING_SPAN_WARDEN: float = 0.26
const SWING_SPAN_DANCER: float = 0.18
const SWING_SPAN_ECLIPSE: float = 0.30
const SHOT_SPAN_KEEPER: float = 0.20
const SHOT_SPAN_KNIGHT: float = 0.24
const SHOT_SPAN_SAGE: float = 0.16
## The sweep, degrees from the first frame to the farthest, and the share of the span it takes.
const SWING_TRAVEL_WARDEN: float = 170.0
const SWING_TRAVEL_DANCER: float = 130.0
const SWING_TRAVEL_ECLIPSE: float = 215.0
const SWING_SWEEP: float = 0.45
## How far out the fist reaches in the middle of a sweep, and how much the blade stretches.
const SWING_REACH: float = 5.0
const SWING_STRETCH: float = 0.16
## Gun kick back along the aim, world pixels, and muzzle climb, radians.
const SHOT_SLIDE_KEEPER: float = 5.0
const SHOT_SLIDE_KNIGHT: float = 8.0
const SHOT_SLIDE_SAGE: float = 3.5
const SHOT_PITCH_KEEPER: float = 0.30
const SHOT_PITCH_KNIGHT: float = 0.42
const SHOT_PITCH_SAGE: float = 0.12
const SHOT_PEAK: float = 0.2
## A resting blade leans this far up from the aim, radians, when it points to a side.
const BLADE_LEAN: float = 0.62

var _profile: Hero.AttackProfile = Hero.AttackProfile.WARDEN
var _primary: Color = Color(0.3, 0.68, 1.0, 1.0)
var _secondary: Color = Color(0.82, 0.95, 1.0, 1.0)
var _aim: Vector2 = Vector2.RIGHT
var _kind: StringName = &""
var _age: float = 999.0
var _span: float = FLASH_SECONDS
var _kind_sidearm: bool = false
## The held weapon keeps `_aim`; a sidearm's flash burns in its own direction.
var _flash_aim: Vector2 = Vector2.RIGHT
var _attack_kind: int = ATK_NONE
var _attack_age: float = -1.0
var _attack_span: float = 0.2
## Swings alternate sides, and the Dancer alternates hands with them.
var _attack_sign: float = 1.0
var _swing_sign: float = 1.0
## The Dancer's other hand, from this node. The Player sets it with the seat.
var off_hand: Vector2 = Vector2.ZERO
## Draw the weapon too. Off, because every hero already holds it. The flashes stay either way.
var painted: bool = false
## Where the gun of the 3D figure ends, from this node; not finite without such a figure.
var seen_mouth: Vector2 = Vector2.INF
## Both hands are busy cheering or holding up a tired head.
var put_away: bool = false:
	set(value):
		if put_away != value:
			put_away = value
			queue_redraw()
## Rises and falls with the step.
var bob: float = 0.0:
	set(value):
		if bob != value:
			bob = value
			queue_redraw()
## Pictures without effects: flashes stay dark, the weapon still moves.
var _vfx_suppressed: bool = false


func _ready() -> void:
	self_modulate = Color.WHITE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func configure(profile: Hero.AttackProfile, primary: Color, secondary: Color) -> void:
	_profile = profile
	_primary = primary
	_secondary = secondary
	clear_attack()
	_swing_sign = 1.0
	queue_redraw()


func aim() -> Vector2:
	return _aim


## Point the resting weapon somewhere else. A blow or a shot in progress keeps its aim.
func rest_toward(direction: Vector2) -> void:
	if direction.length() < 0.01 or attack_live():
		return
	var flat: Vector2 = direction.normalized()
	if not flat.is_equal_approx(_aim):
		_aim = flat
		queue_redraw()


static func painted_name(profile: Hero.AttackProfile) -> String:
	match profile:
		Hero.AttackProfile.DANCER:
			return "dancer"
		Hero.AttackProfile.KEEPER:
			return "keeper"
		Hero.AttackProfile.KNIGHT:
			return "knight"
		Hero.AttackProfile.ECLIPSE:
			return "eclipse"
		Hero.AttackProfile.SAGE:
			return "sage"
	return "warden"


static func painted_sheet(profile: Hero.AttackProfile) -> Texture2D:
	match profile:
		Hero.AttackProfile.DANCER:
			return SHEET_DANCER
		Hero.AttackProfile.KEEPER:
			return SHEET_KEEPER
		Hero.AttackProfile.KNIGHT:
			return SHEET_KNIGHT
		Hero.AttackProfile.ECLIPSE:
			return SHEET_ECLIPSE
		Hero.AttackProfile.SAGE:
			return SHEET_SAGE
	return SHEET_WARDEN


static func is_gun(profile: Hero.AttackProfile) -> bool:
	return HeroWeapons.primary_side(profile) == HeroWeapons.Side.RANGED


## The texel the weapon turns about.
static func texture_pivot(profile: Hero.AttackProfile) -> Vector2:
	var grip: Vector2 = GRIP[painted_name(profile)]
	if is_gun(profile):
		return Vector2(grip.x, (TIP[painted_name(profile)] as Vector2).y)
	return grip


static func texture_tip(profile: Hero.AttackProfile) -> Vector2:
	return TIP[painted_name(profile)]


## World pixels from the seat to the end of the weapon.
static func reach_of(profile: Hero.AttackProfile) -> float:
	return (texture_tip(profile).x - texture_pivot(profile).x) / TEXTURE_SCALE


## From the seat to where one kind of shot starts.
static func muzzle_length(kind: StringName) -> float:
	match kind:
		MUZZLE_RIFLE:
			return reach_of(Hero.AttackProfile.SAGE)
		MUZZLE_SCATTER:
			return reach_of(Hero.AttackProfile.KEEPER)
		MUZZLE_CANNON:
			return reach_of(Hero.AttackProfile.KNIGHT)
	return SPARK_SEAT


static func attack_span_for(profile: Hero.AttackProfile, cooldown: float) -> float:
	var base: float = SHOT_SPAN_SAGE
	match profile:
		Hero.AttackProfile.WARDEN:
			base = SWING_SPAN_WARDEN
		Hero.AttackProfile.DANCER:
			base = SWING_SPAN_DANCER
		Hero.AttackProfile.ECLIPSE:
			base = SWING_SPAN_ECLIPSE
		Hero.AttackProfile.KEEPER:
			base = SHOT_SPAN_KEEPER
		Hero.AttackProfile.KNIGHT:
			base = SHOT_SPAN_KNIGHT
	return minf(base, cooldown * 0.9) if cooldown > 0.0 else base


## 0 at both ends, 1 at `peak`, smooth between.
static func attack_envelope(progress: float, peak: float) -> float:
	if progress <= 0.0 or progress >= 1.0:
		return 0.0
	return minf(smoothstep(0.0, peak, progress), 1.0 - smoothstep(peak, 1.0, progress))


static func swing_travel(profile: Hero.AttackProfile) -> float:
	match profile:
		Hero.AttackProfile.DANCER:
			return deg_to_rad(SWING_TRAVEL_DANCER)
		Hero.AttackProfile.ECLIPSE:
			return deg_to_rad(SWING_TRAVEL_ECLIPSE)
	return deg_to_rad(SWING_TRAVEL_WARDEN)


## The blade's angle from its aim at one point of a swing, radians: half the travel behind the
## aim, through it, half past it, and back to `rest`.
static func swing_angle_at(
	profile: Hero.AttackProfile, sign: float, progress: float, rest: float
) -> float:
	var half: float = swing_travel(profile) * 0.5 * sign
	if progress < SWING_SWEEP:
		var out: float = 1.0 - pow(1.0 - progress / SWING_SWEEP, 2.2)
		return lerpf(-half, half, out)
	return lerpf(half, rest, smoothstep(SWING_SWEEP + 0.12, 1.0, progress))


## Up, for a blade that points left or right; nothing for one that points up or down.
static func rest_lean(profile: Hero.AttackProfile, direction: Vector2) -> float:
	return 0.0 if is_gun(profile) else -BLADE_LEAN * direction.x


## Start a blow. Returns the side it sweeps to, for the effects that follow the blade.
func play_primary_swing(direction: Vector2, span: float) -> float:
	_attack_sign = _swing_sign
	_swing_sign = -_swing_sign
	_start(ATK_SWING, direction, span)
	return _attack_sign


func play_primary_shot(direction: Vector2, span: float) -> void:
	_attack_sign = 1.0
	_start(ATK_SHOT, direction, span)


func _start(kind: int, direction: Vector2, span: float) -> void:
	if direction.length() > 0.01:
		_aim = direction.normalized()
	_attack_kind = kind
	_attack_age = 0.0
	_attack_span = maxf(span, 0.01)
	set_process(true)
	queue_redraw()


func attack_live() -> bool:
	return _attack_kind != ATK_NONE and _attack_age < _attack_span


## 0..1 through the blow or shot, or -1 when the weapon rests.
func attack_progress() -> float:
	return clampf(_attack_age / _attack_span, 0.0, 1.0) if attack_live() else -1.0


func attack_kind() -> int:
	return _attack_kind if attack_live() else ATK_NONE


func attack_aim() -> Vector2:
	return _aim


func attack_sign() -> float:
	return _attack_sign


func attack_span() -> float:
	return _attack_span


## True while the Dancer's other hand is the one that cuts.
func off_hand_cuts() -> bool:
	return _profile == Hero.AttackProfile.DANCER and attack_live() and _attack_sign < 0.0


## Drawn angle of the weapon that is attacking, or of the resting one.
func draw_angle_now() -> float:
	var lean: float = rest_lean(_profile, _aim)
	match attack_kind():
		ATK_SWING:
			return _aim.angle() + swing_angle_at(
				_profile, _attack_sign, attack_progress(), lean)
		ATK_SHOT:
			var climb: float = SHOT_PITCH_SAGE
			match _profile:
				Hero.AttackProfile.KEEPER:
					climb = SHOT_PITCH_KEEPER
				Hero.AttackProfile.KNIGHT:
					climb = SHOT_PITCH_KNIGHT
			var up: float = -1.0 if _aim.x >= 0.0 else 1.0
			return _aim.angle() + climb * up * attack_envelope(attack_progress(), SHOT_PEAK)
	return _aim.angle() + lean


## How far the fist has left its seat: out along the blade in a swing, back in a shot.
func draw_shift_now() -> Vector2:
	match attack_kind():
		ATK_SWING:
			return Vector2.from_angle(draw_angle_now()) * SWING_REACH \
				* attack_envelope(attack_progress(), SWING_SWEEP * 0.6)
		ATK_SHOT:
			var slide: float = SHOT_SLIDE_SAGE
			match _profile:
				Hero.AttackProfile.KEEPER:
					slide = SHOT_SLIDE_KEEPER
				Hero.AttackProfile.KNIGHT:
					slide = SHOT_SLIDE_KNIGHT
			return -_aim * slide * attack_envelope(attack_progress(), SHOT_PEAK)
	return Vector2.ZERO


## Where the end of the weapon is drawn now, from this node.
func drawn_tip_now() -> Vector2:
	var hand: Vector2 = off_hand if off_hand_cuts() else Vector2.ZERO
	return hand + draw_shift_now() \
		+ Vector2.from_angle(draw_angle_now()) * reach_of(_profile) * _stretch_now()


func _stretch_now() -> float:
	if attack_kind() != ATK_SWING:
		return 1.0
	return 1.0 + SWING_STRETCH * attack_envelope(attack_progress(), SWING_SWEEP * 0.6)


## Drop the blow or shot and settle. The next swing still comes from the other side.
func clear_attack() -> void:
	_attack_kind = ATK_NONE
	_attack_age = -1.0


## Light the flash. A sidearm never puts out a live flash of the primary, and never turns it.
func flash(direction: Vector2, kind: StringName, sidearm: bool = false) -> void:
	if sidearm and _kind != &"" and _age < _span and not _kind_sidearm:
		return
	if direction.length() > 0.01:
		_flash_aim = direction.normalized()
		if not sidearm:
			_aim = _flash_aim
	_kind = kind
	_kind_sidearm = sidearm
	_age = 0.0
	_span = CANNON_FLASH_SECONDS if kind == MUZZLE_CANNON else FLASH_SECONDS
	set_process(true)
	queue_redraw()


func clear() -> void:
	_kind = &""
	_kind_sidearm = false
	_age = 999.0
	_flash_aim = _aim
	clear_attack()
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if _age >= _span:
		_kind = &""
		_kind_sidearm = false
	if _attack_kind != ATK_NONE:
		_attack_age += delta
		if _attack_age >= _attack_span:
			clear_attack()
	if _kind == &"" and _attack_kind == ATK_NONE:
		set_process(false)
	queue_redraw()


func set_vfx_suppressed(value: bool) -> void:
	_vfx_suppressed = value
	queue_redraw()


func _draw() -> void:
	if painted and not put_away:
		_draw_held()
	if _vfx_suppressed or _kind == &"" or _age >= _span:
		return
	var fade: float = 1.0 - _age / _span
	match _kind:
		CUT, TWIN_CUT:
			_draw_cut_flash(fade)
		RING_PULSE:
			_draw_ring_flash(fade)
		_:
			_draw_muzzle_flash(fade)


func _draw_held() -> void:
	var step := Vector2(0.0, bob)
	var angle: float = draw_angle_now()
	if _profile != Hero.AttackProfile.DANCER:
		_draw_sheet(step + draw_shift_now(), angle, _stretch_now())
		return
	var still: float = _aim.angle() + rest_lean(_profile, _aim)
	if off_hand_cuts():
		_draw_sheet(step, still, 1.0)
		_draw_sheet(step + off_hand + draw_shift_now(), angle, _stretch_now())
	else:
		_draw_sheet(step + off_hand, still, 1.0)
		_draw_sheet(step + draw_shift_now(), angle, _stretch_now())


func _draw_sheet(at: Vector2, angle: float, stretch: float) -> void:
	var size := Vector2(stretch, 1.0 if _aim.x >= 0.0 else -1.0) * DRAW_SCALE
	draw_set_transform(at, angle, size)
	draw_texture(painted_sheet(_profile), -texture_pivot(_profile), PAINT_TINT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _lit(color: Color) -> Color:
	return Color(color.r * FLASH_BOOST.x, color.g * FLASH_BOOST.y,
		color.b * FLASH_BOOST.z, color.a)


func _draw_cut_flash(fade: float) -> void:
	var angle: float = _flash_aim.angle()
	var light: Color = _lit(Color(_secondary.r, _secondary.g, _secondary.b, 0.9 * fade))
	# A curl's head is its brightest point, so it is turned to end past the aim.
	if _kind == TWIN_CUT:
		MoonLight.curl(self, Vector2.ZERO, 17.0, angle + 0.6, light)
		MoonLight.curl(self, Vector2.ZERO, 17.0, angle - 0.6, light, -1.0)
	else:
		MoonLight.curl(self, Vector2.ZERO, 22.0, angle + 0.8, light)


func _draw_ring_flash(fade: float) -> void:
	MoonLight.ring(self, Vector2.ZERO, 20.0 + (1.0 - fade) * 26.0,
		_lit(Color(_primary.r, _primary.g, _primary.b, 0.7 * fade)))


func _draw_muzzle_flash(fade: float) -> void:
	var angle: float = _flash_aim.angle()
	var along: Vector2 = Vector2.from_angle(angle)
	var mouth: Vector2 = seen_mouth if seen_mouth.is_finite() else along * muzzle_length(_kind)
	var hot: Color = _lit(Color(1.0, 0.95, 0.82, 0.9 * fade))
	var warm: Color = _lit(Color(_primary.r, _primary.g, _primary.b, 0.55 * fade))
	match _kind:
		MUZZLE_RIFLE:
			MoonLight.glow(self, mouth + along * 2.0, 10.0, warm)
			MoonLight.streak(self, mouth + along * 20.0, mouth - along * 1.0, 11.0, hot)
		MUZZLE_SCATTER:
			MoonLight.glow(self, mouth + along * 2.0, 13.0, warm)
			for spread: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
				MoonLight.streak(self, mouth + Vector2.from_angle(angle + spread) * 17.0, mouth,
					8.0, hot if spread == 0.0 else warm)
		MUZZLE_CANNON:
			MoonLight.glow(self, mouth + along * 3.0, 17.0, warm)
			MoonLight.burst(self, mouth + along * 3.0, 11.0 + 6.0 * (1.0 - fade), hot, angle)
			MoonLight.streak(self, mouth + along * 19.0, mouth - along * 2.0, 14.0, hot)
		_:
			MoonLight.glow(self, mouth, 8.0, hot)
			MoonLight.ring(self, mouth, 5.0 + 4.0 * (1.0 - fade), warm)
