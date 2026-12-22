extends SceneTree

## What a hero does with body and weapon, driven through the real attack, shot, dash and
## result calls on a live Player that is stepped by hand.
##
## * A blow starts behind the aim, sweeps through it early and comes home, on alternating sides.
## * A gun kicks back and its painted muzzle is where the projectile starts.
## * A sidearm never moves the held weapon. The feet never leave the ground line.
## * Poses for dash, hurt, cheer and result come and go; nothing is left over afterwards.
## * Nothing here makes nodes pile up.
##
##     pnpm godot:isolated --timeout 60 --script res://tests/test_hero_motion.gd

const PLAYER_SCENE: PackedScene = preload("res://scenes/actors/player.tscn")
const HEROES: Array[String] = ["warden", "dancer", "keeper", "knight", "eclipse", "sage"]
const MELEE: Array[String] = ["warden", "dancer", "eclipse"]
const AIMS: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN,
	Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0.7, -0.7), Vector2(-0.7, -0.7)]
const STEP: float = 1.0 / 120.0
## A Player at rest. The Eclipse adds its orbit; the full moon adds one crescent.
const NODE_CEILING: int = 14

var _failed: int = 0
var _checked: int = 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var player: Player = PLAYER_SCENE.instantiate() as Player
	(player.find_children("*", "Camera2D", true, false)[0] as Camera2D).process_callback = \
		Camera2D.CAMERA2D_PROCESS_PHYSICS
	root.add_child(player)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var rig: WeaponRig = player.get_node("WeaponRig") as WeaponRig
	for hero in HEROES:
		_dress(player, hero)
		for aim in AIMS:
			if hero in MELEE:
				_test_blow(player, rig, hero, aim.normalized())
			else:
				_test_shot(player, rig, hero, aim.normalized())
		_test_sidearm(player, rig, hero)
	_test_spans()
	_test_poses(player, rig)
	_test_nodes(player, rig)
	player.queue_free()
	await process_frame
	if _failed > 0:
		printerr("hero-motion test failed — ", _failed, "/", _checked, " case(s)")
		quit(1)
		return
	print("hero-motion test passed — ", _checked, " case(s)")
	quit(0)


func _dress(player: Player, hero: String) -> void:
	_expect(player.apply_hero_visual(
		load("res://resources/heroes/%s.tres" % hero) as Hero), hero + " dresses")


func _tick(player: Player, rig: WeaponRig) -> void:
	rig._process(STEP)
	player.call("_pose_body", STEP)


func _strike(player: Player, aim: Vector2) -> void:
	player.set("_attack_cooldown", 0.0)
	player.attack(aim)


func _test_blow(player: Player, rig: WeaponRig, hero: String, aim: Vector2) -> void:
	var tag: String = "%s blow %s" % [hero, aim.snapped(Vector2(0.1, 0.1))]
	var signs: Array[float] = []
	for turn in 2:
		_strike(player, aim)
		signs.append(rig.attack_sign())
		_expect(rig.attack_live() and rig.attack_kind() == WeaponRig.ATK_SWING, tag + " starts")
		_expect(rig.position == Player.hand_seat(aim), tag + " is in the hand")
		var low: float = 0.0
		var high: float = 0.0
		var crossed: float = -1.0
		var last: float = rig.draw_angle_now() - aim.angle()
		var guard: int = 0
		while rig.attack_live() and guard < 200:
			guard += 1
			var angle: float = rig.draw_angle_now() - aim.angle()
			low = minf(low, angle)
			high = maxf(high, angle)
			if crossed < 0.0 and signf(angle) != signf(last):
				crossed = rig.attack_progress()
			last = angle
			var sprite := player.get_node("Sprite") as AnimatedSprite2D
			_quiet(absf(sprite.position.y - Player.FEET_Y) <= Player.STEP_SWING + 0.01,
				tag + " keeps its feet by the ground line")
			_tick(player, rig)
		var want: float = WeaponRig.swing_travel(player.attack_profile_id())
		_expect(high - low >= want * 0.9, "%s sweeps %.0f of %.0f degrees" % [
			tag, rad_to_deg(high - low), rad_to_deg(want)])
		_expect(crossed >= 0.0 and crossed < 0.3, "%s meets its aim early (%.2f)" % [tag, crossed])
		_expect(is_equal_approx(rig.draw_angle_now(),
			aim.angle() + WeaponRig.rest_lean(player.attack_profile_id(), aim)), tag + " comes home")
		_expect((player.get_node("Sprite") as AnimatedSprite2D).rotation == 0.0,
			tag + " leaves the body upright")
	_expect(signs[0] == -signs[1], tag + " alternates sides")


func _test_shot(player: Player, rig: WeaponRig, hero: String, aim: Vector2) -> void:
	var tag: String = "%s shot %s" % [hero, aim.snapped(Vector2(0.1, 0.1))]
	player.play_moonlight_cast(aim, 1)
	_expect(rig.attack_kind() == WeaponRig.ATK_SHOT, tag + " starts")
	_expect(rig.to_global(rig.drawn_tip_now()).distance_to(player.muzzle_origin(aim)) < 0.5,
		tag + " leaves from the painted muzzle")
	var back: float = 0.0
	var guard: int = 0
	while rig.attack_live() and guard < 200:
		guard += 1
		back = maxf(back, -rig.draw_shift_now().dot(aim))
		_tick(player, rig)
	_expect(back >= 3.0, "%s kicks back %.1f px" % [tag, back])
	_expect(rig.draw_shift_now() == Vector2.ZERO, tag + " settles")


## The other weapon's cue plays without touching what the hand holds.
func _test_sidearm(player: Player, rig: WeaponRig, hero: String) -> void:
	rig.clear()
	if hero in MELEE:
		_strike(player, Vector2.RIGHT)
	else:
		player.play_moonlight_cast(Vector2.RIGHT, 1)
	var seat: Vector2 = rig.position
	var kind: Variant = rig.get("_kind")
	if hero in MELEE:
		player.play_moonlight_cast(Vector2.UP, 1)
	else:
		_strike(player, Vector2.UP)
	_expect(rig.aim() == Vector2.RIGHT and rig.position == seat and rig.get("_kind") == kind,
		hero + " keeps weapon and flash through a sidearm cue")
	rig.clear()


## Blows fit between blows, also with every haste relic.
func _test_spans() -> void:
	for profile in 6:
		for cooldown in [0.2, 0.35, 0.55]:
			_expect(WeaponRig.attack_span_for(profile as Hero.AttackProfile, cooldown)
				<= cooldown * 0.9 + 0.0001, "profile %d fits a %.2f s interval" % [profile, cooldown])


func _test_poses(player: Player, rig: WeaponRig) -> void:
	_dress(player, "warden")
	var sprite := player.get_node("Sprite") as AnimatedSprite2D
	player.set("_dash_cooldown_left", 0.0)
	_expect(player.dash(Vector2.RIGHT), "a dash starts")
	player.velocity = Vector2(Player.DASH_SPEED, 0.0)
	player.call("_play_current")
	_expect(sprite.animation == &"dash_right", "a dash has its own picture")
	player.call("_pose_body", STEP)
	_expect(sprite.scale.x > sprite.scale.y, "a dash stretches along its way")
	player.set("_dash_left", 0.0)
	player.velocity = Vector2.ZERO
	player.call("_play_current")
	_expect(String(sprite.animation).begins_with("idle_"), "the dash picture goes away")
	player.set("_knock_left", 0.1)
	player.call("_play_current")
	_expect(sprite.animation == &"hurt", "a hit has its own picture")
	player.set("_knock_left", 0.0)
	player.cheer()
	player.call("_pose_body", STEP)
	_expect(sprite.animation == &"cheer" and rig.put_away, "a cheer puts the weapon away")
	_strike(player, Vector2.RIGHT)
	player.call("_pose_body", STEP)
	player.call("_play_current")
	_expect(sprite.animation != &"cheer" and not rig.put_away, "a blow ends the cheer")
	# The cheer runs out while the weapon is still out: the arms must not stay up.
	player.call("_settle_weapon")
	player.cheer()
	player.set("_attack_cooldown", 0.0)
	_strike(player, Vector2.RIGHT)
	player.set("_cheer_left", 0.0)
	player._physics_process(STEP)
	_expect(sprite.animation != &"cheer", "a cheer that ended under a blow is over")
	for won in [true, false]:
		player.stop_for_result(won)
		_expect(sprite.animation == (&"cheer" if won else &"tired"),
			"the result shows a %s hero" % ("glad" if won else "tired"))
		_expect(not rig.attack_live() and rig.put_away, "the result puts the weapon away")
		player.set("_stopped_for_result", false)


func _test_nodes(player: Player, rig: WeaponRig) -> void:
	for turn in 3:
		for hero in HEROES:
			_dress(player, hero)
			player.set("_attack_cooldown", 0.0)
			player.attack(Vector2.LEFT, turn > 0)
			player.play_moonlight_cast(Vector2.DOWN, 2)
			for index in 40:
				_tick(player, rig)
	var count: int = _count(player)
	_expect(count <= NODE_CEILING, "a Player stays small (%d nodes)" % count)
	for hero in HEROES:
		_dress(player, hero)
		player.set("_attack_cooldown", 0.0)
		player.attack(Vector2.RIGHT, true)
	_expect(_count(player) == count, "changing heroes adds nothing")


func _count(node: Node) -> int:
	var total: int = 1
	for child in node.get_children():
		total += _count(child)
	return total


## For checks inside a loop: counts only what goes wrong.
func _quiet(ok: bool, label: String) -> void:
	if not ok:
		_expect(false, label)


func _expect(ok: bool, label: String) -> void:
	_checked += 1
	if not ok:
		_failed += 1
		printerr("  FAIL ", label)
