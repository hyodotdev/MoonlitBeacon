extends Node

## Spares the battery where nobody can see the difference.
##
## Up to 5.2.0 the game drew as often as the screen could show: 120 pictures a second on a newer
## phone, each of them in every pixel the phone has, also behind the pause menu, and the screen never
## went dark by itself. The rules of the fight count thirty times a second whatever is drawn, so none
## of this changes how the game plays.

## As often as a fight is drawn. A screen that shows 144 gets every second one.
const FIGHT_RATE: float = 60.0
## A menu that nobody touches.
const REST_RATE: int = 30
## Seconds without a touch before a stopped fight, and before the title, rests. The cards and the
## menus have finished opening by then.
const STILL_PAUSED: float = 3.0
const STILL_TITLE: float = 20.0
## The 3D picture has at most so many lines. Words, buttons and the HUD keep every pixel.
const LINES: float = 1080.0
const LOOK_EVERY: float = 0.5

## Set by the arena while a fight stands. Anything else is the title or a menu.
var fighting: bool = false:
	set(value):
		fighting = value
		_still = 0.0
		_look()

var _still: float = 0.0
var _left: float = 0.0
var _was_paused: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		set_process(false)
		set_process_input(false)
		return
	get_viewport().size_changed.connect(_fit)
	_fit()
	_look()


func _input(_event: InputEvent) -> void:
	var rested: bool = is_resting(fighting, get_tree().paused, _still)
	_still = 0.0
	if rested:
		_look()


func _process(delta: float) -> void:
	_still += delta
	_left -= delta
	var paused: bool = get_tree().paused
	if paused != _was_paused:
		_was_paused = paused
		_still = 0.0
		_left = 0.0
	if _left <= 0.0:
		_left = LOOK_EVERY
		_look()


## Whether nothing moves that anybody waits for.
static func is_resting(in_fight: bool, paused: bool, still: float) -> bool:
	if in_fight and not paused:
		return false
	return still >= (STILL_PAUSED if in_fight else STILL_TITLE)


## Pictures a second for a screen that shows `refresh`. 0 leaves it to the screen: a limit close to
## the screen's own rhythm only makes it stumble.
static func rate_for(refresh: float, resting: bool) -> int:
	if resting:
		return REST_RATE
	if refresh <= FIGHT_RATE + 6.0:
		return 0
	var even: float = refresh / roundf(refresh / FIGHT_RATE)
	return roundi(even) if even >= FIGHT_RATE - 6.0 and even <= FIGHT_RATE + 14.0 else int(FIGHT_RATE)


static func scale_for(size: Vector2) -> float:
	return clampf(LINES / maxf(minf(size.x, size.y), 1.0), 0.5, 1.0)


func _look() -> void:
	if not is_processing():
		return
	var resting: bool = is_resting(fighting, get_tree().paused, _still)
	var rate: int = rate_for(DisplayServer.screen_get_refresh_rate(), resting)
	if Engine.max_fps != rate:
		Engine.max_fps = rate
	# In a fight the thumb may lie still for a while. Everywhere else the phone's own timer counts.
	var awake: bool = fighting and not get_tree().paused
	if DisplayServer.screen_is_kept_on() != awake:
		DisplayServer.screen_set_keep_on(awake)


func _fit() -> void:
	get_viewport().scaling_3d_scale = scale_for(Vector2(get_window().size))
