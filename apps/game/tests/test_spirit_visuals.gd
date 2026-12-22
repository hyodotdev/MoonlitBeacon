extends SceneTree

## Confirm live-combat regular enemies and bosses consume only original sheets.

const SPIRIT_SCENE: PackedScene = preload("res://scenes/actors/spirit.tscn")
const CUSTOM_PREFIX: String = "res://assets/custom/actors/"
const ENEMY_CELL: int = 144
const GUARDIAN_CELL: int = 384
## Legacy cells rendered through the (0.9, 0.85) sprite squash. Painted sheets
## are 3x at visual_scale 1/3, so the world body must match these exactly.
const LEGACY_SQUASH: Vector2 = Vector2(0.9, 0.85)
const LEGACY_ENEMY_CELL: int = 48
const DIRECTIONS: Array[StringName] = [&"down", &"up", &"left", &"right"]
## Every state a guardian is drawn in.
const GUARDIAN_ANIMATIONS: Array[StringName] = [
	&"float_down",
	&"guardian_windup",
	&"guardian_volley",
	&"guardian_alt_windup",
	&"guardian_charge",
	&"guardian_pause",
	&"guardian_recover",
	&"guardian_defeat",
]
const GUARDIAN_POSES: int = 8

const ENEMY_CASES: Array[Dictionary] = [
	{"id": "wisp", "resource": "res://resources/wisp.tres"},
	{"id": "stalker", "resource": "res://resources/stalker.tres"},
	{"id": "swarm", "resource": "res://resources/swarm.tres"},
	{"id": "ember", "resource": "res://resources/ember.tres"},
	{"id": "drifter", "resource": "res://resources/drifter.tres"},
	{"id": "weaver", "resource": "res://resources/weaver.tres"},
	{"id": "caster", "resource": "res://resources/caster.tres"},
]

const GUARDIANS: PackedStringArray = [
	"forest", "forest_thorn", "field", "field_storm", "camp", "camp_siege",
	"frost", "frost_rime", "marsh", "marsh_glow", "ruins", "ruins_halo",
]

var _failed: int = 0
var _checked: int = 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_scene_fallback()
	_test_enemies()
	_test_guardians()
	_test_legacy_guardian_resource()
	_finish()


func _test_scene_fallback() -> void:
	var spirit: Node2D = SPIRIT_SCENE.instantiate() as Node2D
	_expect_true(spirit != null, "Spirit scene instance")
	if spirit == null:
		return
	var sprite: AnimatedSprite2D = spirit.get_node("Sprite") as AnimatedSprite2D
	_expect_true(sprite != null, "Spirit fallback Sprite")
	if sprite == null:
		spirit.free()
		return

	var frames: SpriteFrames = sprite.sprite_frames
	_expect_true(frames != null, "Spirit fallback SpriteFrames")
	if frames != null:
		for facing_index in DIRECTIONS.size():
			var animation := StringName("float_" + DIRECTIONS[facing_index])
			_expect_true(
				frames.has_animation(animation),
				"Spirit fallback %s exists" % animation)
			if not frames.has_animation(animation):
				continue
			_expect_equal(
				frames.get_frame_count(animation),
				4,
				"Spirit fallback %s frame count" % animation)
			for frame_index in 4:
				_expect_atlas(
					frames.get_frame_texture(animation, frame_index),
					"res://assets/custom/actors/spirits/wisp.png",
					Rect2(
						facing_index * ENEMY_CELL,
						frame_index * ENEMY_CELL,
						ENEMY_CELL,
						ENEMY_CELL),
					"Spirit fallback %s[%d]" % [animation, frame_index])
	spirit.free()


func _test_enemies() -> void:
	var sheet_paths: Dictionary = {}
	var alpha_masks: Dictionary = {}
	var full_images: Dictionary = {}
	for enemy_case in ENEMY_CASES:
		var enemy_id: String = str(enemy_case["id"])
		var resource_path: String = str(enemy_case["resource"])
		var kind: SpiritKind = load(resource_path) as SpiritKind
		_expect_true(kind != null, "%s SpiritKind loaded" % enemy_id)
		if kind == null:
			continue

		var expected_sheet: String = (
			"res://assets/custom/actors/spirits/%s.png" % enemy_id)
		_expect_texture_path(kind.sheet, expected_sheet, "%s default sheet" % enemy_id)
		_expect_false(
			kind.sheet.resource_path.contains("/third_party/"),
			"%s does not use free-pack assets" % enemy_id)
		_expect_equal(kind.sheet.get_size(), Vector2(576, 864), "%s sheet size" % enemy_id)
		_expect_equal(kind.cell, ENEMY_CELL, "%s cell size" % enemy_id)
		_expect_equal(kind.facings, 4, "%s facing count" % enemy_id)
		_expect_equal(kind.frames, 4, "%s frame count" % enemy_id)
		_expect_equal(kind.reaction_rows, 2, "%s hurt and defeat rows" % enemy_id)
		_expect_equal(kind.lift, -8.0, "%s shadow foot origin" % enemy_id)
		_expect_equal(kind.tint, Color.WHITE, "%s original palette preserved" % enemy_id)

		_expect_false(
			sheet_paths.has(kind.sheet.resource_path),
			"%s dedicated sheet path" % enemy_id)
		sheet_paths[kind.sheet.resource_path] = true
		var image: Image = kind.sheet.get_image()
		_expect_true(image != null, "%s runtime image" % enemy_id)
		if image != null:
			var alpha_digest: String = _image_digest(image, true)
			var full_digest: String = _image_digest(image, false)
			_expect_false(
				alpha_masks.has(alpha_digest),
				"%s silhouette distinct from other regular enemies" % enemy_id)
			_expect_false(
				full_images.has(full_digest),
				"%s palette and frames distinct from other regular enemies" % enemy_id)
			alpha_masks[alpha_digest] = true
			full_images[full_digest] = true

		_test_runtime_kind(enemy_id, kind, expected_sheet, 4, 4, ENEMY_CELL)

	_expect_equal(sheet_paths.size(), 7, "7 dedicated regular-enemy sheets")
	_expect_equal(alpha_masks.size(), 7, "7 regular-enemy silhouettes")


func _test_guardians() -> void:
	var masks: Dictionary = {}
	var pictures: Dictionary = {}
	for id in GUARDIANS:
		var kind: SpiritKind = load("res://resources/guardian_%s.tres" % id) as SpiritKind
		_expect_true(kind != null, "%s guardian loaded" % id)
		if kind == null:
			continue
		var sheet: String = CUSTOM_PREFIX + "guardians/%s.png" % id
		_expect_texture_path(kind.sheet, sheet, "%s sheet" % id)
		_expect_equal(kind.sheet.get_size(), Vector2(4, 2) * GUARDIAN_CELL, "%s sheet size" % id)
		_expect_equal(kind.cell, GUARDIAN_CELL, "%s cell size" % id)
		_expect_equal(kind.facings, 1, "%s facing count" % id)
		_expect_equal(kind.frames, GUARDIAN_POSES, "%s pose count" % id)
		_expect_equal(kind.tint, Color.WHITE, "%s original palette preserved" % id)
		var image: Image = kind.sheet.get_image()
		_expect_true(image != null, "%s runtime image" % id)
		if image != null:
			# Every place's guardian, and its stronger form, is its own drawing.
			masks[_image_digest(image, true)] = true
			pictures[_image_digest(image, false)] = true
			_test_guardian_poses(id, image)
		_test_guardian_runtime(id, kind, sheet)
	_expect_equal(masks.size(), GUARDIANS.size(), "a silhouette for every guardian")
	_expect_equal(pictures.size(), GUARDIANS.size(), "a painting for every guardian")


## Eight different drawings, none cut off by its cell, all standing on or over one floor.
func _test_guardian_poses(id: String, image: Image) -> void:
	var seen: Dictionary = {}
	for pose in GUARDIAN_POSES:
		var cell: Image = image.get_region(Rect2i(
			Vector2i(pose % 4, pose / 4) * GUARDIAN_CELL, Vector2i.ONE * GUARDIAN_CELL))
		seen[_image_digest(cell, true)] = true
		var used: Rect2i = cell.get_used_rect()
		_expect_true(used.position.x > 0 and used.position.y > 0
			and used.end.x < GUARDIAN_CELL and used.end.y < GUARDIAN_CELL,
			"%s pose %d is whole" % [id, pose])
		_expect_true(used.end.y > GUARDIAN_CELL * 0.86, "%s pose %d is near the floor" % [id, pose])
		_expect_true(used.size.x > GUARDIAN_CELL * 0.4, "%s pose %d fills its cell" % [id, pose])
	_expect_equal(seen.size(), GUARDIAN_POSES, "%s eight different poses" % id)


func _test_guardian_runtime(id: String, kind: SpiritKind, sheet: String) -> void:
	var spirit: Node2D = SPIRIT_SCENE.instantiate() as Node2D
	spirit.set("kind", kind)
	spirit.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(spirit)
	var sprite: AnimatedSprite2D = spirit.get_node("Sprite") as AnimatedSprite2D
	_expect_equal(sprite.texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR,
		"%s painted sheet smooth filter" % id)
	# Its feet are on its shadow: no hovering offset, and the sole of the cell at the root.
	_expect_equal(sprite.offset, Vector2.ZERO, "%s stands" % id)
	var foot: float = sprite.position.y + sprite.scale.y * (GUARDIAN_CELL * 0.5 - 6.0)
	_expect_approx(foot, 1.0, 1.5, "%s feet on the ground" % id)
	_expect_approx(sprite.scale.x, sprite.scale.y, 0.001, "%s is not stretched" % id)
	var frames: SpriteFrames = sprite.sprite_frames
	for animation in GUARDIAN_ANIMATIONS:
		_expect_true(frames.has_animation(animation), "%s %s exists" % [id, animation])
		if not frames.has_animation(animation):
			continue
		_expect_true(frames.get_frame_count(animation) > 0, "%s %s has drawings" % [id, animation])
		for index in frames.get_frame_count(animation):
			var atlas: AtlasTexture = frames.get_frame_texture(animation, index) as AtlasTexture
			_expect_true(atlas != null and atlas.atlas.resource_path == sheet
				and atlas.region.size == Vector2.ONE * GUARDIAN_CELL
				and Rect2(Vector2.ZERO, kind.sheet.get_size()).encloses(atlas.region),
				"%s %s[%d] is one of its poses" % [id, animation, index])
	# It is told apart in the fight: winding up, striking, resting and beaten never look the same.
	var looks: Dictionary = {}
	for animation: StringName in [&"float_down", &"guardian_windup", &"guardian_charge",
			&"guardian_recover", &"guardian_defeat"]:
		var last: int = frames.get_frame_count(animation) - 1
		looks[(frames.get_frame_texture(animation, 0 if animation == &"guardian_charge" else last)
			as AtlasTexture).region] = true
	_expect_equal(looks.size(), 5, "%s five states look different" % id)
	# Shots go for its middle and stop at its bulk; an ordinary spirit keeps its small target.
	_expect_true(Impact.body_centre(spirit).y < spirit.global_position.y - 15.0,
		"%s is met at its middle" % id)
	_expect_true(Impact.body_radius(spirit) > 12.0, "%s is as wide as it looks" % id)
	spirit.free()


func _test_runtime_kind(
		actor_id: String,
		kind: SpiritKind,
		expected_sheet: String,
		facings: int,
		frame_count: int,
		cell: int,
	) -> void:
	var spirit: Node2D = SPIRIT_SCENE.instantiate() as Node2D
	_expect_true(spirit != null, "%s runtime instance" % actor_id)
	if spirit == null:
		return
	spirit.set("kind", kind)
	spirit.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(spirit)
	var sprite: AnimatedSprite2D = spirit.get_node("Sprite") as AnimatedSprite2D
	_expect_true(sprite != null, "%s runtime Sprite" % actor_id)
	var hit_flash: Color = spirit.call("_white_flash_modulate")
	_expect_true(
		hit_flash.r >= 1.64
			and hit_flash.g >= 1.64
			and hit_flash.b >= 1.64,
		"%s custom-palette hit flash" % actor_id)
	if sprite != null:
		_expect_equal(
			sprite.texture_filter,
			CanvasItem.TEXTURE_FILTER_LINEAR,
			"%s painted sheet smooth filter" % actor_id)
		# The world body must render exactly as the legacy sheet did: the
		# sprite keeps the legacy squash, visual_scale only shrinks the zoom.
		var legacy_cell: int = LEGACY_ENEMY_CELL
		var want: Vector2 = Vector2(
			float(legacy_cell) * LEGACY_SQUASH.x,
			float(legacy_cell) * LEGACY_SQUASH.y)
		var got: Vector2 = sprite.scale * float(cell)
		_expect_approx(got.x, want.x, 0.01, "%s world body width" % actor_id)
		_expect_approx(got.y, want.y, 0.01, "%s world body height" % actor_id)
		var frames: SpriteFrames = sprite.sprite_frames
		_expect_true(frames != null, "%s runtime SpriteFrames" % actor_id)
		if frames != null:
			for facing_index in facings:
				var animation := StringName(
					"float_" + DIRECTIONS[min(facing_index, DIRECTIONS.size() - 1)])
				_expect_true(
					frames.has_animation(animation),
					"%s %s exists" % [actor_id, animation])
				if not frames.has_animation(animation):
					continue
				_expect_equal(
					frames.get_frame_count(animation),
					frame_count,
					"%s %s frame count" % [actor_id, animation])
				for frame_index in frame_count:
					var region := Rect2(
						facing_index * cell,
						frame_index * cell,
						cell,
						cell)
					_expect_atlas(
						frames.get_frame_texture(animation, frame_index),
						expected_sheet,
						region,
						"%s %s[%d]" % [actor_id, animation, frame_index])

			# Under the four rows of movement: taking a blow, then falling.
			for reaction in kind.reaction_rows:
				for facing_index in facings:
					var pose := StringName("%s_%s" % [
						["hurt", "defeat"][reaction], DIRECTIONS[facing_index]])
					_expect_true(
						frames.has_animation(pose), "%s %s exists" % [actor_id, pose])
					if frames.has_animation(pose):
						_expect_atlas(
							frames.get_frame_texture(pose, 0), expected_sheet,
							Rect2(facing_index * cell, (4 + reaction) * cell, cell, cell),
							"%s %s" % [actor_id, pose])
	spirit.free()


func _test_legacy_guardian_resource() -> void:
	# No longer used directly in Arena, but a compat resource the course/editor can still open
	# must not fall back to the free guardian.png.
	var kind: SpiritKind = load("res://resources/guardian.tres") as SpiritKind
	_expect_true(kind != null, "compat guardian resource")
	if kind == null:
		return
	for texture: Texture2D in [kind.sheet]:
		_expect_true(texture != null, "compat guardian state slot")
		if texture != null:
			_expect_true(
				texture.resource_path.begins_with(CUSTOM_PREFIX),
				"compat guardian custom path")
			_expect_false(
				texture.resource_path.contains("/third_party/"),
				"compat guardian does not use free-pack assets")
	_expect_equal(kind.cell, GUARDIAN_CELL, "compat guardian cell size")
	_expect_equal(kind.frames, GUARDIAN_POSES, "compat guardian pose count")
	_expect_equal(kind.lift, -61.0, "compat guardian foot origin")


func _image_digest(image: Image, alpha_only: bool) -> String:
	var bytes := PackedByteArray()
	if alpha_only:
		bytes.resize(image.get_width() * image.get_height())
		var offset: int = 0
		for y in image.get_height():
			for x in image.get_width():
				bytes[offset] = 255 if image.get_pixel(x, y).a > 0.0 else 0
				offset += 1
	else:
		bytes = image.get_data()
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()


func _expect_texture_path(
		texture: Texture2D,
		expected_path: String,
		label: String,
	) -> void:
	_expect_true(texture != null, label + " Texture2D")
	if texture == null:
		return
	_expect_equal(texture.resource_path, expected_path, label + " path")


func _expect_atlas(
		texture: Texture2D,
		expected_path: String,
		expected_region: Rect2,
		label: String,
	) -> void:
	var atlas_texture: AtlasTexture = texture as AtlasTexture
	_expect_true(atlas_texture != null, label + " AtlasTexture")
	if atlas_texture == null:
		return
	_expect_true(atlas_texture.atlas != null, label + " atlas")
	if atlas_texture.atlas == null:
		return
	_expect_equal(atlas_texture.atlas.resource_path, expected_path, label + " path")
	_expect_equal(atlas_texture.region, expected_region, label + " region")


func _finish() -> void:
	if _failed > 0:
		printerr("spirit/guardian sheet test failed — ", _failed, "/", _checked, " case(s)")
		quit(1)
		return
	print("spirit/guardian sheet test passed — ", _checked, " case(s)")
	quit(0)


func _expect_false(actual: bool, label: String) -> void:
	_expect_equal(actual, false, label)


func _expect_true(actual: bool, label: String) -> void:
	_expect_equal(actual, true, label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	_checked += 1
	if actual == expected:
		return
	_failed += 1
	printerr("  FAIL ", label, " — expected=", expected, " actual=", actual)


func _expect_approx(actual: float, expected: float, tolerance: float, label: String) -> void:
	_checked += 1
	if absf(actual - expected) <= tolerance:
		return
	_failed += 1
	printerr("  FAIL ", label, " — expected~", expected, " actual=", actual)
