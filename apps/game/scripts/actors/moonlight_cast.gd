class_name MoonlightCast
extends Node2D

## Short cast glow as the little guardian sends a ranged attack from the beacon
## candles in both hands.
##
## Put this in the Player parent's `_draw()` and child Sprites cover the core
## and palm embers. This node sits after Sprite in the scene so it draws over
## face and chest, and it stops both process and redraw when there is no attack.

const CAST_SECONDS: float = 0.16

var _left: float = 0.0
var _cast_direction: Vector2 = Vector2.UP
var _cast_count: int = 1
var _profile: Hero.AttackProfile = Hero.AttackProfile.WARDEN
var _primary: Color = Color(0.3, 0.68, 1.0, 1.0)
var _secondary: Color = Color(0.82, 0.95, 1.0, 1.0)
var _vfx_tier: int = 0
## Draw-layer VFX suppression for the motion harness no-VFX pass. `play()`
## timing still runs; the glow just draws dark.
var _vfx_suppressed: bool = false


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR
	self_modulate = WeaponRig.PAINT_TINT
	set_process(false)


## Hero price only changes this cast glow's decoration density. Shot count and
## damage use `play()`'s `count` as-is and never feed profile/tier back into
## combat math.
func configure_profile(
		profile: Hero.AttackProfile,
		primary: Color,
		secondary: Color,
		tier: int,
	) -> void:
	_profile = profile
	_primary = primary
	_secondary = secondary
	_vfx_tier = clampi(tier, 0, 5)
	queue_redraw()


func profile_id() -> int:
	return int(_profile)


func vfx_tier() -> int:
	return _vfx_tier


func play(direction: Vector2, count: int = 1) -> void:
	var normalized: Vector2 = direction.normalized()
	if normalized.length() < 0.01:
		normalized = Vector2.UP
	_cast_direction = normalized
	_cast_count = clampi(count, 1, 8)
	_left = CAST_SECONDS
	set_process(true)
	queue_redraw()


func stop() -> void:
	_left = 0.0
	set_process(false)
	queue_redraw()


func remaining_seconds() -> float:
	return _left


func cast_direction() -> Vector2:
	return _cast_direction


func cast_count() -> int:
	return _cast_count


func set_vfx_suppressed(value: bool) -> void:
	_vfx_suppressed = value
	queue_redraw()


func _process(delta: float) -> void:
	if _left <= 0.0:
		set_process(false)
		return
	_left = maxf(_left - delta, 0.0)
	queue_redraw()
	if _left <= 0.0:
		set_process(false)


func _draw() -> void:
	if _left <= 0.0:
		return
	if _vfx_suppressed:
		return
	var fade: float = clampf(_left / CAST_SECONDS, 0.0, 1.0)
	var progress: float = 1.0 - fade
	var power: float = float(mini(_cast_count - 1, 5))
	var primary := Color(_primary, 0.8 * fade)
	var secondary := Color(_secondary.lerp(Color.WHITE, 0.3), 0.9 * fade)
	var reach: float = lerpf(5.0, 11.0 + power * 0.6, progress)

	# Light gathers in both hands and lets go. Draw no fixed object that could read as a grip.
	MoonLight.glow(self, Vector2.ZERO, reach * 1.5, primary)
	MoonLight.ring(self, Vector2.ZERO, reach, secondary)
	# The hero's own shape in small, one for each shot up to five, so a bigger volley shows.
	var shapes: int = mini(_cast_count, 5)
	for i in shapes:
		var spread: float = 0.0 if shapes <= 1 \
			else lerpf(-0.9, 0.9, float(i) / float(shapes - 1))
		var way: Vector2 = _cast_direction.rotated(spread)
		MoonLight.seed_of(self, _profile, way * (reach + 2.0), 3.4, way.angle(), secondary)

	# Tiny orbit lights that grow with price order.
	for i in _vfx_tier:
		var angle: float = progress * TAU + TAU * float(i) / float(maxi(_vfx_tier, 1))
		MoonLight.glow(self, Vector2.from_angle(angle) * (reach + 5.0), 1.8, secondary)
