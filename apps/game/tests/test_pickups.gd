extends Node

## What is seen to touch is taken: embers, stars and dew against the drawn hero.
##
##     node scripts/godot-run.mjs --timeout 60 res://tests/test_pickups.tscn

const EMBER: PackedScene = preload("res://scenes/items/moon_ember.tscn")
const CORE: PackedScene = preload("res://scenes/items/missile_core.tscn")
const DEW: PackedScene = preload("res://scenes/items/moon_dew.tscn")
const STEP: float = 1.0 / 30.0
const DASH: float = 320.0

var _checked: int = 0
var _failed: int = 0
var _hero: Node2D = null


func _ready() -> void:
	PickupMagnet.scale = 1.0
	_hero = Node2D.new()
	add_child(_hero)
	_rule()
	_edges()
	_dash()
	_young_ember()
	print("pickups: %d checks, %d failed" % [_checked, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _rule() -> void:
	var thing := Rect2(-5.0, -5.0, 10.0, 10.0)
	for place: Array in [["left", Vector2(-17.9, 0.0), true], ["left, a pixel off", Vector2(-19.0, 0.0), false],
			["over the head", Vector2(0.0, -52.9), true], ["higher", Vector2(0.0, -54.0), false],
			["under the feet", Vector2(0.0, 7.9), true], ["lower", Vector2(0.0, 9.0), false]]:
		var feet: Vector2 = -(place[1] as Vector2)
		_expect(PickupMagnet.touches(thing, feet, feet) == bool(place[2]), "a thing %s" % place[0])
	_expect(PickupMagnet.touches(thing, Vector2(-20.0, 0.0), Vector2(20.0, 0.0)), "a step across it counts")
	_expect(not PickupMagnet.touches(thing, Vector2(-20.0, 60.0), Vector2(20.0, 60.0)), "a step past it does not")
	_expect(not PickupMagnet.touches(thing, Vector2(-23.0, 0.0), Vector2(0.0, 58.0)), "nor one that only cuts the corner of its box")
	_expect(not PickupMagnet.touches(thing, Vector2(-200.0, 0.0), Vector2(200.0, 0.0)), "a new room is no step")


## On every side: just in touch is taken at the first look, clear of it is not.
func _edges() -> void:
	for kind: String in ["ember", "gold ember", "star", "dew"]:
		var drawn: Rect2 = _drawn(kind)
		var body: Rect2 = PickupMagnet.BODY
		for side: Array in [["left", Vector2(body.position.x - drawn.end.x, -20.0), Vector2.LEFT],
				["right", Vector2(body.end.x - drawn.position.x, -20.0), Vector2.RIGHT],
				["above", Vector2(0.0, body.position.y - drawn.end.y), Vector2.UP],
				["below", Vector2(0.0, body.end.y - drawn.position.y), Vector2.DOWN]]:
			var edge: Vector2 = side[1]
			var out: Vector2 = side[2]
			_expect(_taken(kind, edge - out), "%s touching on the %s is taken" % [kind, side[0]])
			_expect(not _taken(kind, edge + out * 1.5), "%s clear on the %s is not" % [kind, side[0]])


## A dash straight through, at the pace of the game, from every start of the step.
func _dash() -> void:
	for kind: String in ["ember", "gold ember", "star", "dew"]:
		for start in 11:
			var item: Node2D = _lay(kind, Vector2(0.0, 0.0))
			var got: Array[bool] = [false]
			item.connect("collected", func(_a: Variant = null, _b: Variant = null) -> void: got[0] = true)
			_hero.position = Vector2(-80.0 - float(start), 14.0)
			for tick in 18:
				item.call("_physics_process", STEP)
				_hero.position.x += DASH * STEP
			_expect(got[0], "%s is taken by a dash (%d)" % [kind, start])
			item.free()


## It is seen to pop up before it is taken, and no longer than that.
func _young_ember() -> void:
	var item: Node2D = _lay("ember", Vector2.ZERO)
	item.set("_age", 0.0)
	item.set("_velocity", Vector2.ZERO)
	_hero.position = Vector2.ZERO
	var seconds: float = 0.0
	while seconds < 1.0 and not bool(item.get("_taken")):
		item.call("_physics_process", STEP)
		seconds += STEP
	_expect(seconds >= 0.15 and seconds <= 0.3, "an ember underfoot is taken after its pop (%.2f s)" % seconds)
	item.free()


func _drawn(kind: String) -> Rect2:
	match kind:
		"star":
			return Rect2(-9.5, -12.5, 19.0, 21.0)
		"dew":
			return Rect2(-8.0, -11.0, 16.0, 19.0)
	var large: float = 1.3 if kind == "gold ember" else 1.0
	return Rect2(MoonEmber.DRAWN.position * large, MoonEmber.DRAWN.size * large)


func _taken(kind: String, from_feet: Vector2) -> bool:
	_hero.position = Vector2(300.0, 200.0)
	var item: Node2D = _lay(kind, _hero.position + from_feet)
	item.call("_physics_process", 0.0001)
	var taken: bool = bool(item.get("_taken"))
	item.free()
	return taken


func _lay(kind: String, at: Vector2) -> Node2D:
	var item: Node2D = {"star": CORE, "dew": DEW}.get(kind, EMBER).instantiate()
	item.set("target", _hero)
	item.position = at
	if kind == "gold ember":
		item.set("elite", true)
	add_child(item)
	item.set_physics_process(false)
	if item is MoonEmber:
		item.set("_age", 0.3)
		item.set("_velocity", Vector2.ZERO)
	return item


func _expect(passed: bool, what: String) -> void:
	_checked += 1
	if passed:
		return
	_failed += 1
	push_error("pickups: " + what)
