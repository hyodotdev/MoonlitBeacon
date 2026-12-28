extends SceneTree

## The six heroes as they are met in a run: the 3D figure and what it holds, the pose the flat rules
## give it, the accent, the shop's words, the cast cue and the weapon rig.

const PLAYER_SCENE: PackedScene = preload("res://scenes/actors/player.tscn")
const HERO_CASES: Array[Dictionary] = [
	{
		"id": "warden",
		"resource": "res://resources/heroes/warden.tres",
		"accent": Color(0.56, 0.85, 1.0, 1.0),
	},
	{
		"id": "dancer",
		"resource": "res://resources/heroes/dancer.tres",
		"accent": Color(0.95, 0.6, 0.73, 1.0),
	},
	{
		"id": "keeper",
		"resource": "res://resources/heroes/keeper.tres",
		"accent": Color(0.96, 0.71, 0.36, 1.0),
	},
	{
		"id": "knight",
		"resource": "res://resources/heroes/knight.tres",
		"accent": Color(1.0, 1.0, 1.0, 1.0),
	},
	{
		"id": "eclipse",
		"resource": "res://resources/heroes/eclipse.tres",
		"accent": Color(1.0, 0.3, 0.3, 1.0),
	},
	{
		"id": "sage",
		"resource": "res://resources/heroes/sage.tres",
		"accent": Color(0.18, 0.92, 0.82, 1.0),
	},
]
const MIN_ACCENT_DISTANCE_SQUARED: float = 0.14
const PAID_HEROES: Array[String] = [
	"res://resources/heroes/dancer.tres",
	"res://resources/heroes/keeper.tres",
	"res://resources/heroes/knight.tres",
	"res://resources/heroes/eclipse.tres",
	"res://resources/heroes/sage.tres",
]
const UI_LOCALES: Array[String] = ["en", "ko", "ja", "zh_CN", "zh_TW"]
const MAX_HEALTH_LIMIT: int = 8
var _failed: int = 0
var _checked: int = 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var player: Player = PLAYER_SCENE.instantiate() as Player
	_expect_true(player != null, "Player scene instance")
	if player == null:
		_finish()
		return
	root.add_child(player)
	player.process_mode = Node.PROCESS_MODE_DISABLED

	var pose: Node2D = player.get_node("Pose") as Node2D
	_expect_true(pose != null, "Player Pose node")
	if pose == null:
		player.queue_free()
		await process_frame
		_finish()
		return

	_expect_false(player.apply_hero_visual(null), "no hero changes nothing")
	_expect_equal(pose.position, Vector2(0.0, Player.FEET_Y), "a hero stands on the ground line")
	for hero_case in HERO_CASES:
		_test_applied_hero(player, pose, hero_case)
	_test_figures()
	_test_distinct_accents()
	_test_paid_hero_descriptions()
	_test_moonlight_cast(player)
	_test_weapon_rig(player)

	player.queue_free()
	await process_frame
	_finish()


func _test_applied_hero(player: Player, pose: Node2D, hero_case: Dictionary) -> void:
	var hero_id: String = str(hero_case["id"])
	var hero: Hero = load(str(hero_case["resource"])) as Hero
	_expect_true(hero != null, "%s Hero resource" % hero_id)
	if hero == null:
		return
	_expect_equal(hero.id, hero_id, "%s id names its model" % hero_id)
	# Whatever the hero before was doing does not carry over.
	pose.rotation = 0.4
	pose.scale = Vector2(1.3, 0.7)
	_expect_true(player.apply_hero_visual(hero), "%s is taken over" % hero_id)
	_expect_equal(pose.position, Vector2(0.0, Player.FEET_Y), "%s stands on its soles" % hero_id)
	_expect_equal(pose.rotation, 0.0, "%s starts upright" % hero_id)
	_expect_equal(pose.scale, Vector2.ONE, "%s starts unsquashed" % hero_id)
	_expect_equal(hero.accent, hero_case["accent"], "%s role accent color" % hero_id)


## Every hero is its own figure, stands on the ground, can move, and holds its weapon.
func _test_figures() -> void:
	var shapes: Dictionary = {}
	for hero_case in HERO_CASES:
		var hero_id: String = str(hero_case["id"])
		var hero: Hero = load(str(hero_case["resource"])) as Hero
		var gun: bool = WeaponRig.is_gun(hero.attack_profile)
		var figure: StageHero = StageHero.for_hero(hero_id, gun, hero.projectile_primary)
		root.add_child(figure)
		var weapons: int = 0
		var corners: int = 0
		for mesh: MeshInstance3D in figure.meshes:
			if mesh.name.begins_with("Weapon"):
				weapons += 1
			else:
				for surface in mesh.mesh.get_surface_count():
					corners += (mesh.mesh as ArrayMesh).surface_get_array_len(surface)
			var paint := mesh.material_override as ShaderMaterial
			_expect_true(paint != null and paint.get_shader_parameter("paint") is Texture2D,
				"%s %s is painted" % [hero_id, mesh.name])
		_expect_true(weapons >= 1, "%s holds a weapon" % hero_id)
		_expect_false(shapes.has(corners), "%s has a body of its own" % hero_id)
		shapes[corners] = true
		_expect_true(figure.middle > 0.4 and figure.middle < 1.6,
			"%s is as tall as a person of this world (%.2f)" % [hero_id, figure.middle])
		for state: String in ["idle", "run", "dead"]:
			figure.move(state)
			_expect_equal(figure.get("_state"), state, "%s can %s" % [hero_id, state])
		figure.free()


func _test_distinct_accents() -> void:
	for first_index in HERO_CASES.size():
		var first: Color = HERO_CASES[first_index]["accent"]
		for second_index in range(first_index + 1, HERO_CASES.size()):
			var second: Color = HERO_CASES[second_index]["accent"]
			var distance_squared := Vector3(first.r, first.g, first.b).distance_squared_to(
				Vector3(second.r, second.g, second.b))
			_expect_true(
				distance_squared >= MIN_ACCENT_DISTANCE_SQUARED,
				"%s·%s accent colors distinct" % [
					HERO_CASES[first_index]["id"],
					HERO_CASES[second_index]["id"],
				])


## Paid-hero copy does not only list base multipliers; it states the real start values including starting relics.
## All five languages must include the same numbers and both starting relic names so the checkout preview is accurate.
func _test_paid_hero_descriptions() -> void:
	var original_locale: String = TranslationServer.get_locale()
	for hero_path in PAID_HEROES:
		var hero: Hero = load(hero_path) as Hero
		_expect_true(hero != null, hero_path.get_file() + " Hero for description")
		if hero == null:
			continue

		var effective_health: int = mini(hero.health, MAX_HEALTH_LIMIT)
		var effective_speed: float = Player.DEFAULT_SPEED * hero.speed_scale
		var effective_damage: float = hero.damage_scale
		var effective_dash: float = hero.dash_scale
		var opening_relics: Array[Relic] = []
		for relic_path in hero.opening:
			var relic: Relic = load(relic_path) as Relic
			_expect_true(relic != null, hero_path.get_file() + " starting relic " + relic_path)
			if relic == null:
				continue
			opening_relics.append(relic)
			match relic.effect:
				Relic.Effect.MOVE_SPEED:
					effective_speed += relic.amount
				Relic.Effect.MAX_HEALTH:
					effective_health = mini(
						effective_health + int(relic.amount), MAX_HEALTH_LIMIT)
				Relic.Effect.ATTACK_DAMAGE:
					effective_damage *= relic.amount
				Relic.Effect.DASH_COOLDOWN:
					effective_dash *= relic.amount

		# The card shows whole percents; it must be the live value, rounded.
		var speed_marker: String = _signed_percent(
			roundf((effective_speed / Player.DEFAULT_SPEED - 1.0) * 100.0))
		var dash_marker: String = _signed_percent((effective_dash - 1.0) * 100.0)
		# Damage multipliers stay on the resource: the weapon table gives each
		# hero private bases, lanes and cooldowns, so no flat cross-hero
		# percent is shown. Hearts, move, dash and openings still match live.
		_expect_true(effective_damage > 0.0,
			hero_path.get_file() + " damage multiplier stays on the resource")
		for locale in UI_LOCALES:
			TranslationServer.set_locale(locale)
			var label: String = "%s %s" % [hero_path.get_file(), locale]
			var description: String = tr(hero.description)
			_expect_true(
				description.contains(_health_marker(locale, effective_health)),
				label + " actual starting hearts")
			_expect_true(
				description.contains(speed_marker),
				label + " actual starting move speed " + speed_marker)
			_expect_true(
				description.contains(dash_marker),
				label + " actual dash " + dash_marker)
			for relic in opening_relics:
				_expect_true(
					description.contains(tr(relic.display_name)),
					label + " starting relic " + tr(relic.display_name))
	TranslationServer.set_locale(original_locale)


func _signed_percent(value: float) -> String:
	var magnitude: float = absf(snappedf(value, 0.01))
	var amount: String = str(int(round(magnitude))) \
		if is_equal_approx(magnitude, round(magnitude)) \
		else String.num(magnitude, 2)
	return ("+" if value >= 0.0 else "-") + amount + "%"


func _health_marker(locale: String, health: int) -> String:
	match locale:
		"ko":
			return "하트 %d칸" % health
		"ja":
			return "ハート%d" % health
		"zh_CN":
			return "%d颗心" % health
		"zh_TW":
			return "%d顆心" % health
		_:
			return "%d hearts" % health


## Moonlight shots start at the two-handed beacon candle, not character center, and
## still leaves a short cast cue with no separate attack sheet.
func _test_moonlight_cast(player: Player) -> void:
	player.position = Vector2(180.0, 100.0)
	var pose: Node2D = player.get_node("Pose") as Node2D
	var cast: MoonlightCast = player.get_node("MoonlightCast") as MoonlightCast
	_expect_true(cast != null, "moonlight-cast dedicated node")
	if cast == null:
		return
	_expect_true(
		pose.get_index() < cast.get_index() and not cast.show_behind_parent,
		"moonlight cast node renders in front of the character")
	_expect_equal(cast.position, Player.MOONLIGHT_ORIGIN, "moonlight cast node at chest position")
	_expect_equal(
		player.moonlight_origin(),
		Vector2(180.0, 80.0),
		"beacon-candle world muzzle point")
	player.play_moonlight_cast(Vector2.RIGHT, 4)
	_expect_true(
		cast.remaining_seconds() >= 0.15,
		"moonlight cast cue starts at 0.16s")
	_expect_equal(
		cast.cast_direction(),
		Vector2.RIGHT,
		"moonlight cast facing")
	_expect_equal(
		cast.cast_count(),
		4,
		"volley count is reflected on the cast glow")
	cast.call("_process", 0.08)
	_expect_true(
		cast.remaining_seconds() > 0.07 and cast.remaining_seconds() < 0.09,
		"moonlight cast cue time decreases")
	cast.call("_process", 0.09)
	_expect_equal(cast.remaining_seconds(), 0.0, "moonlight cast cue expires after 0.16s")
	_expect_false(cast.is_processing(), "processing stops after the moonlight cast cue expires")
	player.play_moonlight_cast(Vector2.RIGHT, 4)
	player.stop_for_result()
	_expect_equal(
		cast.remaining_seconds(),
		0.0,
		"cast cue cleared on the result screen")


## The held weapon sits at hand height below the face, aims where the last shot
## went, and speaks each hero's own cue. A sidearm cue never cuts a live
## primary flash short.
func _test_weapon_rig(player: Player) -> void:
	var rig: Node2D = player.get_node("WeaponRig") as Node2D
	_expect_true(rig != null, "weapon-rig node rides the player")
	if rig == null:
		return
	_expect_equal(rig.position, Player.hand_seat(Vector2.RIGHT),
		"rig grip sits in the hand")
	# Calibrated wrists across the roster: below the candle so the face stays
	# readable, and inside the slash blade's reach on every aim.
	for hero_case in HERO_CASES:
		var hero: Hero = load(hero_case["resource"]) as Hero
		player.call("apply_hero_visual", hero)
		for aim in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			var seat: Vector2 = Player.hand_seat(aim)
			_expect_true(seat.y > Player.MOONLIGHT_ORIGIN.y,
				"%s %s grip hangs below the candle" % [hero_case["id"], str(aim)])
			_expect_true(seat.distance_to(Player.SLASH_PIVOT) <= 16.0,
				"%s %s grip stays inside the slash reach" % [hero_case["id"], str(aim)])
	var muzzle_want: Dictionary = {
		Hero.AttackProfile.SAGE: WeaponRig.MUZZLE_RIFLE,
		Hero.AttackProfile.KEEPER: WeaponRig.MUZZLE_SCATTER,
		Hero.AttackProfile.KNIGHT: WeaponRig.MUZZLE_CANNON,
	}
	for hero_case in HERO_CASES:
		var hero: Hero = load(hero_case["resource"]) as Hero
		player.call("apply_hero_visual", hero)
		_expect_equal(int(rig.get("_profile")), int(hero.attack_profile),
			str(hero_case["id"]) + " rig draws its own hero")
		var want: StringName = muzzle_want.get(
			hero.attack_profile, WeaponRig.MUZZLE_SPARK) as StringName
		_expect_equal(player.call("_muzzle_kind"), want,
			str(hero_case["id"]) + " speaks its own muzzle cue")
	# Priority on the live path: the Warden's cut owns the flash while it burns,
	# and the sidearm spark waits its turn instead of cutting in.
	var warden: Hero = load("res://resources/heroes/warden.tres") as Hero
	player.call("apply_hero_visual", warden)
	player.set("_attack_cooldown", 0.0)
	player.call("attack", Vector2.RIGHT)
	_expect_equal(rig.get("_kind"), WeaponRig.CUT, "primary cut lights the flash")
	_expect_equal(rig.call("aim"), Vector2.RIGHT, "held blade points at the cut")
	player.call("play_moonlight_cast", Vector2.UP, 1)
	_expect_equal(rig.get("_kind"), WeaponRig.CUT,
		"sidearm spark yields to the live cut")
	_expect_equal(rig.call("aim"), Vector2.RIGHT,
		"held blade keeps its aim while yielding")
	rig.call("_process", 0.2)
	player.call("play_moonlight_cast", Vector2.UP, 1)
	_expect_equal(rig.get("_kind"), WeaponRig.MUZZLE_SPARK,
		"sidearm spark shows once the cut fades")
	# Brief 171: a sidearm cue never relocates the held primary. The spark
	# burns at its own direction while the blade keeps its last primary aim.
	_expect_equal(rig.call("aim"), Vector2.RIGHT,
		"held blade keeps its aim past an idle sidearm cue")
	player.set("_attack_cooldown", 0.0)
	player.call("attack", Vector2.LEFT)
	_expect_equal(rig.get("_kind"), WeaponRig.CUT,
		"primary cut retakes a live sidearm flash")
	# Melee grammar per hero: twins cut twice, the scythe pulses its ring.
	var dancer: Hero = load("res://resources/heroes/dancer.tres") as Hero
	player.call("apply_hero_visual", dancer)
	rig.call("clear")
	player.set("_attack_cooldown", 0.0)
	player.call("attack", Vector2.RIGHT)
	_expect_equal(rig.get("_kind"), WeaponRig.TWIN_CUT, "twin blades cut twice")
	var eclipse: Hero = load("res://resources/heroes/eclipse.tres") as Hero
	player.call("apply_hero_visual", eclipse)
	rig.call("clear")
	player.set("_attack_cooldown", 0.0)
	player.call("attack", Vector2.RIGHT)
	_expect_equal(rig.get("_kind"), WeaponRig.RING_PULSE, "scythe pulses its ring")
	# The Sage mirrors it: rifle owns, bash waits.
	var sage: Hero = load("res://resources/heroes/sage.tres") as Hero
	player.call("apply_hero_visual", sage)
	rig.call("clear")
	player.call("play_moonlight_cast", Vector2.RIGHT, 1)
	player.set("_attack_cooldown", 0.0)
	player.call("attack", Vector2.UP)
	_expect_equal(rig.get("_kind"), WeaponRig.MUZZLE_RIFLE,
		"sidearm bash yields to the live rifle flash")
	# A vertical primary aim re-seats to the up-facing wrist; a sidearm cue
	# never moves the held primary.
	var side_seat: Vector2 = rig.position
	player.call("play_moonlight_cast", Vector2.UP, 1)
	_expect_true(rig.position.distance_to(Player.hand_seat(Vector2.UP)) < 0.01,
		"vertical rifle aim seats the up-facing wrist")
	_expect_true(rig.position.distance_to(side_seat) > 1.0,
		"vertical rifle aim leaves the side seat")
	player.call("apply_hero_visual", warden)
	player.set("_attack_cooldown", 0.0)
	player.call("attack", Vector2.UP)
	_expect_true(rig.position.distance_to(Player.hand_seat(Vector2.UP)) < 0.01,
		"vertical sword swing seats the up-facing wrist")
	player.call("apply_hero_visual", sage)
	rig.position = Vector2(7.0, -11.0)
	player.set("_attack_cooldown", 0.0)
	player.call("attack", Vector2.UP)
	_expect_equal(rig.position, Vector2(7.0, -11.0),
		"sidearm bash never moves the held rifle")


func _finish() -> void:
	if _failed > 0:
		printerr("hero-visuals test failed — ", _failed, "/", _checked, " case(s)")
		quit(1)
		return
	print("hero-visuals test passed — ", _checked, " case(s)")
	quit(0)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	_checked += 1
	if actual == expected:
		return
	_failed += 1
	printerr("  FAIL ", label, " — expected=", expected, " actual=", actual)


func _expect_true(actual: bool, label: String) -> void:
	_expect_equal(actual, true, label)


func _expect_false(actual: bool, label: String) -> void:
	_expect_equal(actual, false, label)


func _expect_approx(actual: float, expected: float, tolerance: float, label: String) -> void:
	_checked += 1
	if absf(actual - expected) <= tolerance:
		return
	_failed += 1
	printerr("  FAIL ", label, " — expected~", expected, " actual=", actual)
