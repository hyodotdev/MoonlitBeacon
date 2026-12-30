extends Node

## Real fingers on the windows that open in the middle of a fight. The thumb that steers stays on the
## glass when they do, and one tap of another finger has to be enough.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")

var _failed: int = 0
var _checked: int = 0
var _arena: Node2D = null
var _relic: Control = null
var _choice: RunChoicePanel = null
var _picked: int = 0
var _made: Array[int] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	if not OS.has_environment("MOONLIT" + "_VAULT" + "_TEST" + "_ROOT"):
		printerr("run me through the regression runner")
		get_tree().quit(2)
		return
	seed(7)
	for key: String in Lessons.ORDER:
		Onboarding.mark_done(key)
	_arena = ARENA.instantiate() as Node2D
	add_child(_arena)
	for _frame in 6:
		await get_tree().process_frame
	_arena.set("_shielded", true)
	_arena.set("_spawn_timer", 9999.0)
	_arena.set("_raid_left", 9999.0)
	_relic = _arena.get("_relic") as Control
	_choice = _arena.get("_run_choice") as RunChoicePanel
	_relic.connect("picked", func(_what: Relic) -> void: _picked += 1)
	_choice.chosen.connect(func(_mode: int, made: int, _about: Variant) -> void: _made.append(made))
	await _test_cards()
	await _test_two_ways()
	await _test_one_at_a_time()
	get_tree().paused = false
	if _failed > 0:
		printerr("card touch test failed — ", _failed, "/", _checked, " case(s)")
		get_tree().quit(1)
		return
	print("card touch test passed — ", _checked, " case(s)")
	get_tree().quit(0)


func _check(ok: bool, what: String) -> void:
	_checked += 1
	if not ok:
		_failed += 1
		printerr("  ✗ ", what)


func _rest(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _finger(index: int, at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = index
	touch.position = get_viewport().get_screen_transform() * at
	touch.pressed = down
	Input.parse_input_event(touch)
	Input.flush_buffered_events()
	await get_tree().process_frame


func _tap(index: int, at: Vector2) -> void:
	await _finger(index, at, true)
	await _rest(0.06)
	await _finger(index, at, false)


func _middle(of: Control) -> Vector2:
	return of.get_global_rect().get_center()


func _test_cards() -> void:
	var cards: Array = _relic.get("_cards")
	var stick: Control = _arena.get("_stick") as Control
	var thumb := Vector2(150.0, 250.0)

	_relic.call("open")
	await _rest(0.6)
	await _tap(0, _middle(cards[0]))
	_check(_picked == 1 and not _relic.visible, "one tap takes a card")
	await _rest(0.1)

	# The thumb is steering when the cards come up, and stays where it is.
	await _finger(0, thumb, true)
	_check(int(stick.get("_touch_index")) == 0, "the thumb steers")
	_relic.call("open")
	await _rest(0.6)
	await _tap(1, _middle(cards[1]))
	_check(_picked == 2 and not _relic.visible, "one tap of another finger takes a card while the thumb rests")
	await _finger(0, thumb, false)
	if _relic.visible:
		await _rest(0.3)
		await _tap(1, _middle(cards[1]))
	await _rest(0.1)

	# The thumb goes up with the cards there, on one of them. It was not meant for that.
	_picked = 0
	await _finger(0, _middle(cards[1]), true)
	_relic.call("open")
	await _rest(0.6)
	await _finger(0, _middle(cards[1]), false)
	await _rest(0.1)
	_check(_picked == 0 and _relic.visible, "letting go of the stick over a card takes nothing")
	await _tap(0, _middle(cards[2]))
	_check(_picked == 1 and not _relic.visible, "and the first tap after it does")
	await _rest(0.1)
	_check((stick.call("get_value") as Vector2).is_zero_approx() and int(stick.get("_touch_index")) == -1,
		"nobody walks on by himself afterwards")

	# A finger that was on its way to something else comes down as they appear.
	_picked = 0
	_relic.call("open")
	await get_tree().process_frame
	await _finger(0, _middle(cards[0]), true)
	await _finger(0, _middle(cards[0]), false)
	_check(_picked == 0 and _relic.visible, "nothing is taken unseen")
	await _rest(0.4)
	# Down on one and up beside it: thought better of it.
	await _finger(0, _middle(cards[0]), true)
	var slide := InputEventScreenDrag.new()
	slide.position = get_viewport().get_screen_transform() * Vector2(20.0, 20.0)
	Input.parse_input_event(slide)
	Input.flush_buffered_events()
	await _finger(0, Vector2(20.0, 20.0), false)
	_check(_picked == 0 and _relic.visible, "nor by a finger that slides off")
	await _tap(3, _middle(cards[0]))
	_check(_picked == 1, "any finger will do")
	await _rest(0.1)


func _test_two_ways() -> void:
	var right: Button = _choice.get("_right_button") as Button
	await _finger(0, Vector2(150.0, 250.0), true)
	_choice.open_cycle(99)
	await _rest(0.6)
	await _tap(1, _middle(right))
	_check(_made == [RunChoicePanel.Choice.RIGHT] and not _choice.visible, "the same where a night splits in two")
	await _finger(0, Vector2(150.0, 250.0), false)
	_choice.close_without_choice()
	await _rest(0.1)


## Two cards that are owed never come right after each other, at the end of a round either.
func _test_one_at_a_time() -> void:
	_picked = 0
	_arena.set("_owed", 2)
	_arena.set("_last_offer", -99.0)
	_arena.call("_offer_relic")
	_check(_relic.visible and int(_arena.get("_owed")) == 1, "the first one is offered")
	await _rest(0.4)
	_arena.set("_cycle_decision_queued", true)
	await _tap(0, _middle((_relic.get("_cards") as Array)[0]))
	await _rest(0.3)
	_check(_picked == 1 and not _relic.visible, "the next one waits")
	_check(_choice.visible and int(_arena.get("_owed")) == 1, "the round is settled first, and it is still owed")
	_choice.close_without_choice()
