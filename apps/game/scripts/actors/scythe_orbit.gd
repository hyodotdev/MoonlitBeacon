class_name ScytheOrbit
extends Node2D

## Eclipse's orbiting scythe blades plus the ring pulse of each sweep tick.
##
## Two crescent blades, each with light behind it, circle the body continuously so the
## weapon reads even between ticks; `pulse()` fires the expanding ring the arena's timed
## sweep lands with. One node and a dozen polygons.
##
## The pulse fades itself in 0.3s, freezes with the tree under pause/result, and leaves
## with the player on scene change. Inactive (any other hero) it hides and sleeps.
##
## The carried sweep. The same `pulse()` call that lands the ring also starts a
## bright crescent that sweeps from the contact aim across the same travel, sign,
## and span as the held reaper (`WeaponRig`), so the orbit and the hand read as
## one committed cut.

const PULSE_SECONDS: float = 0.30
const BLADES: int = 2
## Sweep travel, degrees. Matches `WeaponRig.SWING_TRAVEL_ECLIPSE`: the crescent
## head crosses the contact aim at t=0 and follows through this far.
const SWEEP_TRAVEL_DEGREES: float = WeaponRig.SWING_TRAVEL_ECLIPSE

## The flying blade: a fat crescent, its width and how much of a circle it fills.
const BLADE_RADIUS: float = 10.0
const BLADE_FAT: float = 6.5
const BLADE_SPAN: float = 2.3
## Light each blade drags behind it, radians of the ring.
const WAKE: float = 1.25
const INK: Color = Color(0.227, 0.137, 0.125)

var orbit_fraction: float = 0.78
var max_radius: float = 60.0

var _primary: Color = Color(1.0, 0.45, 0.5, 1.0)
var _secondary: Color = Color(1.0, 0.9, 0.9, 1.0)
var _spin: float = 0.0
var _pulse_age: float = 999.0
var _active: bool = false
var _sweep_age: float = 999.0
var _sweep_from: float = 0.0
var _sweep_sign: float = 1.0
var _sweep_span: float = PULSE_SECONDS
## Draw-layer VFX suppression for the motion harness no-VFX pass. Orbit,
## pulse, and sweep draw dark while `pulse()` timing still runs; the physical
## crescent sweep is the held sheet plus the Player's arms.
var _vfx_suppressed: bool = false


func _ready() -> void:
	z_index = 2
	self_modulate = WeaponRig.PAINT_TINT
	visible = false
	set_process(false)


func configure(primary: Color, secondary: Color) -> void:
	_primary = primary
	_secondary = secondary
	queue_redraw()


func set_active(value: bool) -> void:
	_active = value
	visible = value
	set_process(value)
	if not value:
		_pulse_age = 999.0
		_sweep_age = 999.0
	queue_redraw()


func is_active() -> bool:
	return _active


func set_vfx_suppressed(value: bool) -> void:
	_vfx_suppressed = value
	queue_redraw()


## Fire the ring pulse and, when a contact angle is given, the carried sweep:
## a bright crescent from `from_angle` across the reaper's own travel, sign,
## and span. A call without an angle keeps the legacy ring-only pulse.
func pulse(
	from_angle: float = INF, sweep_sign: float = 1.0,
	sweep_span: float = PULSE_SECONDS
) -> void:
	if not _active:
		return
	_pulse_age = 0.0
	if is_finite(from_angle):
		_sweep_age = 0.0
		_sweep_from = from_angle
		_sweep_sign = 1.0 if sweep_sign >= 0.0 else -1.0
		_sweep_span = maxf(sweep_span, 0.01)
	set_process(true)
	queue_redraw()


## The sweep is still traveling.
func sweep_live() -> bool:
	return _active and _sweep_age >= 0.0 and _sweep_age < _sweep_span


## Current crescent head angle. Starts exactly on the contact aim.
func sweep_head_now() -> float:
	if not sweep_live():
		return _sweep_from
	var progress: float = clampf(_sweep_age / _sweep_span, 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - progress, 2.0)
	return _sweep_from + _sweep_sign * deg_to_rad(SWEEP_TRAVEL_DEGREES) * eased


## Swept travel so far, radians from the contact aim. Signed with the cut.
func sweep_travel_now() -> float:
	return sweep_head_now() - _sweep_from


func orbit_radius() -> float:
	var reach: float = 64.0
	var parent: Node = get_parent()
	if parent != null and "attack_range" in parent:
		reach = float(parent.get("attack_range"))
	return minf(reach * orbit_fraction, max_radius)


func _process(delta: float) -> void:
	if not _active:
		set_process(false)
		return
	_spin += delta * 4.6
	_pulse_age += delta
	_sweep_age += delta
	queue_redraw()


func _draw() -> void:
	if not _active or _vfx_suppressed:
		return
	var radius: float = orbit_radius()
	if _pulse_age < PULSE_SECONDS:
		var progress: float = _pulse_age / PULSE_SECONDS
		var ring: float = radius * (0.6 + 0.55 * progress)
		draw_arc(Vector2.ZERO, ring, 0.0, TAU, 40,
			Color(_primary, 0.32 * (1.0 - progress)), 9.0 * (1.0 - progress) + 1.0, true)
	if sweep_live():
		var head: float = sweep_head_now()
		var fade: float = 1.0 - clampf(_sweep_age / _sweep_span, 0.0, 1.0)
		_draw_wake(radius, head, _sweep_sign, 1.9, 15.0, 0.75 * fade)
		_draw_wake(radius, head, _sweep_sign, 1.3, 6.0, 0.9 * fade, _secondary)
	for blade in BLADES:
		var angle: float = _spin + TAU * float(blade) / float(BLADES)
		_draw_wake(radius, angle, 1.0, WAKE, 8.0, 0.42)
		_draw_blade(
			Vector2.from_angle(angle) * (radius - BLADE_RADIUS + BLADE_FAT * 0.5), angle)


## A band of light that is widest at the head and runs out to nothing behind it.
func _draw_wake(radius: float, head: float, turn: float, length: float, width: float,
		alpha: float, tint: Color = _primary) -> void:
	if alpha <= 0.01:
		return
	const STEPS: int = 9
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var colors := PackedColorArray()
	var back := PackedColorArray()
	for step in STEPS + 1:
		var along: float = float(step) / float(STEPS)
		var ray: Vector2 = Vector2.from_angle(head - turn * length * along)
		var half: float = width * 0.5 * (1.0 - along) + 0.2
		outer.append(ray * (radius + half))
		inner.append(ray * (radius - half))
		colors.append(Color(tint, alpha * (1.0 - along)))
		back.append(Color(tint, alpha * (1.0 - along)))
	inner.reverse()
	back.reverse()
	outer.append_array(inner)
	colors.append_array(back)
	draw_polygon(outer, colors)


func _draw_blade(at: Vector2, angle: float) -> void:
	draw_colored_polygon(_crescent(at, angle, 1.6), INK)
	draw_colored_polygon(_crescent(at, angle, 0.0), Color(0.93, 0.92, 1.0))
	draw_arc(at, BLADE_RADIUS - 1.6, angle - BLADE_SPAN * 0.34, angle + BLADE_SPAN * 0.34, 8,
		_primary, 2.0, true)


func _crescent(at: Vector2, angle: float, grow: float) -> PackedVector2Array:
	const STEPS: int = 8
	var points := PackedVector2Array()
	var half: float = BLADE_SPAN * 0.5 + grow * 0.12
	for step in STEPS + 1:
		var along: float = lerpf(-half, half, float(step) / float(STEPS))
		points.append(at + Vector2.from_angle(angle + along) * (BLADE_RADIUS + grow))
	for step in range(STEPS - 1, 0, -1):
		var share: float = float(step) / float(STEPS)
		var along: float = lerpf(-half, half, share)
		var fat: float = BLADE_FAT * sin(share * PI) + grow
		points.append(at + Vector2.from_angle(angle + along) * (BLADE_RADIUS - fat))
	return points
