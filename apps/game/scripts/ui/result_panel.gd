extends Control

## Panel that appears when a run ends. Win or lose, the same one.
##
## Only the copy changes. Win is yellow light, lose is red.
## Chapter 14: score lines count up one by one, then the rank stamp lands.

signal restart_requested
signal shrine_requested
## Spend a coin and continue in place.
signal continue_requested
## No coins: end this run and go to the shop to buy coins for the next one.
signal continue_purchase_requested
## Want to leave a name on the board. The button shows only for a ranking score.
signal record_requested
## Score total and rank stamp are both revealed. Follow-up copy opens only after this.
signal reveal_finished

const WIN_COLOR: Color = Paper.INK
const LOSE_COLOR: Color = Color(0.71, 0.16, 0.11)
## Return before cycle eight is a safe settlement; from cycle eight it is a kept-promise win.
const LEGEND_CYCLE: int = 8
## Her cottage with nobody home yet: the same picture, gone to sleep.
const HOME_ASLEEP: Color = Color(0.42, 0.48, 0.72)

## Time for one line to count from 0 to its value.
const ROW_SECONDS: float = 0.28
## Pause before moving to the next line.
const ROW_GAP: float = 0.08
## The total counts up a little more slowly.
const SUM_SECONDS: float = 0.42

## From the middle of the panel to the right edge of the hero's plate, less a breath.
const ROAD_HALF_GAP: float = 152.0

@onready var _dim: ColorRect = $Dim
@onready var _card: Panel = $Card
@onready var _title: Label = $Title
@onready var _epitaph: Label = $Epitaph
@onready var _detail: Label = $Detail
@onready var _values: Label = $Values
@onready var _sum: Label = $Sum
@onready var _sum_value: Label = $SumValue
@onready var _stamp: Label = $Stamp
@onready var _hero_body: TextureRect = $HeroBody
@onready var _hero_name: Label = $HeroName
## The hero of the run as the night showed them, live.
var _figure: FigureView = null
@onready var _window: TextureRect = $Window
@onready var _road: Label = $Road
@onready var _hint: Label = $Hint
@onready var _goal: Label = $Goal
@onready var _actions: HBoxContainer = $Actions
@onready var _continue: Button = $Actions/Continue
@onready var _retry: Button = $Actions/Retry
@onready var _shrine: Button = $Actions/Shrine
@onready var _record: Button = $Actions/Record

const DIM_WIN: Color = Color(0.10, 0.07, 0.03, 0.86)
const DIM_LOSE: Color = Color(0.02, 0.04, 0.09, 0.88)

var _accepting: bool = false
## The journey seal, allocated with the first result and never before. A seal
## built in the declaration would sit unparented on every unopened Result and
## leak its CanvasItem and texture at teardown.
var _seal: TextureRect = null

## Numbers currently on screen. The tween edits these and `_redraw()` draws.
var _rows: Array = []
var _shown: Array[int] = []
var _sum_shown: int = 0
var _score: Score = null
var _is_best: bool = false
var _reveal: Tween = null
var _reveal_finished: bool = false
var _overlay_blocked: bool = false


func _ready() -> void:
	visible = false
	_continue.pressed.connect(_request_continue)
	_retry.pressed.connect(_request_restart)
	_shrine.pressed.connect(_request_shrine)
	_record.pressed.connect(_request_record)


func show_result(
	won: bool, score: Score, is_best: bool, can_record: bool = false,
	places_restored: int = -1, hero_path: String = "", night: int = 0
) -> void:
	_accepting = false
	_reveal_finished = false
	_overlay_blocked = false
	# Decor hangs on first result, never in `_ready`: the arena holds this
	# panel closed and hidden decor would spend the node budget for nothing.
	if _seal == null:
		_seal = WorldChrome.seal(true)
	if _seal.get_parent() == null:
		_seal.anchor_left = 0.5
		_seal.anchor_top = 0.5
		_seal.anchor_right = 0.5
		_seal.anchor_bottom = 0.5
		_seal.offset_left = 120.0
		_seal.offset_top = -96.0
		_seal.offset_right = 240.0
		_seal.offset_bottom = 24.0
		add_child(_seal)
		move_child(_seal, _stamp.get_index())
	_set_actions_enabled(false)
	_score = score
	_is_best = is_best
	# Submit button shows only for a ranking score. Submit is optional —
	# asking for a name when they pressed play-again is just annoying.
	_record.visible = can_record
	# A run they returned from and settled is already over. Showing paid
	# continue then treats a win like a death, so it is only on a loss.
	_continue.visible = not won
	# A lost run is over: Retry starts over from the beginning, never from
	# the defeated segment. A settled run keeps the plain fresh-run retry.
	if not won:
		_retry.text = tr("RESULT_START_OVER")
	else:
		_retry.text = tr("RESULT_RETRY")
	_title.text = tr("RESULT_WIN") \
		if won and score.cycles >= LEGEND_CYCLE \
		else (tr("RESULT_ESCAPE") if won else tr("RESULT_LOSE"))
	_title.add_theme_color_override("font_color", WIN_COLOR if won else LOSE_COLOR)
	# One closing story line under the title. Same outcome split as the title:
	# road-home win, safe early return, or a lamp still waiting.
	var ending: String = "win" if won and score.cycles >= LEGEND_CYCLE \
		else ("escape" if won else "lose")
	_epitaph.text = tr("STORY_EPITAPH_" + ending.to_upper())
	# Falling is not empty-handed: Nari speaks in a dream, and she always knows a little more.
	if not won and night > 0 and not StoryNights.dream(night).is_empty():
		_epitaph.text = tr("NARI_DREAM") + ": " + StoryNights.dream(night)
	# Past the win the HUD counts Depth, so the result says it too: the same
	# `Expedition.depth()` the HUD reads, next to the closing story line. A
	# second line does not fit between title and score table, so it shares the
	# epitaph's full-width line. The Waves row keeps its points; this scores nothing.
	var deep: int = Expedition.depth(score.cycles)
	if deep > 0:
		_epitaph.text += ", " + tr("HUD_DEPTH") % deep
	# The ending you reach is written into the chronicle.
	Chronicle.mark("epitaph_" + ending)
	_refresh_road(ending, score, places_restored)
	if night > 0:
		_road.text = _story_line()
		_road.visible = true
		_clear_hero_plate()

	# Every line holds its place from the start; only the numbers count from 0.
	#
	# **Adding** lines one by one grows label height and overlaps other things.
	# That was only seen after rendering a fully filled screen, so fill from the start here.
	_rows = score.lines()
	_shown = []
	_shown.resize(_rows.size())
	_sum_shown = 0
	_redraw()

	_stamp.text = score.rank()
	_stamp.add_theme_color_override("font_color", Paper.PULP)
	_stamp.visible = false
	# The journey stamp behind the rank and the wash over the room: red for a
	# cleared gate, pale for a defeat. Same layout either way.
	_seal.texture = WorldChrome.SEAL_WIN if won else WorldChrome.SEAL_LOSE
	_dim.color = DIM_WIN if won else DIM_LOSE
	_refresh_hero(hero_path, won)

	_refresh_persistence_summary()
	_refresh_purchase_goal()
	_refresh_continue()
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)

	_reveal = create_tween()
	_reveal.tween_interval(0.35)                 # hold still while the panel appears
	for i in _rows.size():
		_reveal.tween_method(_set_row.bind(i), 0, int(_rows[i][1]), ROW_SECONDS)
		_reveal.tween_interval(ROW_GAP)
	_reveal.tween_method(_set_sum, 0, score.total(), SUM_SECONDS)
	_reveal.tween_callback(_finish_reveal)

	# A finger already down when the panel appears would restart immediately.
	# Wait one beat, then accept.
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree():
		return
	_accepting = true


## After reveal, if storage recovers and shard/new-record settlement finishes,
## fix only the numbers. Calling `show_result()` again would replay the reveal
## and the input delay.
func refresh_persistence(is_best: bool, run_shards: int) -> void:
	if _score == null:
		return
	_is_best = _is_best or is_best
	_score.shards = maxi(run_shards, 0)
	_refresh_persistence_summary()
	_refresh_purchase_goal()


func _refresh_persistence_summary() -> void:
	if _score == null:
		return
	var best: String = tr("RESULT_BEST_NEW") \
		if _is_best else tr("RESULT_BEST") % [Records.best_score, Records.best_rank]
	# Show shards earned too. **Unseen means they don't know they collected** —
	# it is the only thing that survives death, and if it is not on screen
	# there is no reason to start the next run.
	var balance: String = tr("RESULT_SHARD_BALANCE") % [_score.shards, Vault.shards]
	_hint.text = "%s   %s" % [best, balance]


## The road-home caption and Nari's cottage.
##
## The caption states the real state: how far the run reached and how many
## places it restored. The cottage answers Nari's opening message — lit only on
## an official win, dim on an early return, hidden on defeat — so the screen
## never claims she is home before the road is complete. A negative count
## (callers that predate the road) hides both. The reach always reads as a
## Wave count: past cycle 8 the epitaph above already carries Depth, and the
## card must not say it twice.
func _refresh_road(ending: String, score: Score, places: int) -> void:
	if places < 0:
		_road.visible = false
		_window.visible = false
		return
	var where: String = tr("HUD_WAVE") % maxi(score.cycles, 1)
	_road.text = tr("RESULT_ROAD") % [where, clampi(places, 0, 6)]
	_road.visible = true
	if ending == "lose":
		_window.visible = false
		return
	_window.modulate = Color.WHITE if ending == "win" else HOME_ASLEEP
	_window.visible = true


## Where the story stands and what it is still asking, so the last thing read is a reason to go on.
## A long question is wider than the gap beside the hero's name. It keeps clear of the plate by
## moving right, and only as far as it must.
func _clear_hero_plate() -> void:
	var half: float = _road.get_theme_font(&"font").get_string_size(_road.text,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, _road.get_theme_font_size(&"font_size")).x * 0.5
	var shift: float = maxf(half - ROAD_HALF_GAP, 0.0)
	_road.offset_left = shift
	_road.offset_right = shift


func _story_line() -> String:
	var done: int = Chronicle.nights_done()
	if done <= 0:
		return tr("NIGHT_NEXT") % 1
	var where: String = tr("NIGHT_COUNT_OF") % done if done <= StoryNights.MAIN_NIGHTS \
		else tr("TALE_COUNT") % StoryNights.tale_of(done + 1)
	return "%s: %s" % [where, StoryNights.open_question(done)]


## The journey record's hero plate: the actual completed run's full body on
## a dais, with the hero's name in its accent. `hero_path` is the arena's
## run-start snapshot, never a fresh vault read, so a later shrine selection
## cannot rewrite who fought this run. Empty hides the plate.
func _refresh_hero(hero_path: String, won: bool) -> void:
	var hero: Hero = load(hero_path) as Hero \
		if not hero_path.is_empty() else null
	if hero == null:
		_hero_body.visible = false
		_hero_name.visible = false
		return
	if _figure == null:
		_figure = FigureView.new(Vector2(132.0, 128.0), 0.8)
		_figure.yaw = 0.35
		_hero_body.add_child(_figure)
		_hero_body.texture = _figure.get_texture()
	_figure.show_hero(hero)
	_figure.show_every = 4.2 if won else 0.0
	_hero_body.visible = true
	_hero_name.text = tr(hero.display_name)
	_hero_name.add_theme_color_override("font_color", Paper.ink_of(hero.accent))
	_hero_name.visible = true
	if _hero_body.get_node_or_null("Dais") == null:
		var dais: TextureRect = WorldChrome.dais()
		dais.name = &"Dais"
		dais.show_behind_parent = true
		dais.anchor_left = 0.0
		dais.anchor_top = 1.0
		dais.anchor_right = 1.0
		dais.anchor_bottom = 1.0
		dais.offset_left = 0.0
		dais.offset_top = -18.0
		dais.offset_right = 0.0
		dais.offset_bottom = 14.0
		_hero_body.add_child(dais)


func _refresh_purchase_goal() -> void:
	var next: Dictionary = Vault.next_purchase()
	if next.is_empty():
		_goal.text = tr("RESULT_GOAL_COMPLETE")
		_goal.add_theme_color_override("font_color", Color(0.15, 0.3, 0.46))
		return
	var cost: int = int(next.get("cost", 0))
	var name: String = str(next.get("name", ""))
	var accent: Color = next.get("accent", Color(0.96, 0.82, 0.5, 1))
	_goal.add_theme_color_override("font_color", Paper.ink_of(accent))
	if Vault.shards >= cost:
		_goal.text = tr("RESULT_GOAL_READY") % name
	else:
		_goal.text = tr("RESULT_GOAL_PROGRESS") % [name, cost - Vault.shards]


## One line's number is counting up.
func _set_row(value: int, index: int) -> void:
	_shown[index] = value
	_redraw()


func _set_sum(value: int) -> void:
	_sum_shown = value
	_redraw()


func _redraw() -> void:
	var names: PackedStringArray = []
	var values: PackedStringArray = []
	for i in _rows.size():
		names.append(str(_rows[i][0]))
		values.append(_grouped(_shown[i]))
	_detail.text = "\n".join(names)
	_values.text = "\n".join(values)
	_sum.text = tr("SCORE_TOTAL")
	_sum_value.text = _grouped(_sum_shown)


## 22220 reads as 22,220.
static func _grouped(value: int) -> String:
	var digits: String = str(value)
	var at: int = digits.length() - 3
	while at > 0:
		digits = digits.insert(at, ",")
		at -= 3
	return digits


## Appear large like a stamp, then shrink into place.
##
## Without `pivot_offset` the origin is top-left, so it stretches down-right then comes back.
func _stamp_in() -> void:
	_stamp.visible = true
	_stamp.pivot_offset = _stamp.size * 0.5
	_stamp.scale = Vector2.ONE * 2.4
	create_tween().tween_property(_stamp, "scale", Vector2.ONE, 0.22) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _finish_reveal() -> void:
	if _reveal_finished:
		return
	_reveal_finished = true
	_reveal = null
	_stamp_in()
	_set_actions_enabled(not _overlay_blocked)
	reveal_finished.emit()


## Wind the reveal to the end. From the second run they have already seen it.
func _skip_reveal() -> void:
	_reveal.kill()
	for i in _rows.size():
		_shown[i] = int(_rows[i][1])
	_sum_shown = _score.total()
	_redraw()
	_finish_reveal()


## While a higher modal is over the result, lock every result choice behind it.
##
## `_accepting` is owned by the reveal timer. Close the modal without a choice
## and restore the original result immediately; held-touch release is filtered
## separately by the modal above.
func set_overlay_blocked(value: bool) -> void:
	_overlay_blocked = value
	if not visible:
		return
	_set_actions_enabled(_reveal_finished and not _overlay_blocked)


func _set_actions_enabled(value: bool) -> void:
	_continue.disabled = not value or not _continue.visible
	_retry.disabled = not value
	_shrine.disabled = not value
	_record.disabled = not value
	_actions.modulate.a = 1.0 if value else 0.35
	# A pad with no pointer must still be able to leave the result screen.
	# Default is safe play-again, not paid continue; left/right reach the other choices.
	if value:
		_retry.grab_focus()


## Arcade continue. If they have coins, show how many remain; if not, the
## button is go-buy. **Do not put a price on the button** — the store sets
## display price per region, so they read it on the shop screen.
func _refresh_continue() -> void:
	# A receipt this scope already paid for retries its own revive — even
	# broke — instead of sending the player to buy another coin.
	if not Vault.scoped_continue_txn().is_empty():
		_continue.text = tr("RESULT_CONTINUE_RETRY")
		return
	var coins: int = Vault.continue_coins
	if coins > 0:
		_continue.text = tr("RESULT_CONTINUE_COINS") % coins
	else:
		_continue.text = tr("RESULT_CONTINUE_BUY")


func _request_continue() -> void:
	if not _accepting or _overlay_blocked or _continue.disabled:
		return
	_accepting = false
	if Vault.continue_coins > 0 \
			or not Vault.scoped_continue_txn().is_empty():
		continue_requested.emit()
		return
	continue_purchase_requested.emit()


## Restore the result screen when continue did not go through (balance lost,
## save failed). The reveal already finished, so only re-accept a choice.
func reopen_after_failed_continue() -> void:
	visible = true
	_refresh_continue()
	_set_actions_enabled(not _overlay_blocked)
	_accepting = true


func _request_restart() -> void:
	if not _accepting or _overlay_blocked or _retry.disabled:
		return
	_accepting = false
	restart_requested.emit()


func _request_shrine() -> void:
	if not _accepting or _overlay_blocked or _shrine.disabled:
		return
	_accepting = false
	shrine_requested.emit()


func _request_record() -> void:
	if not _accepting or _overlay_blocked or _record.disabled:
		return
	_accepting = false
	record_requested.emit()


## Tap during the reveal to wind the count to the end. After the reveal, the
## two buttons take the choice.
##
## `_unhandled_input` alone **cannot skip the reveal on device.** The virtual
## stick covers half the screen with `mouse_filter = STOP` and takes the
## touch first, so unhandled input never reaches here. After complete, a tap
## on empty space is deliberately a no-op so they do not pick `Retry` or
## `Shrine` by accident.
##
## On desktop any key wakes `_unhandled_input`, so **PC testing never sees
## it and only the phone is blocked.** That is how it was actually missed.
func _gui_input(event: InputEvent) -> void:
	_try_accept(event)


## Keyboard does not go through GUI picking. That path arrives here.
func _unhandled_input(event: InputEvent) -> void:
	_try_accept(event)


func _try_accept(event: InputEvent) -> void:
	if not _accepting or not visible or _overlay_blocked:
		return
	var pressed: bool = false
	if event is InputEventScreenTouch:
		pressed = (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		pressed = (event as InputEventMouseButton).pressed
	elif event is InputEventKey:
		var key: InputEventKey = event
		pressed = key.pressed and not key.echo
	elif event is InputEventJoypadButton:
		pressed = (event as InputEventJoypadButton).pressed
	if not pressed:
		return

	# If the reveal is running, skip that first. This tap does not restart.
	if _reveal != null:
		get_viewport().set_input_as_handled()
		_skip_reveal()
	# After reveal, only a focused real button is handled. Treat any key as
	# play-again and a pad restarts the run before continue/shrine/records
	# can be chosen.
