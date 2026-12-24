class_name HitStop
extends RefCounted

## The short stop of a heavy blow, and the slow breath after a guardian falls.
##
## One stop at a time: a new request may lengthen the one that is running but they
## never queue up, and ordinary blows share a budget so a build that lands six heavy
## hits a second does not play at three-quarter speed. Only a guardian's fall is
## outside it.
##
## The engine's own scale is remembered and given back, whatever it was (the play bot
## runs at 3), and only if nobody else changed it in the meantime.

## Not zero: at zero nothing would tick, this included.
const STOP_SCALE: float = 0.04
## Share of ordinary time that may be spent stopped.
const BUDGET_SHARE: float = 0.08
const BUDGET_MAX: float = 0.09
## Below this a stop is not felt, only paid for: it still lasts a whole frame, so a trickle of
## them would hold every other frame.
const SHORTEST: float = 0.03

var enabled: bool = true

var _left: float = 0.0
var _breath_left: float = 0.0
var _breath_scale: float = 1.0
var _budget: float = BUDGET_MAX
var _base: float = 1.0
var _applied: float = 1.0
var _held: bool = false
var _began: int = -1


func is_holding() -> bool:
	return _held


## Stop for `seconds` of real time, as far as the budget allows.
func hold(seconds: float) -> void:
	if not enabled or _breath_left > 0.0:
		return
	var granted: float = minf(seconds - _left, _budget)
	if granted < minf(SHORTEST, seconds) or granted <= 0.0:
		return
	_budget -= granted
	_left += granted
	_apply(STOP_SCALE)


## Stop, then run slow for a while: the fall of a guardian. Outside the budget.
func fall(stop_seconds: float, breath_seconds: float, breath_scale: float) -> void:
	if not enabled:
		return
	_left = maxf(_left, stop_seconds)
	_breath_left = breath_seconds
	_breath_scale = breath_scale
	_apply(STOP_SCALE)


## `delta` is the frame's scaled delta; the time that passed without the stop is worked
## out from it. The frame a stop begins in was measured before the clock changed, so it
## does not count.
func tick(delta: float) -> void:
	if not _held:
		_budget = minf(_budget + delta * BUDGET_SHARE, BUDGET_MAX)
		return
	if not is_equal_approx(Engine.time_scale, _applied):
		# Somebody else set the clock while it was held. Theirs stands.
		_forget()
		return
	if Engine.get_process_frames() == _began:
		return
	var real: float = delta * _base / maxf(_applied, 0.001)
	if _left > 0.0:
		_left -= real
		if _left > 0.0:
			return
		# A stop ends on a frame, not on time. What it ran over comes off the next ones.
		_budget += _left
		_left = 0.0
		if _breath_left > 0.0:
			_apply(_breath_scale)
			return
	elif _breath_left > 0.0:
		_breath_left -= real
		if _breath_left > 0.0:
			# Speed comes back over the last part, so the end is not a second jolt.
			_apply(lerpf(1.0, _breath_scale, clampf(_breath_left / 0.25, 0.0, 1.0)))
			return
	release()


## Give the clock back now: pause, result, travel, exit.
func release() -> void:
	if _held and is_equal_approx(Engine.time_scale, _applied):
		Engine.time_scale = _base
	_forget()


func _forget() -> void:
	_held = false
	_left = 0.0
	_breath_left = 0.0


func _apply(scale: float) -> void:
	if not _held:
		_base = Engine.time_scale
		_held = true
		_began = Engine.get_process_frames()
	_applied = _base * scale
	Engine.time_scale = _applied
