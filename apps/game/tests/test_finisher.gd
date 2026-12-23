extends Node

## What circles the hero is saved up and thrown, and what the night throws comes down where it said.
##
## The gauge, the six ways a finisher goes off, that everything thrown is spent, and that something
## thrown in a high bow stays off the hero who leaves its mark.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const SPIRIT: Script = preload("res://scripts/actors/spirit.gd")
const HEROES: Array[String] = ["warden", "dancer", "keeper", "knight", "eclipse", "sage"]

var _failed: int = 0
var _checked: int = 0
var _through: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_gauge()
	_test_bow()
	await _test_night()
	# A script error ends a part without failing anything, so each one says when it got through.
	_expect(_through == 2 + HEROES.size(), "every part ran to its end (%d)" % _through)
	print("finisher: %d checks, %d failed" % [_checked, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _test_gauge() -> void:
	var gauge := Finisher.new()
	_expect(gauge.pieces() == 0 and gauge.part() == 0.0, "it starts empty")
	var forged: int = 0
	for kill in int(Finisher.full_at(1)):
		forged += int(gauge.gain(Finisher.KILL, 1))
	_expect(forged == Finisher.PIECES and gauge.is_full(), "a night's first pack forges all six (%d)" % forged)
	gauge.gain(50.0, 1)
	_expect(gauge.pieces() == Finisher.PIECES, "and never a seventh")
	gauge.spend()
	_expect(gauge.pieces() == 0 and gauge.spent == 1, "thrown is spent")
	for cycle in range(2, 120):
		_expect(Finisher.full_at(cycle) >= Finisher.full_at(cycle - 1), "a later night asks for more")
	_expect(Finisher.full_at(1000) == Finisher.FULL_MOST, "but not for ever")
	_expect(Finisher.GUARDIAN / Finisher.full_at(5) > 1.0, "a guardian fight fills it at least once")
	_through += 1


## Something thrown: up, over and down on its mark, and the slowest hero can be gone by then.
func _test_bow() -> void:
	var slowest: float = INF
	for hero: String in HEROES:
		slowest = minf(slowest, (load("res://resources/heroes/%s.tres" % hero) as Hero).speed_scale * Player.DEFAULT_SPEED)
	_expect(slowest * SPIRIT.TOSS_FUSE > (SPIRIT.TOSS_RADIUS + GroundBurst.BODY_REACH) * 2.5,
		"the slowest hero leaves the circle in good time")
	var target := Node2D.new()
	add_child(target)
	var hits: Array[int] = [0]
	var hit := func(_at: Vector2) -> void: hits[0] += 1
	var mark: GroundBurst = GroundBurst.toss(self, Vector2(-160, 0), Vector2.ZERO, 25.0, 1.0,
		Color.WHITE, target, hit, 7)
	var highest: float = 0.0
	for tick in 29:
		var spot: Vector3 = mark.falling()
		highest = maxf(highest, spot.z)
		mark._physics_process(1.0 / 30.0)
	_expect(highest > Flight.HEIGHT * 2.5, "it flies high over everybody (%.0f)" % highest)
	_expect(mark.falling().z < 14.0 and Vector2(mark.falling().x, mark.falling().y).length() < 8.0,
		"and comes down on its mark")
	_expect(hits[0] == 0, "nobody is hurt while it is in the air")
	mark._physics_process(0.1)
	_expect(hits[0] == 1, "whoever still stands there is")
	_expect(mark.falling() == Vector3.INF, "then nothing is in the air")
	mark.free()
	target.position = Vector2(40, 0)
	var left: GroundBurst = GroundBurst.toss(self, Vector2(-160, 0), Vector2.ZERO, 25.0, 0.1,
		Color.WHITE, target, hit, 7)
	left._physics_process(0.2)
	_expect(hits[0] == 1, "whoever has left is not")
	left.free()
	var off: GroundBurst = GroundBurst.toss(self, Vector2(-160, 0), Vector2.ZERO, 25.0, 1.0,
		Color.WHITE, target, hit, 7)
	GroundBurst.call_off(get_tree(), 8)
	_expect(not off.is_queued_for_deletion(), "somebody else falling changes nothing")
	GroundBurst.call_off(get_tree(), 7)
	_expect(off.is_queued_for_deletion(), "it goes out when whoever threw it falls")
	var leap: GroundBurst = GroundBurst.mark(self, Vector2.ZERO, 25.0, 1.0, Color.WHITE, target, hit)
	leap._physics_process(0.9)
	_expect(leap.falling() == Vector3.INF, "a plain mark has nothing over it")
	leap.queue_free()
	target.queue_free()
	for night in range(1, 60):
		for draw in 20:
			var tune: int = SpiritSolo.pick(night)
			_expect(night > 1 or tune != SpiritSolo.Tune.TOSS, "nobody throws on the first night")
	_through += 1


func _test_night() -> void:
	for index in HEROES.size():
		var request: FileAccess = FileAccess.open("user://test_hero.request", FileAccess.WRITE)
		request.store_string("res://resources/heroes/%s.tres" % HEROES[index])
		request.close()
		var arena := ARENA.instantiate() as Node2D
		add_child(arena)
		for _i in 5:
			await get_tree().process_frame
		arena.call("debug_shield")
		arena.set("_spawn_timer", 9999.0)
		arena.set("_raid_left", 9999.0)
		await _test_hero(arena, HEROES[index], index == 0)
		arena.queue_free()
		await get_tree().process_frame


func _test_hero(arena: Node2D, name_of: String, first: bool) -> void:
	var player := arena.get("_player") as Player
	var gauge := arena.get("_finisher") as Finisher
	arena.call("_charge_finisher", Finisher.full_at(1) * 0.5)
	var ring := arena.get("_ring") as MoonRing
	_expect(ring != null and ring.forged == 3, "%s: half a gauge is three pieces" % name_of)
	if ring == null:
		return
	var owned: int = ring.count
	_expect(ring.visible_count() == owned + 3, "%s: and they all circle" % name_of)
	arena.call("_recompute")
	ring = arena.get("_ring") as MoonRing
	_expect(ring != null and ring.forged == 3, "%s: losing a relic does not lose them" % name_of)
	if ring == null:
		return
	arena.call("_charge_finisher", 999.0)
	for spirit in (arena.get("_spirits") as Array).duplicate():
		if is_instance_valid(spirit):
			spirit.queue_free()
	(arena.get("_spirits") as Array).clear()
	arena.call("_tick_finisher", 0.01)
	_expect(gauge.is_full(), "%s: it waits for company" % name_of)
	var crowd: Array[Node2D] = []
	for way in 6:
		var spirit: Node2D = arena.call("_summon", player.position + Vector2.from_angle(float(way) * 1.05) * 74.0,
			"res://resources/stalker.tres", 5000.0) as Node2D
		crowd.append(spirit)
	for _i in 200:
		if gauge.spent > 0:
			break
		await get_tree().process_frame
	_expect(gauge.spent == 1 and gauge.pieces() == 0, "%s: it goes off by itself and is spent" % name_of)
	_expect(ring.visible_count() == 0, "%s: nothing circles while it is thrown" % name_of)
	var storm := arena.get("_storm") as BladeStorm
	_expect(storm != null and storm.pieces.size() == mini(owned + 6, MoonRing.MAX_VISIBLE_ORBS),
		"%s: all that circled is thrown" % name_of)
	if first:
		var field := arena.get("_bullets") as BulletField
		field.spawn(player.position + Vector2(70, 0), 0.0, 0.1)
	var began: int = Time.get_ticks_msec()
	var hits: int = 0
	while is_instance_valid(storm) and Time.get_ticks_msec() - began < 6000:
		# Every tick, or a slow frame that holds several would hide the last blows.
		hits = maxi(hits, storm.hits)
		await get_tree().physics_frame
	_expect(not is_instance_valid(storm), "%s: it ends" % name_of)
	_expect(hits >= 4, "%s: it strikes the crowd (%d)" % [name_of, hits])
	for _i in 200:
		if not ring.away:
			break
		await get_tree().process_frame
	_expect(not ring.away and ring.visible_count() == owned + ring.forged, "%s: what a relic gave comes back" % name_of)
	_through += 1


func _expect(passed: bool, what: String) -> void:
	_checked += 1
	if passed:
		return
	_failed += 1
	push_error("finisher: " + what)
