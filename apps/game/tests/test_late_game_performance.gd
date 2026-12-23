extends Node

## Run the live late-game preset to a stable state and record both bottleneck size and work.
##
## fps-only compares know it got slower, not why. Put volley node count, live shots inside the volley,
## shot count, spirit count, and engine CPU/physics time in the same sample, so a perf fix that merely cleared on-screen
## spirit count, and engine CPU/physics time in the same sample, so a perf fix that just deleted on-screen enemies or shots is distinct.

const ARENA_SCENE: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const MISSILE_SCRIPT: Script = preload("res://scripts/actors/moon_missile.gd")
const ARROW_SCRIPT: Script = preload("res://scripts/actors/moon_arrow.gd")
const WARDEN_PATH: String = "res://resources/heroes/warden.tres"
const KNIGHT_PATH: String = "res://resources/heroes/knight.tres"
const HERO_REQUEST_PATH: String = "user://test_hero.request"
const BOOST_META: StringName = &"moonlit_test_boost"
const WARMUP_SECONDS: float = 3.0
const SAMPLE_SECONDS: float = 3.0
## Stop pierce count running out during measurement so volleys do not vanish for a non-rule reason.
## The explode-on-living-enemy rule (2026-08 feedback "do not pierce before death")
## means that on immortal-wall staging, volleys explode on the first hit as designed —
## Live trash-kill pierce (lethal → is_attackable false → pass) stays as-is.
const STRESS_TEST_PIERCE: int = 1000000000
## On an immortal wall volleys live briefly, so only keep the simultaneous-lane
## lower bound fire-rate cadence keeps. A value with headroom from the measured 10.
const MIN_LIVE_MISSILE_LANES: int = 8
## Deterministic work budget: live candidate visits divided by physics ticks. Wall-clock
## physics time is affected by the host scheduler and concurrent emulators, so it is logged only.
const MAX_BROADPHASE_CHECKS_PER_PHYSICS_STEP: int = 256

var _failed: int = 0
var _checked: int = 0


class DamageTarget extends Node2D:
	var received: int = 0

	func is_attackable() -> bool:
		return true

	func take_damage(amount: int, _from: Vector2) -> void:
		received += amount


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	if not _is_isolated():
		get_tree().quit(1)
		return
	Engine.max_fps = 60
	_test_spatial_collision()
	await _test_knight_splash_budget()
	_test_work_diagnostic_lifecycle()
	var level_twenty: Dictionary = await _sample(20, 3)
	var level_forty: Dictionary = await _sample(40, 5)
	print("LATE_GAME_PERF Lv20 ", JSON.stringify(level_twenty))
	print("LATE_GAME_PERF Lv40 ", JSON.stringify(level_forty))
	_expect_equal(int(level_twenty["spirit_peak"]), 34,
		"keeps 34 spirits at Lv20 cycle 3")
	_expect_equal(int(level_forty["spirit_peak"]), 40,
		"keeps 40 spirits at Lv40 cycle 5")
	# On an immortal wall, volleys live briefly because of the living-enemy explode rule.
	# The next three are the lower bounds that fire-rate cadence must keep in that condition.
	_expect_true(int(level_forty["friendly_peak"]) >= 2,
		"Lv40 max fire-rate keeps at least two volleys at once")
	_expect_true(int(level_forty["friendly_peak"]) <= 6,
		"volley grouping keeps the projectile-node cap")
	_expect_true(
		int(level_forty["missile_lane_diagnostic_peak"]) \
			>= MIN_LIVE_MISSILE_LANES,
		"lower bound on simultaneous lane density of the fire-rate cadence")
	_expect_true(int(level_forty["missile_trail_point_peak"]) >= 35,
		"late-game homing-path sample lower bound kept")
	# After cluster spawn (2–5 around one point), spirits intentionally clump, and the live
	# candidate/naive ratio swings with that sampling on the same tree, so the live ratio is
	# logged honestly but asserts nothing. The factor-four spatial-selectivity guarantee lives
	# on the deterministic spread fixture in _test_spatial_collision instead. The live budget
	# check (256 candidates per tick) stays, and frames still hold 60fps.
	var live_broadphase: int = int(level_forty["broadphase_body_checks"])
	var live_naive: int = int(level_forty["naive_body_checks"])
	print("LATE_GAME_PERF live spatial selectivity Lv40 broadphase=", live_broadphase,
		" naive=", live_naive,
		" ratio=", float(live_broadphase) / float(maxi(live_naive, 1)))
	_expect_true(
		int(level_forty["broadphase_body_checks"]) \
			<= int(level_forty["physics_steps"]) \
				* MAX_BROADPHASE_CHECKS_PER_PHYSICS_STEP,
		"Lv40 spatial candidate visits stay in the per-physics-tick budget")
	_expect_true(int(level_forty["node_peak"]) <= 1200,
		"late-game node count at most 1200")
	_expect_true(float(level_twenty["arrow_cooldown"]) > 0.60,
		"keeps Lv20 mid fire-rate stage")
	_expect_true(float(level_forty["arrow_cooldown_set"]) <= 0.35,
		"keeps Lv40 max fire-rate stage")
	# The real Knight at both late-game densities: live cannon shells over
	# measured physics ticks, with sweep, geometry-cache and detonation work
	# plus any missile work in one total against the aggregate budget.
	var knight_twenty: Dictionary = await _sample(20, 3, KNIGHT_PATH)
	var knight_forty: Dictionary = await _sample(40, 5, KNIGHT_PATH)
	print("LATE_GAME_PERF knight Lv20 ", JSON.stringify(knight_twenty))
	print("LATE_GAME_PERF knight Lv40 ", JSON.stringify(knight_forty))
	_expect_equal(int(knight_twenty["spirit_peak"]), 34,
		"knight keeps 34 spirits at Lv20 cycle 3")
	_expect_equal(int(knight_forty["spirit_peak"]), 40,
		"knight keeps 40 spirits at Lv40 cycle 5")
	_expect_true(int(knight_forty["friendly_peak"]) >= 1,
		"knight volleys fly at Lv40")
	_expect_true(int(knight_forty["shell_detonations"]) >= 2,
		"knight shells detonate repeatedly at Lv40")
	_expect_true(int(knight_twenty["shell_detonations"]) >= 1,
		"knight shells detonate at Lv20")
	var knight_work: int = int(knight_forty["broadphase_body_checks"]) \
		+ int(knight_forty["shell_broadphase_checks"]) \
		+ int(knight_forty["shell_cache_scanned"])
	print("LATE_GAME_PERF knight Lv40 work total=", knight_work,
		" missile=", int(knight_forty["broadphase_body_checks"]),
		" sweep+detonate=", int(knight_forty["shell_broadphase_checks"]),
		" cache_scanned=", int(knight_forty["shell_cache_scanned"]),
		" cache_builds=", int(knight_forty["shell_cache_builds"]),
		" cache_hits=", int(knight_forty["shell_cache_hits"]),
		" steps=", int(knight_forty["physics_steps"]))
	_expect_true(
		knight_work <= int(knight_forty["physics_steps"]) \
			* MAX_BROADPHASE_CHECKS_PER_PHYSICS_STEP,
		"knight Lv40 total candidate work stays in the per-tick budget")
	# Same-tick strike pops share one flash per shell, so the ungrouped 8-wide
	# volley holds the same 1200 cap as the grouped missile volley.
	_expect_true(int(knight_forty["node_peak"]) <= 1200,
		"knight late-game node count at most 1200")
	print("LATE_GAME_PERF knight Lv40 node_peak=",
		int(knight_forty["node_peak"]), " friendly_peak=",
		int(knight_forty["friendly_peak"]))
	if _failed > 0:
		printerr("late-game performance test failed — ", _failed, "/", _checked, " case(s)")
		get_tree().quit(1)
		return
	print("late-game performance test passed — ", _checked, " case(s)")
	get_tree().quit(0)


func _test_spatial_collision() -> void:
	# Put the direct hit left of a 64px cell and the splash target on the right. Across the cell edge,
	# confirm with a live sweep that the existing collision and blast radii still apply.
	# The 37 spread bodies sit on a 128px grid far from the hit, so each owns distinct cells
	# the sweep and splash never visit: naive work counts all 40 bodies while the index visits
	# only the two adjacent cells. Fixed positions and direct _sweep/_splash calls keep the
	# factor-four selectivity check free of frame scheduling and live cluster sampling.
	var direct := DamageTarget.new()
	var splash := DamageTarget.new()
	var far := DamageTarget.new()
	direct.position = Vector2(63, 70)
	splash.position = Vector2(82, 70)
	far.position = Vector2(150, 70)
	add_child(direct)
	add_child(splash)
	add_child(far)
	var spread: Array[DamageTarget] = []
	for i in 37:
		var body := DamageTarget.new()
		body.position = Vector2(
			500.0 + float(i % 7) * 128.0, 500.0 + float(i / 7) * 128.0)
		add_child(body)
		spread.append(body)
	var missile: Node2D = load(
		"res://scenes/actors/moon_missile.tscn").instantiate() as Node2D
	missile.set("damage", 10)
	missile.set("pierce", 2)
	var targets: Array[Node2D] = [direct, splash, far]
	for body in spread:
		targets.append(body)
	missile.call("set_candidates", targets, get_instance_id())
	add_child(missile)
	MISSILE_SCRIPT.begin_work_diagnostics()
	missile.call("launch", direct, 0, 1)
	missile.call("_cache_body_geometry")
	missile.call("_sweep", 0, Vector2(40, 64), Vector2(80, 64))
	var work: Dictionary = MISSILE_SCRIPT.end_work_diagnostics()
	_expect_equal(direct.received, 10, "direct-hit damage across a cell edge is kept")
	_expect_equal(splash.received, 5, "adjacent-cell splash damage is kept")
	_expect_equal(far.received, 0, "target outside splash radius is excluded")
	var fixture_broadphase: int = int(work["broadphase_checks"])
	var fixture_naive: int = int(work["naive_checks"])
	print("LATE_GAME_PERF deterministic spatial selectivity broadphase=",
		fixture_broadphase, " naive=", fixture_naive)
	_expect_true(fixture_broadphase * 4 < fixture_naive,
		"deterministic spread: spatial-cell candidates are under 25% of a full scan")
	missile.queue_free()
	direct.queue_free()
	splash.queue_free()
	far.queue_free()
	for body in spread:
		body.queue_free()


func _test_knight_splash_budget() -> void:
	# Deterministic detonation correctness only: one shell into a 40-body
	# roster, ten clustered inside the 48px blast, thirty spread far on a
	# 128px grid. The live per-tick work proof is the Knight sample below,
	# which measures real sweep, cache and detonation visits over ticks.
	var cluster: Array[DamageTarget] = []
	for i in 10:
		var body := DamageTarget.new()
		body.position = Vector2(float(i % 4) * 18.0, float(i / 4) * 18.0)
		add_child(body)
		cluster.append(body)
	var spread: Array[DamageTarget] = []
	for i in 30:
		var body := DamageTarget.new()
		body.position = Vector2(
			500.0 + float(i % 6) * 128.0, 500.0 + float(i / 6) * 128.0)
		add_child(body)
		spread.append(body)
	var shell: Node2D = load(
		"res://scenes/actors/moon_arrow.tscn").instantiate() as Node2D
	shell.set("damage", 22)
	shell.set("blast_radius", 48.0)
	shell.position = Vector2(27, 18)
	var candidates: Array[Node2D] = []
	for body in cluster:
		candidates.append(body)
	for body in spread:
		candidates.append(body)
	shell.call("set_candidates", candidates)
	add_child(shell)
	shell.call("_cache_body_geometry")
	_expect_equal((shell.get("_frame_bodies") as Array).size(), 40,
		"detonation fixture stages the full 40-body roster")
	# Same-tick strike pops share one flash per shell; damage still lands per
	# strike and the detonation landing always flashes. Fresh doubles, so the
	# blast-correctness roster below is untouched. Deltas, because earlier
	# fixtures' fading pops may still be queued.
	var proxy_one := DamageTarget.new()
	var proxy_two := DamageTarget.new()
	add_child(proxy_one)
	add_child(proxy_two)
	var pops_before: int = _impact_glyphs()
	shell.set("pierce", 10)
	shell.call("_strike", proxy_one, Vector2(27, 18))
	shell.call("_strike", proxy_two, Vector2(30, 20))
	_expect_equal(_impact_glyphs() - pops_before, 1,
		"two same-tick strikes share one pop")
	_expect_true(proxy_one.received > 0 and proxy_two.received > 0,
		"shared pop still damages every strike")
	shell.call("_detonate")
	_expect_equal(_impact_glyphs() - pops_before, 2,
		"detonation landing always flashes")
	proxy_one.queue_free()
	proxy_two.queue_free()
	for body in cluster:
		_expect_equal(body.received, 22, "blast catches the clustered body")
	for body in spread:
		_expect_equal(body.received, 0, "blast spares the far body")
	shell.queue_free()
	for body in cluster:
		body.queue_free()
	for body in spread:
		body.queue_free()
	# Split-tick pierce strikes must not each pop on a blast shell: the
	# exhausting strike detonates in the same tick under the 2.4x flash, so a
	# pierce-2 volley always costs two pops per shell and the late-game node
	# peak stops swinging with wall-clock tick alignment. Runs after the roster
	# asserts above so its detonation cannot disturb them.
	var split_shell: Node2D = load(
		"res://scenes/actors/moon_arrow.tscn").instantiate() as Node2D
	split_shell.set("damage", 22)
	split_shell.set("blast_radius", 48.0)
	split_shell.set("pierce", 2)
	split_shell.position = Vector2(27, 18)
	var split_one := DamageTarget.new()
	var split_two := DamageTarget.new()
	add_child(split_one)
	add_child(split_two)
	var split_targets: Array[Node2D] = [split_one, split_two]
	split_shell.call("set_candidates", split_targets)
	add_child(split_shell)
	split_shell.call("_cache_body_geometry")
	var split_before: int = _impact_glyphs()
	split_shell.call("_strike", split_one, Vector2(27, 18))
	await get_tree().physics_frame
	split_shell.call("_strike", split_two, Vector2(30, 20))
	_expect_equal(_impact_glyphs() - split_before, 2,
		"split-tick exhausting strike shares the detonation flash")
	_expect_true(split_one.received == 22 and split_two.received == 22,
		"skipped pop still damages every strike")
	split_one.queue_free()
	split_two.queue_free()


func _impact_glyphs() -> int:
	var total: int = 0
	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node.name == &"ProfileImpact" and not node.is_queued_for_deletion():
			total += 1
		for child in node.get_children():
			stack.append(child)
	return total


func _test_work_diagnostic_lifecycle() -> void:
	# Seed the two lanes that were alive before the sample starts, and confirm that fire/explode/node-free in the same tick
	# still returns the global total to exactly 0.
	var seeded: Node2D = load(
		"res://scenes/actors/moon_missile.tscn").instantiate() as Node2D
	add_child(seeded)
	var no_targets: Array[Node2D] = []
	seeded.call("launch_volley", no_targets, 2)
	var diagnostic_seed: Array[Node] = [seeded]
	MISSILE_SCRIPT.begin_work_diagnostics(diagnostic_seed)
	seeded.call("launch", null, 2, 3)
	seeded.call("_burst", 0)

	var transient: Node2D = load(
		"res://scenes/actors/moon_missile.tscn").instantiate() as Node2D
	add_child(transient)
	transient.call("launch_volley", no_targets, 2)
	transient.free()
	seeded.free()
	var completed: Dictionary = MISSILE_SCRIPT.end_work_diagnostics()
	_expect_equal(int(completed["live_lane_peak"]), 4,
		"diagnostic fire/explode sync lane peak")
	_expect_equal(int(completed["live_lanes"]), 0,
		"no live-lane leak after a diagnostic node strays")

	MISSILE_SCRIPT.begin_work_diagnostics()
	var clean: Dictionary = MISSILE_SCRIPT.end_work_diagnostics()
	_expect_equal(int(clean["live_lane_peak"]), 0,
		"lane-peak state resets between consecutive diagnostics")
	_expect_equal(int(clean["live_lanes"]), 0,
		"live-lane state resets between consecutive diagnostics")


func _sample(level: int, cycle: int, hero_path: String = WARDEN_PATH) -> Dictionary:
	seed(1000 + level * 17 + cycle)
	get_tree().root.set_meta(BOOST_META, [level, cycle])
	# The sequential runner shares one vault, and an earlier shrine select can
	# leave any hero equipped — cadence stages differ per hero, so every
	# sample pins its hero explicitly instead of assuming the default.
	var request: FileAccess = FileAccess.open(
		HERO_REQUEST_PATH, FileAccess.WRITE)
	request.store_string(hero_path + "\n")
	request.close()
	var arena: Node2D = ARENA_SCENE.instantiate() as Node2D
	add_child(arena)
	await get_tree().process_frame
	arena.set("_shielded", true)
	# Keep running collision/splash checks, but do not let pierce exhaustion despawn a lane first.
	# Then candidate visits and the node cap are measured at a denser worst case than live play.
	# The Knight sample keeps its recomputed real pierce instead: billion-pierce
	# shells would strike a dozen bodies each and the impact VFX alone would
	# spike the node count past anything live play can stage.
	if hero_path != KNIGHT_PATH:
		arena.set("_arrow_pierce", STRESS_TEST_PIERCE)

	var warmup_started: int = Time.get_ticks_usec()
	while float(Time.get_ticks_usec() - warmup_started) / 1000000.0 \
			< WARMUP_SECONDS:
		await get_tree().process_frame
		_pin_spirit_health()
	if hero_path == KNIGHT_PATH:
		# A real build that fires shells, not meteors: keep the max-power
		# growth the boost stages, but hold Starfall below evolution (three
		# cards) so the cannon volley stays a cannon volley. Recompute
		# rebuilds every derived rate from the kept cards.
		var live: Array[Relic] = arena.get("_taken") as Array[Relic]
		var dropped: Array[Relic] = []
		var starfall_kept: int = 0
		for relic in live:
			if Relic.family_of_relic(relic) == Relic.Family.STARFALL:
				if starfall_kept >= 3:
					dropped.append(relic)
					continue
				starfall_kept += 1
		for relic in dropped:
			live.erase(relic)
		arena.call("_recompute")
		_expect_true(not Relic.family_evolved(
			arena.get("_taken"), Relic.Family.STARFALL),
			"knight sample holds starfall below evolution")
		print("LATE_GAME_PERF knight missile power=",
			int(arena.get("_missile_power")))
	var samples: int = 0
	var cpu_values: Array[float] = []
	var physics_values: Array[float] = []
	var frame_values: Array[float] = []
	var frame_worst: float = 0.0
	var draw_peak: int = 0
	var primitive_peak: int = 0
	var node_peak: int = 0
	var spirit_peak: int = 0
	var friendly_peak: int = 0
	var hostile_peak: int = 0
	var lane_poll_peak: int = 0
	var trail_point_peak: int = 0
	MISSILE_SCRIPT.begin_work_diagnostics(_missile_projectiles())
	ARROW_SCRIPT.begin_work_diagnostics()
	var physics_started: int = Engine.get_physics_frames()
	var started: int = Time.get_ticks_usec()
	var previous: int = started
	while float(Time.get_ticks_usec() - started) / 1000000.0 < SAMPLE_SECONDS:
		await get_tree().process_frame
		_pin_spirit_health()
		var now: int = Time.get_ticks_usec()
		var frame_ms: float = float(now - previous) / 1000.0
		previous = now
		samples += 1
		frame_values.append(frame_ms)
		frame_worst = maxf(frame_worst, frame_ms)
		cpu_values.append(
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		physics_values.append(Performance.get_monitor(
			Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		draw_peak = maxi(draw_peak, int(Performance.get_monitor(
			Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		primitive_peak = maxi(primitive_peak, int(Performance.get_monitor(
			Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		node_peak = maxi(node_peak, int(Performance.get_monitor(
			Performance.OBJECT_NODE_COUNT)))
		spirit_peak = maxi(spirit_peak,
			get_tree().get_node_count_in_group("spirits"))
		friendly_peak = maxi(friendly_peak,
			get_tree().get_node_count_in_group("friendly_projectiles"))
		hostile_peak = maxi(hostile_peak,
			get_tree().get_node_count_in_group("hostile_projectiles"))
		var missile_work: Dictionary = _missile_work()
		lane_poll_peak = maxi(
			lane_poll_peak, int(missile_work["lanes"]))
		trail_point_peak = maxi(
			trail_point_peak, int(missile_work["trail_points"]))

	var missile_checks: Dictionary = MISSILE_SCRIPT.end_work_diagnostics()
	var arrow_checks: Dictionary = ARROW_SCRIPT.end_work_diagnostics()
	var physics_steps: int = maxi(
		Engine.get_physics_frames() - physics_started, 1)
	var result: Dictionary = {
		"samples": samples,
		"frame_median_ms": _percentile(frame_values, 0.50),
		"frame_p95_ms": _percentile(frame_values, 0.95),
		"frame_worst_ms": frame_worst,
		"cpu_median_ms": _percentile(cpu_values, 0.50),
		"cpu_p95_ms": _percentile(cpu_values, 0.95),
		"physics_median_ms": _percentile(physics_values, 0.50),
		"physics_p95_ms": _percentile(physics_values, 0.95),
		"physics_steps": physics_steps,
		"draw_peak": draw_peak,
		"primitive_peak": primitive_peak,
		"node_peak": node_peak,
		"spirit_peak": spirit_peak,
		"friendly_peak": friendly_peak,
		"hostile_peak": hostile_peak,
		"missile_lane_poll_peak": lane_poll_peak,
		"missile_lane_diagnostic_peak": int(
			missile_checks["live_lane_peak"]),
		"missile_lane_diagnostic_end": int(missile_checks["live_lanes"]),
		"missile_trail_point_peak": trail_point_peak,
		"naive_body_checks": int(missile_checks["naive_checks"]),
		"broadphase_body_checks": int(missile_checks["broadphase_checks"]),
		"shell_broadphase_checks": int(arrow_checks["broadphase_checks"]),
		"shell_cache_builds": int(arrow_checks["cache_builds"]),
		"shell_cache_scanned": int(arrow_checks["cache_scanned"]),
		"shell_cache_hits": int(arrow_checks["cache_hits"]),
		"shell_detonations": int(arrow_checks["detonations"]),
		# Bullets that brush past quicken the hands for a moment. The build is what counts here.
		"arrow_cooldown": float(arena.get("_arrow_cooldown")) / float(arena.get("_weave").haste()),
		# As it was set: a graze may have come since, so the line above can only be too long.
		"arrow_cooldown_set": float(arena.get("_arrow_cooldown")),
	}
	arena.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	return result


func _pin_spirit_health() -> void:
	# Stop one sample emptying of spirits from kill-count RNG. Movement, AI, hit,
	# projectile checks still run; only dying-out is blocked so each cycle cap is reproduced.
	for spirit in get_tree().get_nodes_in_group("spirits"):
		if is_instance_valid(spirit) and not bool(spirit.get("_perishing")):
			spirit.set("_health", 1000000000)


func _percentile(values: Array[float], ratio: float) -> float:
	if values.is_empty():
		return 0.0
	var ordered: Array[float] = values.duplicate()
	ordered.sort()
	var index: int = clampi(
		roundi(float(ordered.size() - 1) * ratio), 0, ordered.size() - 1)
	return ordered[index]


func _missile_work() -> Dictionary:
	var lanes: int = 0
	var trail_points: int = 0
	for projectile in get_tree().get_nodes_in_group("friendly_projectiles"):
		if not is_instance_valid(projectile) \
				or projectile.get_script() != MISSILE_SCRIPT:
			continue
		lanes += int(projectile.get("_live_count"))
		var trails: Array = projectile.get("_trails") as Array
		for trail in trails:
			trail_points += (trail as Array).size()
	return {"lanes": lanes, "trail_points": trail_points}


func _missile_projectiles() -> Array[Node]:
	var projectiles: Array[Node] = []
	for projectile in get_tree().get_nodes_in_group("friendly_projectiles"):
		if is_instance_valid(projectile) \
				and projectile.get_script() == MISSILE_SCRIPT:
			projectiles.append(projectile)
	return projectiles


func _is_isolated() -> bool:
	var expected_root: String = OS.get_environment(
		"MOONLIT" + "_VAULT" + "_TEST" + "_ROOT").simplify_path()
	var user_root: String = ProjectSettings.globalize_path("user://").simplify_path()
	var safe: bool = not expected_root.is_empty() \
		and user_root.begins_with(expected_root + "/")
	if not safe:
		printerr("late-game performance test aborted: user:// path is not isolated — ", user_root)
	return safe


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	_checked += 1
	if actual == expected:
		return
	_failed += 1
	printerr("  failed: ", label, " — expected ", expected, ", got ", actual)


func _expect_true(value: bool, label: String) -> void:
	_expect_equal(value, true, label)
