class_name StageFind
extends Node3D
## One thing to stop at along the way (`Detour`, `Treasure`) in the 3D view.

const LINE: float = 0.016
## Seconds from one jump of the running rabbit to the next.
const RABBIT_HOP: float = 0.46
const MODELS: Dictionary = {
	Detour.Kind.CHEST: ["props/chest", 1.6], Detour.Kind.MIMIC: ["props/chest", 1.6],
	Detour.Kind.TABLE: ["props/altar", 1.7], Detour.Kind.CART: ["props/cart", 2.1],
	Detour.Kind.RABBIT: ["props/rabbit", 1.15],
}
## A `Treasure` is a chest one could carry off.
const LITTLE: float = 1.08
## A lid swings up this fast, stays open for a look inside, and then the chest is gone.
const SWING: float = 0.26
const LOOK_INSIDE: float = 0.95
const GOING: float = 0.4

var find: Detour = null

var _props: StageProps = null
var _figure: StageModel = null
var _model: String = ""
var _flame: MeshInstance3D = null
var _thin: Dictionary = {}
var _yaw: float = 0.0
var _leap: float = 0.0
var _up: float = 0.0
var _before: Vector2 = Vector2.ZERO
var _now: Vector2 = Vector2.ZERO
## Seconds since a chest was opened.
var _spent: float = 0.0


static func of(what: Detour, props: StageProps) -> StageFind:
	var one := StageFind.new()
	one.find = what
	one._props = props
	one._now = what.global_position
	one._before = one._now
	StageFloor.lay(what)
	one._flame = props.kindle(0.9)
	one.add_child(one._flame)
	return one


func tick() -> void:
	var at: Vector2 = find.global_position
	_before = at if at.distance_squared_to(_now) > 1936.0 else _now
	_now = at


func follow(delta: float) -> void:
	var pose: Node2D = find._pose
	var look: Detour.Look = find.look
	var little: bool = find is Treasure
	var entry: Array = MODELS[find.kind]
	var model: String = entry[0]
	if find.kind == Detour.Kind.MIMIC and look == Detour.Look.CHEST_MIMIC:
		model = "props/mimic"
	if model != _model:
		if _figure != null:
			_figure.queue_free()
		var size: float = LITTLE if little else entry[1]
		_figure = StageChest.shut(size, LINE) if model == StageChest.MODEL \
			else StageModel.make(model, size, 0.0, {"lift": 1.2, "rim": 0.8}, LINE)
		_figure.lean_back = 0.25
		add_child(_figure)
		_model = model
	var shown: bool = find.is_visible_in_tree()
	# A chest that has given everything away sinks out of the night.
	var empty: bool = find.kind in [Detour.Kind.CHEST, Detour.Kind.MIMIC] \
		and look in [Detour.Look.CHEST_OPEN, Detour.Look.CHEST_EMPTY]
	_spent = _spent + delta if empty else 0.0
	var gone: float = clampf((_spent - LOOK_INSIDE) / GOING, 0.0, 1.0)
	# Low enough to look over, and nobody wants to look through what they are opening.
	var thin: float = _props.faded(_thin, find.global_position, 24.0, 34.0, delta) \
		if find.kind != Detour.Kind.RABBIT and not little and not empty else 1.0
	_figure.set_shown(find.modulate.a * thin * (1.0 - gone) if shown else 0.0)
	if _figure is StageChest:
		(_figure as StageChest).open(swung(_spent / SWING))
	_flame.visible = shown and find.kind == Detour.Kind.TABLE and look == Detour.Look.TABLE_BURNING
	if not shown:
		return
	var at: Vector2 = _before.lerp(_now, Engine.get_physics_interpolation_fraction())
	var shape: Vector2 = pose.scale
	_figure.scale = Vector3(shape.x, shape.y, shape.x) * (1.0 + 0.16 * sin(minf(_spent * 3.6, 1.0) * PI))
	if find.stage == Detour.Stage.RUNNING:
		_yaw = StageSpace.turn(find._heading)
	elif find.stage == Detour.Stage.WAITING:
		_yaw = 0.0
	_figure.face(_yaw, delta * 12.0)
	var up: float = maxf(Detour.FEET - pose.position.y, 0.0)
	if _figure.has_joints():
		if find.stage == Detour.Stage.RUNNING:
			_leap = fposmod(_leap + delta / RABBIT_HOP, 1.0)
			up = StageModel.leap_height(_leap) * 12.0
			_figure.leap(_leap)
		else:
			_leap = 0.0
			_figure.leap_after(up - _up, up > 2.0, delta)
		_up = up
	_figure.position = StageSpace.place(at, up)
	_figure.settle_lean(pose.rotation)
	_figure.cast_shade(_props.shadows)
	if empty and _figure is StageChest:
		_props.glows.put(_figure.position, Vector2(7.4, 7.4),
			Color(Detour.GOLD, 0.7 * clampf(_spent / SWING, 0.0, 1.0) * (1.0 - gone)))
	elif little and find.beckons():
		# Moonlight leaks out under the lid, so it is seen among the baskets and barrels.
		_props.glows.put(_figure.position, Vector2(6.4, 6.4),
			Color(Detour.GOLD, 0.62 + 0.16 * sin(find._clock * 3.2) + 0.5 * find._hold))
	_flame.position = _figure.position + Vector3(0.0, 0.8, 0.2)


## How far a lid is up: it flies a little too far and falls back.
static func swung(part: float) -> float:
	var left: float = 1.0 - clampf(part, 0.0, 1.0)
	return 1.0 - left * left * (2.4 * left - 1.4)
