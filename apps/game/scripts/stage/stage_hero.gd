class_name StageHero
extends StageModel
## The hero in the 3D view: bones, clips and the weapon that sits in the hand.
##
## The legs run or stand by themselves. Over them the upper body holds a gun up (`aim`), swings a
## blade (`swing`) or jolts from a blow (`jolt`).

const HERO_SHADER: Shader = preload("res://shaders/stage/actor_hero.gdshader")
const HERO_EDGE_SHADER: Shader = preload("res://shaders/stage/actor_hero_edge.gdshader")
const BEHIND_SHADER: Shader = preload("res://shaders/stage/actor_behind.gdshader")
const RING_SHADER: Shader = preload("res://shaders/stage/ring.gdshader")
const SIZE: float = 0.95
const LINE: float = 0.024
const LEGS: PackedStringArray = ["UpLeg", "Leg", "Foot", "Toe", "Hips"]
## Seconds a swing is seen at least: at the end of a night the blows come faster than an arm.
const SWING_LEAST: float = 0.24
## A blow is seen from here on. Before it the arm only winds up, and the cut is already there.
const SWING_FROM: float = 0.36
## A gun never hangs lower than this: the mouth of it would sink into the ground.
const GUN_LEAST: float = 0.3

var gun: bool = false
## The same weapon in the left hand too.
var two_handed: bool = false

var _tree: AnimationTree = null
var _player: AnimationPlayer = null
var _state: String = ""
var _aim: float = 0.0
var _ring: MeshInstance3D = null
var _weapon: MeshInstance3D = null


static func for_hero(id: String, holds_gun: bool, accent: Color) -> StageHero:
	var hero := StageHero.new()
	hero.gun = holds_gun
	hero.paint_shader = HERO_SHADER
	hero.edge_shader = HERO_EDGE_SHADER
	hero.two_handed = id == "dancer"
	hero.dress("heroes/" + id, SIZE, 0.0, {"lift": 1.16}, LINE)
	hero._build_tree()
	# Drawn after everything solid, so a mark is left only where the hero is really seen.
	for material: ShaderMaterial in hero._paints + hero._edges:
		material.render_priority = 1
	var behind := ShaderMaterial.new()
	behind.shader = BEHIND_SHADER
	behind.render_priority = 5
	behind.set_shader_parameter("color", Color(accent.lerp(Color.WHITE, 0.25), 0.6))
	hero.add_pass(behind)
	hero._add_ring(accent)
	return hero


func _prepare() -> void:
	for node: Node in body.find_children("Weapon*", "MeshInstance3D", true, false):
		_weapon = node as MeshInstance3D
	if two_handed and _weapon != null:
		_arm_left_hand()


## Hang the weapon of the right hand from the left one, as a mirror would show it.
func _arm_left_hand() -> void:
	var bones := body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var right: int = -1
	var left: int = -1
	for bone in bones.get_bone_count():
		if bones.get_bone_name(bone).ends_with("RightHand"):
			right = bone
		elif bones.get_bone_name(bone).ends_with("LeftHand"):
			left = bone
	var held: Transform3D = _weapon.transform
	var above: Node = _weapon.get_parent()
	while above is Node3D and not (above is BoneAttachment3D) and above != bones:
		held = (above as Node3D).transform * held
		above = above.get_parent()
	var mirror := Transform3D(Basis.from_scale(Vector3(-1.0, 1.0, 1.0)), Vector3.ZERO)
	var flat := Transform3D(Basis.from_scale(Vector3(1.0, 1.0, -1.0)), Vector3.ZERO)
	var there: Transform3D = mirror * bones.get_bone_global_rest(right) * held * flat
	var hand := BoneAttachment3D.new()
	hand.bone_name = bones.get_bone_name(left)
	bones.add_child(hand)
	var second := MeshInstance3D.new()
	second.name = "WeaponLeft"
	second.mesh = _weapon.mesh
	second.transform = bones.get_bone_global_rest(left).affine_inverse() * there
	hand.add_child(second)


## Where the gun ends, in the world.
func muzzle() -> Vector3:
	var box: AABB = _weapon.get_aabb()
	return _weapon.global_transform * Vector3(box.end.x, box.get_center().y, box.get_center().z)


## How full the ring of near misses is, and how hot the hands are from them (`Weave`).
func set_ring(filled: float, heat: float) -> void:
	_ring.material_override.set_shader_parameter("filled", filled)
	_ring.material_override.set_shader_parameter("heat", heat)


## Only the figure: no ring at its feet and no mark behind trees.
func set_plain() -> void:
	_ring.visible = false
	add_pass(null)


## Hold still at one moment of a clip, `part` of the way through it. A gun can be `raised`: 0 is
## hanging from the hand, 1 is at the shoulder.
func pose(clip: String, part: float, raised: float = 0.0) -> void:
	_tree.active = false
	if not _player.has_animation(clip):
		clip = "idle"
	var bones := body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var up: Array[Quaternion] = []
	if gun and raised > 0.0 and _player.has_animation("attack_run"):
		_stand_at("attack_run", 0.0)
		for bone in bones.get_bone_count():
			up.append(bones.get_bone_pose_rotation(bone))
	_stand_at(clip, part)
	for bone in up.size():
		var leg: bool = false
		for name_part: String in LEGS:
			leg = leg or name_part in bones.get_bone_name(bone)
		if not leg:
			bones.set_bone_pose_rotation(bone,
				bones.get_bone_pose_rotation(bone).slerp(up[bone], raised))


func _stand_at(clip: String, part: float) -> void:
	_player.play(clip)
	_player.seek(_player.get_animation(clip).length * part, true)
	_player.pause()


func _add_ring(accent: Color) -> void:
	var ring := MeshInstance3D.new()
	_ring = ring
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.7, 1.7)
	ring.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = RING_SHADER
	material.set_shader_parameter("color", Color(accent, 0.85))
	ring.material_override = material
	ring.position.y = 0.05
	add_child(ring)


func _build_tree() -> void:
	_player = body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for clip: String in ["idle", "run", "attack_run", "talk"]:
		if _player.has_animation(clip):
			_player.get_animation(clip).loop_mode = Animation.LOOP_PINGPONG \
				if clip == "idle" else Animation.LOOP_LINEAR
	var graph := AnimationNodeBlendTree.new()
	var legs := AnimationNodeTransition.new()
	legs.xfade_time = 0.12
	var states: PackedStringArray = PackedStringArray()
	for clip: String in ["idle", "run", "dead"]:
		if _player.has_animation(clip):
			states.append(clip)
	for index in states.size():
		legs.add_input(states[index])
		_add_clip(graph, states[index], states[index])
		var pace := AnimationNodeTimeScale.new()
		graph.add_node(states[index] + "_pace", pace)
		graph.connect_node(states[index] + "_pace", 0, states[index])
	graph.add_node("legs", legs)
	for index in states.size():
		graph.connect_node("legs", index, states[index] + "_pace")
	var last: String = "legs"
	if gun and _player.has_animation("attack_run"):
		var hold := AnimationNodeBlend2.new()
		_upper_body_only(hold, "attack_run")
		_add_clip(graph, "hold_clip", "attack_run")
		graph.add_node("hold", hold)
		graph.connect_node("hold", 0, last)
		graph.connect_node("hold", 1, "hold_clip")
		last = "hold"
	for one: Array in [["swing", "attack"], ["jolt", "hit"]]:
		var clip: String = one[1]
		if not _player.has_animation(clip):
			continue
		var shot := AnimationNodeOneShot.new()
		shot.fadein_time = 0.04
		shot.fadeout_time = 0.12
		_upper_body_only(shot, clip)
		_add_clip(graph, clip, clip)
		graph.add_node(clip + "_pace", AnimationNodeTimeScale.new())
		graph.connect_node(clip + "_pace", 0, clip)
		graph.add_node(one[0], shot)
		graph.connect_node(one[0], 0, last)
		graph.connect_node(one[0], 1, clip + "_pace")
		last = one[0]
	graph.connect_node("output", 0, last)
	_tree = AnimationTree.new()
	_tree.tree_root = graph
	body.add_child(_tree)
	_tree.anim_player = _tree.get_path_to(_player)
	_tree.active = true
	_tree.set("parameters/idle_pace/scale", 0.55)
	move("idle")


func _add_clip(graph: AnimationNodeBlendTree, node: String, clip: String) -> void:
	var source := AnimationNodeAnimation.new()
	source.animation = clip
	if clip == "attack":
		var length: float = _player.get_animation(clip).length
		source.use_custom_timeline = true
		source.start_offset = length * SWING_FROM
		source.timeline_length = length * (1.0 - SWING_FROM)
	graph.add_node(node, source)


func _upper_body_only(node: AnimationNode, clip: String) -> void:
	node.filter_enabled = true
	var animation: Animation = _player.get_animation(clip)
	for track in animation.get_track_count():
		var path: String = String(animation.track_get_path(track))
		var leg: bool = false
		for part: String in LEGS:
			leg = leg or part in path
		if not leg:
			node.set_filter_path(NodePath(path), true)


## `idle`, `run` or `dead`.
func move(state: String, pace: float = 1.0) -> void:
	if state == "run":
		_tree.set("parameters/run_pace/scale", pace)
	if state == _state:
		return
	_state = state
	_tree.set("parameters/legs/transition_request", state)


## Bring the gun up to the shoulder, or let it down.
func aim(up: bool, delta: float) -> void:
	if not gun:
		return
	_aim = move_toward(_aim, 1.0 if up else 0.0, delta * (12.0 if up else 4.0))
	_tree.set("parameters/hold/blend_amount", 0.0 if _state == "dead" else lerpf(GUN_LEAST, 1.0, _aim))
	# The clips hold the gun across the body, each at its own angle. Turn the whole hero so that
	# the gun, not the chest, looks where the shot goes.
	var along: Vector3 = body.global_transform.basis.inverse() * _weapon.global_transform.basis.x
	var across: float = -atan2(along.x, along.z) * _aim
	body.rotation.y = lerp_angle(body.rotation.y, across, minf(delta * 20.0, 1.0))


func swing(seconds: float) -> void:
	if not _player.has_animation("attack"):
		return
	var length: float = _player.get_animation("attack").length * (1.0 - SWING_FROM)
	_tree.set("parameters/attack_pace/scale", length / maxf(seconds, SWING_LEAST))
	_tree.set("parameters/swing/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func jolt() -> void:
	if _player.has_animation("hit"):
		_tree.set("parameters/hit_pace/scale", 1.6)
		_tree.set("parameters/jolt/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
