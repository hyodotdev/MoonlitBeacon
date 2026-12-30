class_name Lessons
extends Node

## What a newcomer is told, when, and in which order.
##
## Until 5.3.1 a tip was a line across the fight. In a first run of 95 seconds the bot met 37 of those
## lines; each one wiped out the one before, and "touch anywhere and drag to walk" could be read for 0.7
## seconds. Now whatever is met for the first time stops the night and is explained where it lies
## (`LessonCard`). One at a time, never two in a row without some play between them, and each once in a
## player's life (`Onboarding`). All of them can be read again from the pause (`LessonBook`).
##
## The arena calls `want()` the moment something happens. What cannot be shown now waits, and is dropped
## when what it is about is gone by then: it will come again.

## The order of the book, and of those that wait equally long.
const ORDER: Array[String] = [
	"move", "map", "auto", "blade", "unleash", "dash", "beacon", "gate", "guardian", "gift", "heart", "ember",
	"core", "chest", "moonstep", "graze", "solo", "toss", "nova", "break",
]
## Seconds of play between one and the next. What helps only now does not wait as long as the rest, and goes
## first when several are waiting.
const REST: float = 6.5
const GAP: Dictionary = {
	"move": 0.0, "break": 0.5, "beacon": 1.2, "gate": 1.2, "guardian": 1.2, "toss": 1.2, "auto": 2.5, "heart": 2.5,
	"blade": 3.5, "unleash": 3.5, "dash": 4.5,
	"chest": 2.5, "core": 5.0, "ember": 5.0,
}
## Someone deep in a run knows how to walk. Until this cycle the basics are explained as well.
const BASICS_UNTIL: int = 2
## Basics that are told to those deep in a run as well: they are new to them (blades since 5.4.0, chests
## since 5.4.0).
const FOR_ALL: Array[String] = ["blade", "chest"]
## The finer points wait until the first beacon burns: before that there is enough to take in.
const LATER: Array[String] = ["graze", "solo", "nova", "moonstep"]

signal opened(key: String)
signal closed(key: String)

var card: LessonCard = null
var _waiting: Dictionary = {}
var _rest: float = 0.0
## A night opens before anything in it is explained.
var _opening: float = 0.7


static func title_of(key: String) -> String:
	return "LESSON_%s" % key.to_upper()


static func gap_of(key: String) -> float:
	return GAP.get(key, REST)


## The name of a lesson in the player's language. What circles is called by its name.
static func title(key: String, guard: String) -> String:
	var line: String = TranslationServer.translate(title_of(key))
	return line % TranslationServer.translate("GUARD_" + guard.to_upper()) if line.contains("%s") else line


static func text_of(key: String) -> String:
	return "LESSON_%s_TEXT" % key.to_upper()


## Ask for one. `spots` returns what to light on the screen, an empty list when it is gone; `press` is
## called when the lit thing itself is tapped.
func want(key: String, spots: Callable, press: Callable = Callable()) -> void:
	if _waiting.has(key) or Onboarding.is_done(key) or card != null:
		return
	_waiting[key] = [spots, press]


func is_waiting(key: String) -> bool:
	return _waiting.has(key)


func is_open() -> bool:
	return card != null


## Something else has just been explained. The next one gives it time.
func rest() -> void:
	_rest = REST


## Forget what is waiting: the run is over, or another place has opened.
func clear() -> void:
	_waiting.clear()


## `free` is whether anything may cover the screen now. Returns the key of the one to show, or nothing.
func tick(delta: float, free: bool) -> String:
	_rest = maxf(_rest - delta, 0.0)
	if not free or card != null:
		return ""
	_opening -= delta
	if _opening > 0.0:
		return ""
	var next: Array = _waiting.keys()
	next.sort_custom(func(a: String, b: String) -> bool:
		return ORDER.find(a) < ORDER.find(b) if gap_of(a) == gap_of(b) else gap_of(a) < gap_of(b))
	for key: String in next:
		if REST - _rest < gap_of(key):
			break
		if (_waiting[key][0] as Callable).call().is_empty():
			_waiting.erase(key)
			continue
		return key
	return ""


## Put the slip for `key` on `layer`, over everything that is there. The caller stops the night.
func show(key: String, over: Node, guard: String, tone: Color) -> LessonCard:
	var asked: Array = _waiting.get(key, [Callable(), Callable()])
	_waiting.erase(key)
	var spots: Array[Rect2] = []
	if (asked[0] as Callable).is_valid():
		spots.assign((asked[0] as Callable).call())
	card = LessonCard.new()
	over.add_sibling(card)
	card.finished.connect(_on_finished.bind(key))
	card.enough.connect(_on_enough)
	card.open(key, spots, guard, tone, asked[1] as Callable)
	Onboarding.mark_done(key)
	opened.emit(key)
	return card


func _on_finished(key: String) -> void:
	card = null
	_rest = REST
	closed.emit(key)


## "I know all this." The book in the pause still has them.
func _on_enough() -> void:
	_waiting.clear()
	for key: String in Onboarding.KEYS + Onboarding.MOMENT_KEYS:
		Onboarding.mark_done(key)
