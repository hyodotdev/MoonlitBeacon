class_name FingerButtons
extends RefCounted

## The buttons of a window that opens in the middle of a fight.
##
## The thumb that steers rests on the glass when it opens. The engine makes a mouse of the first finger
## only, so a button never heard of the second one, and the window used to wait for every finger to be
## lifted besides: the first tap on a card was lost and people had to tap twice. Here each button listens
## to every finger by itself. A tap counts when it began on the button after the window could be seen;
## the thumb belongs to the stick and takes nothing when it is let go over a card.

signal tapped(index: int)

## Whoever touches the glass sooner than this after the window opened was on the way to something else.
const UNSEEN: float = 0.2

var armed: bool = false
var _buttons: Array[Button] = []
var _on: Dictionary = {}
var _turn: int = 0


func _init(buttons: Array[Button]) -> void:
	_buttons = buttons
	for index in buttons.size():
		buttons[index].pressed.connect(_take.bind(index))
		buttons[index].gui_input.connect(_feel.bind(index))


## The window is up. True once it can be used, false if it was closed or opened anew before that.
func wake() -> bool:
	sleep()
	var turn: int = _turn
	await _buttons[0].get_tree().create_timer(UNSEEN, true, false, true).timeout
	if turn != _turn:
		return false
	armed = true
	for button in _buttons:
		button.disabled = false
	return true


func sleep() -> void:
	_turn += 1
	armed = false
	_on.clear()
	for button in _buttons:
		button.disabled = true


func _feel(event: InputEvent, index: int) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null or not armed:
		return
	if touch.pressed:
		_on[touch.index] = index
		return
	var began: int = int(_on.get(touch.index, -1))
	_on.erase(touch.index)
	if began == index and not touch.canceled \
			and Rect2(Vector2.ZERO, _buttons[index].size).has_point(touch.position):
		_take(index)


## The first finger comes twice, as a mouse and as itself. Whoever listens closes the window with the first.
func _take(index: int) -> void:
	if armed:
		tapped.emit(index)
