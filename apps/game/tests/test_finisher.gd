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
	_test_ranks()
	_test_gauge()
	_test_bow()
	await _test_night()
	# A script error ends a part without failing anything, so each one says when it got through.
	_expect(_through == 3 + HEROES.size(), "every part ran to its end (%d)" % _through)
	print("finisher: %d checks, %d failed" % [_checked, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


## The dearer the hero, the grander it looks.
func _test_ranks() -> void:
	var before: float = -1.0
	for index in HEROES.size():
		var hero := load("res://resources/heroes/%s.tres" % HEROES[index]) as Hero
		var price: float = 0.0
		for product: String in Shop.CATALOG:
			if product.ends_with("hero_" + HEROES[index]):
				price = str(Shop.CATALOG[product]["usd_price"]).trim_prefix("$").to_float()
		_expect(int(BladeStorm.STYLES[hero.attack_profile]["show"]) == index, "%s: as grand as it is dear" % HEROES[index])
		_expect(price > before, "%s costs more than the one before (%.2f)" % [HEROES[index], price])
		before = price
	_through += 1


func _test_gauge() -> void:
	var gauge := Finisher.new()
	_expect(gauge.pieces() == 0 and gauge.part() == 0.0, "it starts empty")
	var forged: int = 0
	for kill in int(Finisher.full_at(1)):
		forged += int(gauge.gain(Finisher.KILL, 1))
	_expect(forged == Finisher.PIECES and gauge.is_full(), "a night's first packs forge all twelve (%d)" % forged)
	gauge.gain(50.0, 1)
	_expect(gauge.pieces() == Finisher.PIECES, "and never one more")
	gauge.spend()
	_expect(gauge.pieces() == 0 and gauge.spent == 1, "thrown is spent")
	gauge.gain(Finisher.full_at(1) * 0.49, 1)
	_expect(not gauge.is_ready() and gauge.pieces() == Finisher.READY - 1, "five are too few")
	gauge.gain(Finisher.full_at(1) * 0.02, 1)
	_expect(gauge.is_ready() and not gauge.is_full(), "six can be thrown, and there is room for more")
	for profile: int in BladeStorm.STYLES:
		_expect(is_equal_approx(BladeStorm.force_of(profile, Finisher.READY), 1.0), "six are the plain blow")
		var rains: bool = int(BladeStorm.STYLES[profile]["way"]) == BladeStorm.Way.FALL
		_expect(rains or BladeStorm.force_of(profile, Finisher.PIECES) >= 1.5, "twelve strike harder")
	for cycle in range(2, 120):
		_expect(Finisher.full_at(cycle) >= Finisher.full_at(cycle - 1), "a later night asks for more")
	_expect(Finisher.full_at(1000) == Finisher.FULL_MOST, "but not for ever")
	_expect(Finisher.GUARDIAN / Finisher.full_at(5) >= 1.0, "a guardian fight fills it once, or makes it ready twice")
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
	var button := arena.get("_finisher_button") as FinisherButton
	_expect(button.guard == StageShots.GUARDS[(arena.call("_hero_for_run") as Hero).attack_profile],
		"%s: the button shows what this hero saves up" % name_of)
	arena.call("_charge_finisher", Finisher.full_at(1) * 0.25)
	button.pressed.emit()
	_expect(gauge.pieces() == 3 and gauge.spent == 0, "%s: three are not enough to throw" % name_of)
	var ring := arena.get("_ring") as MoonRing
	_expect(ring != null and ring.forged == 3, "%s: a quarter of the gauge is three pieces" % name_of)
	if ring == null:
		return
	# Nobody gets one of them before this is looked at by itself (`_test_darts`).
	ring.set("_rest", 9999.0)
	var owned: int = ring.count
	_expect(ring.visible_count() == owned + 3, "%s: and they all circle" % name_of)
	arena.call("_recompute")
	ring = arena.get("_ring") as MoonRing
	_expect(ring != null and ring.forged == 3, "%s: losing a relic does not lose them" % name_of)
	if ring == null:
		return
	await _test_darts(arena, ring, name_of)
	ring.set("_rest", 9999.0)
	arena.call("_charge_finisher", 999.0)
	_expect(ring.visible_count() == mini(owned + 12, MoonRing.INNER + MoonRing.OUTER), "%s: twelve circle" % name_of)
	_expect(button.is_ready() and button.pieces == 12, "%s: the button says so" % name_of)
	for _i in 40:
		ring._physics_process(0.05)
	for index in ring.visible_count():
		for other in index:
			_expect(ring.spot(index).distance_to(ring.spot(other)) > MoonRing.ORB_SIZE * 1.5,
				"%s: no two in one spot" % name_of)
	for spirit in (arena.get("_spirits") as Array).duplicate():
		if is_instance_valid(spirit):
			spirit.queue_free()
	(arena.get("_spirits") as Array).clear()
	button.pressed.emit()
	_expect(gauge.is_full() and gauge.spent == 0, "%s: with nobody there nothing is wasted" % name_of)
	await _test_reach(arena, button, name_of)
	var crowd: Array[Node2D] = []
	for way in 6:
		var spirit: Node2D = arena.call("_summon", player.position + Vector2.from_angle(float(way) * 1.05) * 74.0,
			"res://resources/stalker.tres", 5000.0) as Node2D
		crowd.append(spirit)
	for _i in 600:
		if arena.call("_nearest_in", BladeStorm.REACH) != null:
			break
		await get_tree().process_frame
	for _i in 6:
		await get_tree().physics_frame
	_expect(gauge.is_full() and gauge.spent == 0, "%s: it never goes off by itself" % name_of)
	var held: int = ring.visible_count()
	button.pressed.emit()
	_expect(gauge.spent == 1 and gauge.pieces() == 0, "%s: a press throws it and it is spent" % name_of)
	_expect(button.pieces == 0, "%s: the button is empty again" % name_of)
	_expect(ring.visible_count() == 0, "%s: nothing circles while it is thrown" % name_of)
	var storm := arena.get("_storm") as BladeStorm
	_expect(storm != null and storm.pieces.size() == held,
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
	gauge.filled = 1.0
	arena.call("_sync_finisher")
	ring.away = true
	button.pressed.emit()
	_expect(gauge.is_full() and gauge.spent == 1, "%s: no press while the last ones are still away" % name_of)
	ring.away = false
	# What a run that goes on after a fall does.
	ring.free()
	arena.set("_ring", null)
	arena.call("_rebuild_aux_weapons")
	ring = arena.get("_ring") as MoonRing
	_expect(ring != null and ring.forged == Finisher.PIECES, "%s: after a fall what was saved circles again" % name_of)
	_through += 1


## A finisher that could not hit the only one there is not spent on them.
func _test_reach(arena: Node2D, button: FinisherButton, name_of: String) -> void:
	var gauge := arena.get("_finisher") as Finisher
	var player := arena.get("_player") as Player
	var reach: float = BladeStorm.reach_of((arena.call("_hero_for_run") as Hero).attack_profile)
	var far: Node2D = arena.call("_summon", player.position + Vector2(reach + 25.0, 0.0),
		"res://resources/stalker.tres", 5000.0) as Node2D
	for _i in 600:
		if far.is_attackable():
			break
		await get_tree().process_frame
	far.set_physics_process(false)
	far.global_position = player.global_position + Vector2(reach + 25.0, 0.0)
	button.pressed.emit()
	_expect(gauge.is_full() and gauge.spent == 0, "%s: nothing is thrown at who is out of reach" % name_of)
	(arena.get("_spirits") as Array).erase(far)
	far.queue_free()
	await get_tree().process_frame


## What goes round is not an ornament: whoever comes near gets one, it is spent, and what the finisher
## needs stays.
func _test_darts(arena: Node2D, ring: MoonRing, name_of: String) -> void:
	var gauge := arena.get("_finisher") as Finisher
	var player := arena.get("_player") as Player
	var spirits := arena.get("_spirits") as Array
	for spirit in spirits.duplicate():
		if is_instance_valid(spirit):
			spirit.queue_free()
	spirits.clear()
	gauge.filled = 3.5 / float(Finisher.PIECES)
	arena.call("_sync_finisher")
	ring.set("_rest", 0.0)
	ring._physics_process(0.02)
	_expect(gauge.pieces() == 3 and ring.darts.is_empty(), "%s: with nobody near none goes out" % name_of)
	var near: Node2D = arena.call("_summon", player.position + Vector2(84, 0), "res://resources/stalker.tres", 5000.0) as Node2D
	for _i in 600:
		if near.is_attackable():
			break
		await get_tree().process_frame
	near.set_physics_process(false)
	near.global_position = player.global_position + Vector2(84, 0)
	ring.set_physics_process(false)
	ring.darts.clear()
	gauge.filled = 3.5 / float(Finisher.PIECES)
	arena.call("_sync_finisher")
	ring.set("_rest", 0.0)
	var before: float = near.get("_health")
	ring._physics_process(0.02)
	_expect(ring.darts.size() == 1 and gauge.pieces() == 2 and ring.forged == 2, "%s: one goes for who is near and is spent" % name_of)
	ring._physics_process(0.02)
	_expect(ring.darts.size() <= 1 and gauge.pieces() == 2, "%s: and not all of them at once" % name_of)
	for _i in 60:
		ring._physics_process(0.02)
	_expect(ring.darts.is_empty() and float(near.get("_health")) < before, "%s: it strikes" % name_of)
	gauge.filled = 6.5 / float(Finisher.PIECES)
	arena.call("_sync_finisher")
	ring.set("_rest", 0.0)
	ring._physics_process(0.02)
	_expect(ring.darts.is_empty() and gauge.is_ready(), "%s: the six for the finisher are kept" % name_of)
	gauge.filled = 8.5 / float(Finisher.PIECES)
	arena.call("_sync_finisher")
	ring._physics_process(0.02)
	_expect(ring.darts.size() == 1 and gauge.pieces() == 7, "%s: what is over goes out" % name_of)
	spirits.erase(near)
	near.queue_free()
	await get_tree().process_frame
	ring._physics_process(0.02)
	_expect(ring.darts.is_empty() and gauge.pieces() == 8, "%s: with nobody left to strike it is back" % name_of)
	gauge.filled = 5.5 / float(Finisher.PIECES)
	arena.call("_sync_finisher")
	arena.call("_on_piece_back")
	_expect(gauge.is_ready(), "%s: one that comes back can be the sixth" % name_of)
	var said: Array = (arena.get("_numbers") as DamageNumbers).get("_numbers") as Array
	_expect(said.any(func(line: Dictionary) -> bool: return str(line["text"]) == tr("FINISHER_READY")),
		"%s: and that is said" % name_of)
	ring.set_physics_process(true)


func _expect(passed: bool, what: String) -> void:
	_checked += 1
	if passed:
		return
	_failed += 1
	push_error("finisher: " + what)
