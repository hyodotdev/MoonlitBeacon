extends Node

## The rules combat feel is built on, in the real arena: how a blow lands, what a dash at the
## last moment is worth, what a streak pays, how a guardian breaks, and that every borrowed
## clock is given back.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")

var _checked: int = 0
var _failed: int = 0
var _arena: Node2D = null
var _player: Node2D = null


func _ready() -> void:
	_run.call_deferred()


## Hit by one blow, it lands another: a chain, a burst.
class Echo extends Node:
	var inner: Node = null
	var after: int = -1

	func take_damage(_amount: int, _from: Vector2) -> void:
		if inner != null:
			Impact.strike(inner, 1, Vector2.ZERO, Impact.Weight.LIGHT)
		after = Impact.current


func _run() -> void:
	_test_hit_stop()
	var outer := Echo.new()
	outer.inner = Echo.new()
	Impact.strike(outer, 1, Vector2.ZERO, Impact.Weight.HEAVY)
	_equal((outer.inner as Echo).after, int(Impact.Weight.LIGHT), "the inner blow has its own weight")
	_equal(outer.after, int(Impact.Weight.HEAVY), "and the outer one keeps its own")
	_equal(int(Impact.current), int(Impact.Weight.SOLID), "nothing is left behind")
	outer.inner.free()
	outer.free()
	_arena = ARENA.instantiate() as Node2D
	# This test runs through a pause; the arena must not.
	_arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_arena)
	await _frames(3)
	_player = _arena.get("_player") as Node2D
	_clear_field()
	await _test_blow_weights()
	await _test_defeat_is_one_node()
	await _test_moonstep()
	_test_blade_wave()
	await _test_nova()
	await _test_guardian_break()
	await _test_switches()
	await _test_clocks_come_back()
	await _test_settings()
	_finish()


## The stop is short, has a budget, never freezes for good and puts back the scale it found.
func _test_hit_stop() -> void:
	var stop: HitStop = HitStop.new()
	Engine.time_scale = 2.0
	stop.hold(0.05)
	_true(Engine.time_scale < 0.2, "a held blow nearly stops the clock")
	# It does not count the frame it began in; here a second goes by inside one frame.
	stop.set("_began", -1)
	for _i in 30:
		stop.tick(1.0 / 60.0 * Engine.time_scale)
	_near(Engine.time_scale, 2.0, 0.001, "and gives back the scale it found, not 1")
	var held: int = 0
	for _i in 600:
		stop.hold(0.085)
		stop.set("_began", -1)
		if stop.is_holding():
			held += 1
		stop.tick(1.0 / 60.0 * Engine.time_scale)
	_true(held < 120, "blows without end may not hold the game more than a fifth (%d of 600)" % held)
	stop.release()
	_near(Engine.time_scale, 2.0, 0.001, "release puts it back at once")
	Engine.time_scale = 1.0


func _test_blow_weights() -> void:
	var went: Array[float] = []
	for weight in [Impact.Weight.LIGHT, Impact.Weight.SOLID, Impact.Weight.HEAVY]:
		var spirit: Node2D = _put(Vector2(60, 0), "drifter", 9999)
		var from: Vector2 = spirit.global_position
		Impact.strike(spirit, 3, _player.global_position, weight)
		for _i in 30:
			spirit.call("_physics_process", 1.0 / 60.0)
			if spirit.global_position.x < from.x + (went[-1] if not went.is_empty() else 0.0) \
					and _i > 24:
				break
		went.append(spirit.global_position.x - from.x)
		_equal(int(spirit.get("_health")), 9996, "weight never changes damage")
		spirit.free()
	_true(went[0] < went[1] and went[1] < went[2],
		"a heavier blow throws further: %s" % str(went))
	_equal(Impact.current, Impact.Weight.SOLID, "a strike leaves no weight behind")
	await _frames(1)


## A felled spirit is gone at once; what flies is a drawing in the one defeat field.
func _test_defeat_is_one_node() -> void:
	_clear_field()
	await _frames(2)
	var before: int = get_tree().get_node_count()
	var spirit: Node2D = _put(Vector2(50, 0), "ember", 1)
	Impact.strike(spirit, 5, _player.global_position, Impact.Weight.SOLID)
	var field: DefeatField = _arena.get_node("Defeats") as DefeatField
	_equal(field.active_count(), 1, "its body is thrown")
	await _frames(3)
	_true(not is_instance_valid(spirit), "and the spirit itself has left the tree")
	_true(get_tree().get_node_count() <= before + 6,
		"a defeat adds no nodes but its loot")
	field.clear()


func _test_moonstep() -> void:
	_clear_field()
	var hearts: int = int(_arena.get("_health"))
	var from: Vector2 = _player.global_position + Vector2(12, 0)
	# Late in the dash it is an ordinary dodge that failed.
	_ready_to_be_hit()
	_player.call("dash", Vector2.RIGHT)
	_arena.set("_moonstep_spent", false)
	_player.set("_dash_left", 0.02)
	_arena.call("_on_player_hit", from)
	_equal(int(_arena.get("_moonsteps")), 0, "too late is no moonstep")
	_equal(int(_arena.get("_health")), hearts - 1, "and it costs a heart")
	hearts -= 1
	# Early in it, it is one.
	_ready_to_be_hit()
	_player.call("dash", Vector2.RIGHT)
	_arena.set("_moonstep_spent", false)
	var wait: float = float(_player.get("_dash_cooldown"))
	_arena.call("_on_player_hit", from)
	_equal(int(_arena.get("_moonsteps")), 1, "the first instant of a dash is a moonstep")
	_equal(int(_arena.get("_health")), hearts, "it costs no heart")
	_true(HostilePace.value < 0.6, "the night slows")
	_true(float(_player.get("_dash_cooldown")) < wait * 0.75, "the dash comes back sooner")
	_true(bool(_arena.get("_moonstep_primed")), "the next blow is primed")
	# Only once a dash.
	_arena.set("_invulnerable", 0.0)
	_arena.call("_on_player_hit", from)
	_equal(int(_arena.get("_moonsteps")), 1, "one moonstep to a dash")
	_equal(int(_arena.get("_health")), hearts - 1, "the second blow lands")
	for _i in 90:
		_arena.call("_tick_moment", 1.0 / 60.0)
	_near(HostilePace.value, 1.0, 0.001, "and the night finds its pace again")
	_arena.set("_health", int(_arena.get("_max_health")))
	_arena.set("_moonstep_primed", false)
	await _frames(1)


## The crescent a primary blade throws: it reaches past the tip for part of the damage, cuts
## each spirit once, and never cuts again what the blade itself has cut.
func _test_blade_wave() -> void:
	_clear_field()
	var weapons: Array[String] = []
	for id: String in HeroWeapons.HERO_IDS:
		var profile: Hero.AttackProfile = HeroWeapons.profile_of(id)
		if HeroWeapons.melee_spec(profile).has("wave"):
			weapons.append(id)
			_true(HeroWeapons.primary_side(profile) == HeroWeapons.Side.MELEE,
				id + ": only a primary blade throws a crescent")
	_equal(weapons.size(), 3, "all three blade heroes throw one")
	var reach: float = _player.attack_range
	var near: Node2D = _put(Vector2(reach * 0.6, 0.0), "caster", 500)
	var far: Node2D = _put(Vector2(reach * 1.8, 0.0), "caster", 500)
	var beyond: Node2D = _put(Vector2(reach * 3.2, 0.0), "caster", 500)
	var behind: Node2D = _put(Vector2(-reach * 1.8, 0.0), "caster", 500)
	(_arena.get("_waves") as Array).clear()
	_arena.call("_swing_at", near)
	var after_blade: int = int(near.get("_health"))
	_true(after_blade < 500, "the blade cuts what it reaches")
	_equal(int(far.get("_health")), 500, "the crescent has not arrived yet")
	for _i in 60:
		_arena.call("_tick_waves", 1.0 / 60.0)
	_equal(int(near.get("_health")), after_blade, "the crescent does not cut it a second time")
	var share: int = 500 - int(far.get("_health"))
	_true(share > 0 and share < 500 - after_blade, "the crescent carries part of the blow")
	_equal(int(beyond.get("_health")), 500, "and stops at its reach")
	_equal(int(behind.get("_health")), 500, "and does not cut behind the hero")
	_equal((_arena.get("_waves") as Array).size(), 0, "a spent crescent is dropped")
	_clear_field()


func _test_nova() -> void:
	_clear_field()
	_arena.set("_combo", 0)
	_arena.set("_novas_in_streak", 0)
	var near: Node2D = _put(Vector2(70, 0), "drifter", 9999)
	var far: Node2D = _put(Vector2(190, 0), "drifter", 9999)
	for _i in 14:
		_arena.call("_heat_up")
	await _frames(1)
	_equal(int(_arena.get("_novas")), 0, "fourteen is not fifteen")
	near.set("_health", 9999)
	far.set("_health", 9999)
	near.global_position = _player.global_position + Vector2(70, 0)
	far.global_position = _player.global_position + Vector2(190, 0)
	_arena.call("_heat_up")
	_arena.call("_burst_nova")
	_equal(int(_arena.get("_novas")), 1, "the fifteenth sets off a nova")
	_true(int(near.get("_health")) < 9999, "it hurts what is near")
	_equal(int(far.get("_health")), 9999, "and not what is far")
	await _frames(2)
	_equal(int(_arena.get("_novas")), 1, "one crossing, one nova")
	# What the nova itself fells may not feed the next one.
	_arena.set("_nova_bursting", true)
	var before: int = int(_arena.get("_combo"))
	_arena.call("_heat_up")
	_equal(int(_arena.get("_combo")), before, "a nova's own kills do not count")
	_arena.set("_nova_bursting", false)
	var steps: Array[int] = []
	for index in 6:
		_arena.set("_novas_in_streak", index)
		steps.append(int(_arena.call("_next_nova")))
	_equal(str(steps), str([15, 35, 60, 100, 140, 180]), "the counts it goes off at")

	_arena.set("_combo", 0)
	_arena.set("_novas_in_streak", 0)
	near.free()
	far.free()


func _test_guardian_break() -> void:
	_clear_field()
	_arena.call("_summon_guardian")
	await _frames(2)
	var guardian: Node2D = _arena.get("_guardian") as Node2D
	guardian.set("_materialized", true)
	guardian.set_physics_process(false)
	var full: int = int(guardian.get("_health"))
	guardian.set("_break_filled", 0.0)
	guardian.call("_feed_break", 1)
	_true(float(guardian.call("get_break_ratio")) > 0.0, "blows fill the gauge")
	_true(not bool(guardian.call("is_broken")), "one blow breaks nothing")
	# Full while it is busy: it must wait for the rest.
	guardian.set("_break_filled", 1e9)
	guardian.call("_try_break")
	_true(not bool(guardian.call("is_broken")), "a guardian in the middle of a move does not break")
	guardian.call("_start_guardian_move", _recover_move(guardian), 1.6)
	guardian.call("_try_break")
	_true(bool(guardian.call("is_broken")), "one at rest does")
	_equal(int(_arena.get("_guardian_breaks")), 1, "and the arena marks it")
	_equal(int(guardian.get("_health")), full, "breaking takes no health by itself")
	for _i in 60 * 4:
		guardian.call("_physics_process", 1.0 / 60.0)
	_true(not bool(guardian.call("is_broken")), "it gets up again")
	guardian.set_physics_process(true)


## `Move.RECOVER` by name, so a reordered enum does not make this test lie.
func _recover_move(guardian: Node2D) -> int:
	var constants: Dictionary = (guardian.get_script() as Script).get_script_constant_map()
	for key: String in constants:
		if constants[key] is Dictionary and (constants[key] as Dictionary).has("RECOVER"):
			return int((constants[key] as Dictionary)["RECOVER"])
	_true(false, "a guardian has a RECOVER move")
	return 0


func _test_switches() -> void:
	await _frames(30)
	CombatFeel.effects = false
	_arena.call("_stop_shake")
	_arena.call("_shake", 4.0)
	_near(float(_arena.get("_shake_left")), 0.0, 0.0001, "effects off: no shake")
	_arena.call("_hold", 0.05)
	_near(Engine.time_scale, 1.0, 0.0001, "effects off: no stop")
	CombatFeel.effects = true
	var numbers: DamageNumbers = _arena.get_node("Numbers") as DamageNumbers
	numbers.clear()
	CombatFeel.numbers = false
	numbers.add_number(1, 5, Vector2.ZERO, Vector2.RIGHT, Impact.Weight.SOLID)
	_equal((numbers.get("_numbers") as Array).size(), 0, "numbers off: none")
	CombatFeel.numbers = true
	numbers.add_number(1, 5, Vector2.ZERO, Vector2.RIGHT, Impact.Weight.SOLID)
	numbers.add_number(1, 5, Vector2.ZERO, Vector2.RIGHT, Impact.Weight.SOLID)
	_equal((numbers.get("_numbers") as Array).size(), 1, "two blows at once are one number")
	numbers.clear()
	for index in 60:
		numbers.add_number(index + 10, 5, Vector2(index * 40, 0), Vector2.RIGHT, Impact.Weight.LIGHT)
	_true((numbers.get("_numbers") as Array).size() <= 22, "never a wall of numbers")
	numbers.clear()
	for id in 16:
		numbers.add_number(9000 + id, 244, _player.global_position, Vector2.RIGHT,
			Impact.Weight.HEAVY)
	var written: Array = numbers.get("_numbers")
	_true(written.size() >= 3, "a crowd struck at once still shows a few numbers")
	var heaped: int = 0
	for one in written.size():
		for other in one:
			var gap: Vector2 = ((written[one]["at"] as Vector2) - (written[other]["at"] as Vector2)).abs()
			if gap.x < 20.0 and gap.y < 9.0:
				heaped += 1
	_equal(heaped, 0, "and none is written over another")
	numbers.clear()
	# The shake always comes home.
	_arena.call("_shake", 4.0, Vector2.RIGHT)
	var camera: Camera2D = _arena.get("_camera") as Camera2D
	var widest: float = 0.0
	for _i in 60:
		_arena.call("_tick_shake", 1.0 / 60.0)
		widest = maxf(widest, camera.offset.length())
	_true(widest > 0.5 and widest <= 4.01, "a shake is felt and is small: %.2f" % widest)
	_near(camera.offset.length(), 0.0, 0.0001, "and ends where it began")
	await _frames(1)


## Pause, result and leaving the arena must never strand a slowed clock.
func _test_clocks_come_back() -> void:
	# The tests above spent the budget.
	(_arena.get("_hit_stop") as HitStop).set("_budget", HitStop.BUDGET_MAX)
	_arena.call("_hold", 0.08)
	_true(Engine.time_scale < 0.5, "held")
	get_tree().paused = true
	_near(Engine.time_scale, 1.0, 0.0001, "a pause lets go of the stop")
	get_tree().paused = false
	await _frames(20)
	_arena.set("_slow_left", 0.6)
	HostilePace.value = 0.45
	(_arena.get("_hit_stop") as HitStop).set("_budget", HitStop.BUDGET_MAX)
	_arena.call("_hold", 0.08)
	_arena.queue_free()
	await _frames(2)
	_near(Engine.time_scale, 1.0, 0.0001, "leaving the arena gives back time")
	_near(HostilePace.value, 1.0, 0.0001, "and the night's pace")


## The three switches: what the panel does reaches combat and survives a restart.
func _test_settings() -> void:
	var panel: Control = (load("res://scenes/ui/settings_panel.tscn") as PackedScene).instantiate() as Control
	add_child(panel)
	await get_tree().process_frame
	_true(panel.get_node_or_null("Vibration") == null, "no switch is built before the panel opens")
	panel.call("open")
	for key: String in ["screen_effects", "damage_numbers", "vibration"]:
		var button: Button = panel.get_node(key.to_pascal_case()) as Button
		_true(bool(Settings.get(key)), "%s starts on" % key)
		var said: String = button.text
		button.pressed.emit()
		_true(not bool(Settings.get(key)), "%s turns off" % key)
		_true(button.text != said, "%s says so" % key)
		_true(Rect2(Vector2.ZERO, panel.get_viewport_rect().size).encloses(button.get_global_rect()),
			"%s is on the screen" % key)
	_true(not CombatFeel.effects and not CombatFeel.numbers and not CombatFeel.vibration,
		"combat hears about it")
	for key: String in ["screen_effects", "damage_numbers", "vibration"]:
		Settings.set(key, true)
	Settings.load_settings()
	Settings.apply()
	_true(not CombatFeel.effects and not CombatFeel.numbers and not CombatFeel.vibration,
		"and it is still off after a restart")
	Settings.set_screen_effects(true)
	Settings.set_damage_numbers(true)
	Settings.set_vibration(true)
	Settings.reduced_motion = true
	Settings.apply()
	_true(not CombatFeel.effects, "calm motion quiets the effects too")
	Settings.reduced_motion = false
	Settings.apply()
	panel.queue_free()


func _ready_to_be_hit() -> void:
	_arena.set("_invulnerable", 0.0)
	_player.set("_dash_cooldown", 0.0)
	_player.set("_dash_left", 0.0)


func _clear_field() -> void:
	_arena.set("_spawn_timer", 9999.0)
	_arena.set("_raid_left", 9999.0)
	for spirit in (_arena.get("_spirits") as Array).duplicate():
		if is_instance_valid(spirit):
			spirit.free()
	(_arena.get("_spirits") as Array).clear()
	(_arena.get_node("Defeats") as DefeatField).clear()


func _put(at: Vector2, kind: String, health: int) -> Node2D:
	var spirit: Node2D = _arena.call("_summon", _player.global_position + at,
		"res://resources/%s.tres" % kind, 1.0, false) as Node2D
	spirit.global_position = _player.global_position + at
	spirit.set("_materialized", true)
	spirit.set("_health", health)
	spirit.set_physics_process(false)
	return spirit


func _frames(many: int) -> void:
	for _i in many:
		await get_tree().process_frame
		if _arena != null and is_instance_valid(_arena):
			_arena.set("_owed", 0)
			var panel: Control = _arena.get("_relic") as Control
			if panel != null and panel.visible:
				panel.visible = false
				get_tree().paused = false


func _true(got: bool, what: String) -> void:
	_checked += 1
	if not got:
		_failed += 1
		printerr("  FAIL ", what)


func _equal(got: Variant, want: Variant, what: String) -> void:
	_true(got == want, "%s — expected=%s actual=%s" % [what, str(want), str(got)])


func _near(got: float, want: float, slack: float, what: String) -> void:
	_true(absf(got - want) <= slack, "%s — expected=%.4f actual=%.4f" % [what, want, got])


func _finish() -> void:
	Engine.time_scale = 1.0
	if _failed == 0:
		print("COMBAT FEEL: %d checks passed" % _checked)
	else:
		printerr("COMBAT FEEL: %d of %d failed" % [_failed, _checked])
	get_tree().quit(0 if _failed == 0 else 1)
