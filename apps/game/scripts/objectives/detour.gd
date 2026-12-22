class_name Detour
extends Node2D

## Something worth leaving the road for. Every place has one.
##
## Five kinds. A chest opens when you stand by it and wakes what sleeps around it. A mimic is a
## chest that takes the loot and runs. A table takes one heart and gives a relic. A cart hands
## out one potion. A moon rabbit bolts as soon as it notices you, dropping fire as it goes.
## None of them ever blocks the way or hurts, and none is needed to go on.
##
## This node knows how a detour looks and moves; what it is worth is the arena's business, told
## through the signals.

signal noticed(kind: Kind)
signal resolved(kind: Kind, at: Vector2)
signal spilled(at: Vector2)
signal escaped(kind: Kind)

enum Kind { CHEST, MIMIC, TABLE, CART, RABBIT }
enum Stage { WAITING, STARTLED, RUNNING, SPENT }

const TREASURES: Texture2D = preload("res://assets/custom/world/storybook/treasures.png")
const RABBIT: Texture2D = preload("res://assets/custom/world/storybook/moon_rabbit.png")
const SHADOW: Texture2D = preload("res://assets/derived/player/shadow.png")
const CELL: int = 160
const COLUMNS: int = 4
const DRAW_SCALE: float = 0.36
const FEET: float = 12.0

## Frames of `treasures.png`.
const CHEST_SHUT: int = 0
const CHEST_OPEN: int = 1
const CHEST_EMPTY: int = 2
const CHEST_MIMIC: int = 3
const TABLE_COLD: int = 4
const TABLE_READY: int = 5
const TABLE_BURNING: int = 6
const CART: int = 7
## Frames of `moon_rabbit.png`: four of a hop, then sitting, startled, caught, waving.
const HOP: int = 0
const SITTING: int = 4
const STARTLED: int = 5
const CAUGHT: int = 6
const WAVING: int = 7

const REACH: float = 38.0
const NOTICE: float = 190.0
const HOLD_SECONDS: float = 0.8
## Giving a heart must never happen by walking past.
const TABLE_SECONDS: float = 1.7
const CATCH: float = 27.0
const STARTLE_SECONDS: float = 0.45
const RUN_SECONDS: float = 11.0
## A little slower than a hero on foot: a straight chase wins, and a dash wins sooner.
const RUN_SPEED: float = 98.0
## The first leap: too quick to be caught by whoever was already standing on it.
const LEAP_SECONDS: float = 0.5
const LEAP_SPEED: float = 230.0
const SPILL_SECONDS: float = 0.8
const HOP_SECONDS: float = 0.46

const GOLD: Color = Color(1.0, 0.82, 0.42)
const ROSE: Color = Color(1.0, 0.6, 0.68)

var kind: Kind = Kind.CHEST
var stage: Stage = Stage.WAITING

var _player: Node2D = null
var _picture: Sprite2D = null
var _shadow: Sprite2D = null
var _hold: float = 0.0
var _clock: float = 0.0
var _spill: float = 0.0
var _seen: bool = false
## Said no just now; step away before asking again.
var _refused: bool = false
var _heading: Vector2 = Vector2.RIGHT
var _tween: Tween = null


## Which detour a place gets. The first of a journey is always a plain chest: it teaches the rest.
static func roll(run_seed: int, place_number: int) -> Kind:
	if place_number <= 0:
		return Kind.CHEST
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([run_seed, place_number, "detour"])
	var share: float = dice.randf()
	if share < 0.32:
		return Kind.CHEST
	if share < 0.48:
		return Kind.MIMIC
	if share < 0.68:
		return Kind.TABLE
	if share < 0.80:
		return Kind.CART
	return Kind.RABBIT


func _init() -> void:
	name = "Detour"
	_shadow = Sprite2D.new()
	_shadow.texture = SHADOW
	_shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_shadow)
	_picture = Sprite2D.new()
	_picture.name = "Picture"
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_picture.region_enabled = true
	_picture.offset = Vector2(0.0, -float(CELL) * 0.5)
	_picture.position.y = FEET
	add_child(_picture)


func stand(new_kind: Kind, at: Vector2, player: Node2D) -> void:
	kind = new_kind
	stage = Stage.WAITING
	_player = player
	_hold = 0.0
	_clock = 0.0
	_seen = false
	_refused = false
	_heading = Vector2.RIGHT
	_picture.flip_h = false
	visible = true
	modulate = Color.WHITE
	position = at
	reset_physics_interpolation()
	if _tween != null:
		_tween.kill()
	var runs: bool = kind == Kind.RABBIT
	_picture.texture = RABBIT if runs else TREASURES
	_picture.scale = Vector2.ONE * DRAW_SCALE
	_picture.position = Vector2(0.0, FEET)
	_shadow.position = Vector2(0.0, FEET - 2.0)
	_shadow.scale = Vector2(1.3, 1.1) if runs else Vector2(2.6, 1.9)
	# The one before may have been caught mid-hop.
	_settle()
	_show(_resting_frame())
	set_physics_process(true)
	queue_redraw()


## Stop its clock while the run is over or the screen is covered; `false` lets it go on.
func hold_still(value: bool) -> void:
	set_physics_process(not value and stage != Stage.SPENT)


func _resting_frame() -> int:
	match kind:
		Kind.RABBIT:
			return SITTING
		Kind.TABLE:
			return TABLE_READY
		Kind.CART:
			return CART
	return CHEST_SHUT


func clear_away() -> void:
	stage = Stage.SPENT
	visible = false
	set_physics_process(false)


## Still something to go to. The compass asks.
func beckons() -> bool:
	return visible and stage != Stage.SPENT


func tint() -> Color:
	return ROSE if kind == Kind.TABLE else GOLD


func label_key() -> String:
	match kind:
		Kind.TABLE:
			return "DETOUR_TABLE"
		Kind.CART:
			return "DETOUR_CART"
		Kind.RABBIT:
			return "DETOUR_RABBIT"
	return "DETOUR_CHEST"


func _physics_process(delta: float) -> void:
	if stage == Stage.SPENT or _player == null or not is_instance_valid(_player):
		return
	_clock += delta
	var gap: float = position.distance_to(_player.position)
	if not _seen and gap < NOTICE:
		_seen = true
		noticed.emit(kind)
	match stage:
		Stage.STARTLED:
			if _clock >= STARTLE_SECONDS:
				_bolt()
		Stage.RUNNING:
			_run(delta, gap)
		_:
			_wait(delta, gap)


func _wait(delta: float, gap: float) -> void:
	if kind == Kind.RABBIT:
		# Ears twitch: a small breath, so it reads as alive from afar.
		_picture.scale.y = DRAW_SCALE * (1.0 + 0.03 * sin(_clock * 5.0))
		if gap < NOTICE * 0.62:
			_startle(STARTLED)
		return
	var seconds: float = TABLE_SECONDS if kind == Kind.TABLE else HOLD_SECONDS
	var before: float = _hold
	if gap > REACH * 1.4:
		_refused = false
	_hold = clampf(_hold + (delta if gap < REACH and not _refused else -delta * 2.0) / seconds, 0.0, 1.0)
	if not is_equal_approx(before, _hold) or fmod(_clock, 0.1) < delta:
		queue_redraw()
	if _hold >= 1.0:
		_open()


func _open() -> void:
	_hold = 0.0
	if kind == Kind.MIMIC:
		_startle(CHEST_MIMIC)
		return
	stage = Stage.SPENT
	if kind != Kind.CART:
		_show(TABLE_BURNING if kind == Kind.TABLE else CHEST_OPEN)
	_squash()
	queue_redraw()
	resolved.emit(kind, position)
	if kind == Kind.CHEST:
		_tween.tween_interval(1.4)
		_tween.tween_callback(_show.bind(CHEST_EMPTY))


## The table was asked and the arena said no: it stays ready for later.
func refuse() -> void:
	stage = Stage.WAITING
	_hold = 0.0
	_refused = true
	_show(TABLE_READY)
	queue_redraw()


func _startle(frame: int) -> void:
	stage = Stage.STARTLED
	_clock = 0.0
	_show(frame)
	_squash()
	queue_redraw()


func _bolt() -> void:
	stage = Stage.RUNNING
	_clock = 0.0
	_spill = 0.0
	_heading = (position - _player.position).normalized()
	if _heading == Vector2.ZERO:
		_heading = Vector2.RIGHT


func _run(delta: float, gap: float) -> void:
	var leaping: bool = _clock < LEAP_SECONDS
	if gap < CATCH and not leaping:
		_caught()
		return
	if _clock >= RUN_SECONDS:
		_slip_away()
		return
	_heading = _heading.slerp(_best_heading(), minf(delta * 5.0, 1.0)).normalized()
	position += _heading * (LEAP_SPEED if leaping else RUN_SPEED) * delta
	position = position.clamp(Room.PLAY.position, Room.PLAY.end)
	var beat: float = fmod(_clock, HOP_SECONDS) / HOP_SECONDS
	_picture.position.y = FEET - 13.0 * sin(beat * PI)
	_shadow.modulate.a = 1.0 - 0.45 * sin(beat * PI)
	if absf(_heading.x) > 0.15:
		_picture.flip_h = _heading.x < 0.0
	if kind == Kind.RABBIT:
		_show(HOP + mini(int(beat * 4.0), 3))
	else:
		_picture.rotation = 0.14 * sin(beat * TAU)
	_spill += delta
	if _spill >= SPILL_SECONDS:
		_spill = 0.0
		spilled.emit(position)


## Away from the hero, but not into a corner. Eight ways to go, the best one wins.
func _best_heading() -> Vector2:
	var best: Vector2 = _heading
	var best_worth: float = -INF
	for step in 8:
		var way: Vector2 = Vector2.from_angle(TAU * float(step) / 8.0)
		var there: Vector2 = position + way * 90.0
		var inside: Vector2 = there.clamp(Room.PLAY.position, Room.PLAY.end)
		var worth: float = inside.distance_to(_player.position) \
			- there.distance_to(inside) * 1.5 + way.dot(_heading) * 26.0
		if worth > best_worth:
			best_worth = worth
			best = way
	return best


func _caught() -> void:
	stage = Stage.SPENT
	_settle()
	_show(CAUGHT if kind == Kind.RABBIT else CHEST_OPEN)
	_squash()
	resolved.emit(kind, position)
	_tween.tween_interval(1.0)
	if kind == Kind.RABBIT:
		_tween.tween_callback(_show.bind(WAVING))
		_tween.tween_interval(0.9)
		_tween.tween_property(self, "modulate:a", 0.0, 0.5)
		_tween.tween_callback(clear_away)
	else:
		_tween.tween_callback(_show.bind(CHEST_EMPTY))


func _slip_away() -> void:
	stage = Stage.SPENT
	_settle()
	_show(WAVING if kind == Kind.RABBIT else CHEST_MIMIC)
	_squash()
	escaped.emit(kind)
	_tween.tween_interval(0.8)
	_tween.tween_property(self, "modulate:a", 0.0, 0.5)
	_tween.tween_callback(clear_away)


func _settle() -> void:
	_picture.position.y = FEET
	_picture.rotation = 0.0
	_shadow.modulate.a = 1.0


func _show(frame: int) -> void:
	_picture.region_rect = Rect2(
		float(frame % COLUMNS * CELL), float(frame / COLUMNS * CELL), float(CELL), float(CELL))


func _squash() -> void:
	if _tween != null:
		_tween.kill()
	_picture.scale = Vector2(DRAW_SCALE * 1.28, DRAW_SCALE * 0.74)
	_tween = create_tween()
	_tween.tween_property(_picture, "scale", Vector2.ONE * DRAW_SCALE, 0.42) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The ring on the ground: how far to stand, and how much longer.
func _draw() -> void:
	if kind == Kind.RABBIT or stage != Stage.WAITING:
		return
	var centre: Vector2 = Vector2(0.0, FEET - 4.0)
	var color: Color = tint()
	draw_set_transform(centre, 0.0, Vector2(1.0, 0.62))
	draw_circle(Vector2.ZERO, REACH, Color(color, 0.07 + 0.03 * sin(_clock * 3.0)))
	draw_arc(Vector2.ZERO, REACH, 0.0, TAU, 36, Color(color, 0.35), 1.5, true)
	if _hold > 0.0:
		draw_arc(Vector2.ZERO, REACH, -PI * 0.5, -PI * 0.5 + TAU * _hold, 36,
			Color(color.lightened(0.3), 0.95), 4.0, true)
