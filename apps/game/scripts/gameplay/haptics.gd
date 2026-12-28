class_name Haptics
extends RefCounted

## The phone's own shake, for the few moments worth feeling in the hand.
##
## Silent on a desktop, silent when the player turned it off, and never closer together
## than `GAP_MSEC`: a motor that buzzes at every kill is noise, not weight.

const TAP: int = 12
const THUMP: int = 26
const FALL: int = 70
const GAP_MSEC: int = 90

static var _last_msec: int = -1000


static func play(milliseconds: int, strength: float = 0.6) -> void:
	if not CombatFeel.vibration or not OS.has_feature("mobile"):
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_msec < GAP_MSEC and milliseconds < FALL:
		return
	_last_msec = now
	Input.vibrate_handheld(milliseconds, clampf(strength, 0.0, 1.0))
