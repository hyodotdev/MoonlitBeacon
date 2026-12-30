extends Node

## Updates over the air: a store build takes none, and a bad one cannot be kept.
##
## The first half pins `project.godot`: no key, so the addon does nothing in the store app, and the
## first autoload, so an update that a test app takes covers every script. The second half boots the
## title with a stand-in for the addon and checks when a running update is confirmed: not before the
## stage's paints are made, because an update whose paints crash the phone has to be rolled back.

const PRODUCTION_SCENE: PackedScene = preload("res://scenes/menus/production_entry.tscn")
const SETTLE_FRAMES: int = 5

var _failed: int = 0
var _checked: int = 0


class StubUpdates extends Node:
	var calls: Array[String] = []

	func notify_app_ready() -> void:
		calls.append("confirm")

	func sync() -> void:
		calls.append("look")


## Logged-out stub: the gate stays parked for the title behind it.
class StubHost extends Node:
	signal production_changed(state: Dictionary)
	signal production_conflict(local: Dictionary, cloud: Dictionary)
	signal production_error(error: Dictionary)

	func startup() -> void:
		pass

	func providers_for_entry() -> Array:
		return []

	func identity_for_entry() -> Dictionary:
		return {"stable_id": ""}

	func account_state() -> Dictionary:
		return {"offline": false}

	func saved_gate_summary() -> Dictionary:
		return {"has_save": false}

	func provider_label(provider_id: String) -> String:
		return provider_id

	func note_first_paint() -> void:
		pass

	func release_entry_hold() -> void:
		pass

	func cancel_entry_plan() -> void:
		pass


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_store_settings()
	var real: Node = get_node("/root/CodePush")
	get_tree().root.remove_child(real)
	await _test_confirmed_after_the_paints()
	await _test_leaving_before_the_paints()
	await _test_title_without_the_addon()
	get_tree().root.add_child(real)
	if _failed > 0:
		printerr("code-push test failed — ", _failed, "/", _checked, " case(s)")
		get_tree().quit(1)
		return
	print("code-push test passed — ", _checked, " case(s)")
	get_tree().quit(0)


func _test_store_settings() -> void:
	var project := ConfigFile.new()
	_expect(project.load("res://project.godot") == OK, "project.godot can be read")
	_expect(project.get_section_keys("autoload")[0] == "CodePush", "CodePush is the first autoload")
	for key: String in project.get_section_keys("code_push"):
		_expect(project.get_value("code_push", key) == "", "code_push/%s is empty in the store app" % key)


func _test_confirmed_after_the_paints() -> void:
	var updates: StubUpdates = _add_updates()
	var entry: ProductionEntry = _boot()
	var fires := FirstFires.new()
	entry.add_child(fires)
	entry._fires = fires
	await _settle()
	await _draw()
	_expect(updates.calls.is_empty(), "nothing is confirmed while the paints are made")
	fires.finished.emit()
	await _settle()
	_expect(updates.calls.is_empty(), "nor before the title is drawn")
	await _draw()
	_expect(updates.calls == ["confirm", "look"], "then it is confirmed once, before looking for the next")
	await _remove(entry)
	await _remove(updates)


func _test_leaving_before_the_paints() -> void:
	var updates: StubUpdates = _add_updates()
	var entry: ProductionEntry = _boot()
	var fires := FirstFires.new()
	entry.add_child(fires)
	entry._fires = fires
	await _settle()
	await _remove(entry)
	await _draw()
	_expect(updates.calls.is_empty(), "a title that goes away early confirms nothing")
	await _remove(updates)


func _test_title_without_the_addon() -> void:
	var entry: ProductionEntry = _boot()
	await _settle()
	await _draw()
	_expect(entry.is_inside_tree(), "the title opens without the addon")
	await _remove(entry)


func _add_updates() -> StubUpdates:
	var updates := StubUpdates.new()
	updates.name = "CodePush"
	get_tree().root.add_child(updates)
	return updates


func _boot() -> ProductionEntry:
	var entry := PRODUCTION_SCENE.instantiate() as ProductionEntry
	var host := StubHost.new()
	entry.add_child(host)
	entry.set_host_override(host)
	get_tree().root.add_child(entry)
	return entry


func _remove(node: Node) -> void:
	node.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _settle() -> void:
	for frame in SETTLE_FRAMES:
		await get_tree().process_frame


## Headless runs draw nothing, so the signal has to be sent by hand.
func _draw() -> void:
	RenderingServer.frame_post_draw.emit()
	await _settle()


func _expect(passed: bool, name: String) -> void:
	_checked += 1
	if not passed:
		_failed += 1
		printerr("FAILED: ", name)
