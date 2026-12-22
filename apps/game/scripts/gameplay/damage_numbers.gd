class_name DamageNumbers
extends Node2D

## How hard that landed, as a number that hops off the spirit.
##
## One node writes all of them. Hits on the same spirit inside a tenth of a second join
## one number that swells instead of a stack nobody can read, and the pool is capped, so
## the late game shows its biggest numbers and not a curtain of them.

const GROUP: StringName = &"moonlit_numbers"
const LIFE: float = 0.46
const LIMIT: int = 22
const MERGE_SECONDS: float = 0.11
const FONT: Font = preload(
	"res://assets/third_party/fonts/Galmuri11-Bold-Multilingual.tres")
const SIZES: Array[int] = [8, 10, 13]
const TONES: Array[Color] = [
	Color(0.84, 0.93, 1.0), Color(1.0, 0.98, 0.9), Color(1.0, 0.84, 0.4)]
const INK: Color = Color(0.09, 0.07, 0.2)

## `{id, amount, at, drift, age, weight, pop, text}`
var _numbers: Array[Dictionary] = []


func _ready() -> void:
	add_to_group(GROUP)
	z_index = 24
	light_mask = 0
	set_process(false)


func active_count() -> int:
	return _numbers.size()


func clear() -> void:
	_numbers.clear()
	queue_redraw()


static func short(amount: int) -> String:
	if amount < 1000:
		return str(amount)
	if amount < 10000:
		return "%.1fk" % (floorf(float(amount) / 100.0) / 10.0)
	if amount < 1000000:
		return "%dk" % (amount / 1000)
	return "%.1fm" % (floorf(float(amount) / 100000.0) / 10.0)


func add_number(id: int, amount: int, at: Vector2, away: Vector2, weight: Impact.Weight) -> void:
	if amount <= 0 or not CombatFeel.numbers:
		return
	for number: Dictionary in _numbers:
		if int(number["id"]) == id and float(number["age"]) <= MERGE_SECONDS:
			number["amount"] = int(number["amount"]) + amount
			number["text"] = short(int(number["amount"]))
			number["weight"] = maxi(int(number["weight"]), weight)
			number["pop"] = 1.0
			return
	var spot: Vector2 = _free_spot(at + Vector2(randf_range(-3.0, 3.0), -20.0), short(amount))
	if not spot.is_finite():
		return
	if _numbers.size() >= LIMIT:
		# A light tick never pushes a big number off the screen.
		if weight == Impact.Weight.LIGHT:
			return
		_numbers.remove_at(0)
	_numbers.append({
		"id": id,
		"amount": amount,
		"text": short(amount),
		"at": spot,
		"drift": Vector2(away.x * 16.0 + randf_range(-5.0, 5.0), 0.0),
		"age": 0.0,
		"weight": weight,
		"pop": 1.0,
	})
	set_process(true)


## Beside the numbers that are already there, not on top of them. `Vector2.INF` when there is
## no room: a crowd struck at once says it with a handful of numbers, not a heap.
func _free_spot(wanted: Vector2, text: String) -> Vector2:
	var width: float = 6.0 + 8.0 * float(text.length())
	for step: Vector2 in [Vector2.ZERO, Vector2(1.0, -0.4), Vector2(-1.0, -0.5),
			Vector2(0.1, -1.0), Vector2(0.0, 1.0)]:
		var at: Vector2 = wanted + step * Vector2(width, 11.0)
		var taken: bool = false
		for number: Dictionary in _numbers:
			var other: Vector2 = number["at"]
			var apart: float = (width + 6.0 + 8.0 * float((number["text"] as String).length())) * 0.5
			if float(number["age"]) < LIFE * 0.75 \
					and absf(other.x - at.x) < apart * 0.9 and absf(other.y - at.y) < 9.0:
				taken = true
				break
		if not taken:
			return at
	return Vector2.INF


## A word instead of a number: a moonstep, a guardian broken. Always shown. With `carrier` it
## stays over that body, so a hero who dashed away does not leave the word behind.
func shout(text: String, at: Vector2, tone: Color, carrier: Node2D = null) -> void:
	_numbers.append({
		"id": 0, "amount": 0, "text": text, "at": at + Vector2(0.0, -26.0),
		"drift": Vector2.ZERO, "age": -0.35, "weight": Impact.Weight.HEAVY,
		"pop": 1.0, "tone": tone, "carrier": carrier,
		"offset": Vector2.ZERO if carrier == null else at - carrier.global_position})
	set_process(true)


func _process(delta: float) -> void:
	for index in range(_numbers.size() - 1, -1, -1):
		var number: Dictionary = _numbers[index]
		number["age"] = float(number["age"]) + delta
		var carrier: Variant = number.get("carrier")
		if carrier != null and is_instance_valid(carrier):
			number["at"] = (carrier as Node2D).global_position \
				+ (number["offset"] as Vector2) + Vector2(0.0, -26.0)
		number["pop"] = maxf(float(number["pop"]) - delta * 7.0, 0.0)
		if float(number["age"]) >= LIFE:
			_numbers.remove_at(index)
	if _numbers.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	for number: Dictionary in _numbers:
		var progress: float = clampf(float(number["age"]) / LIFE, 0.0, 1.0)
		var weight: int = int(number["weight"])
		var size: int = SIZES[weight]
		var text: String = number["text"]
		var width: float = FONT.get_string_size(
			text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
		# Up fast, then it hangs.
		var hop: float = (1.0 - pow(1.0 - progress, 3.0)) * (13.0 + 4.0 * float(weight))
		var pop: float = float(number["pop"])
		var scale_now: float = 1.0 + (0.25 + 0.08 * float(weight)) * pop * pop
		var tone: Color = (number.get("tone", TONES[weight]) as Color).lerp(Color.WHITE, pop * 0.6)
		tone.a = clampf((1.0 - progress) * 3.0, 0.0, 1.0)
		draw_set_transform(
			(number["at"] as Vector2) + (number["drift"] as Vector2) * progress
			+ Vector2(0.0, -hop), 0.0, Vector2.ONE * scale_now)
		var origin := Vector2(-width * 0.5, 0.0)
		draw_string_outline(FONT, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 4,
			Color(INK.r, INK.g, INK.b, tone.a * 0.92))
		draw_string(FONT, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, tone)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
