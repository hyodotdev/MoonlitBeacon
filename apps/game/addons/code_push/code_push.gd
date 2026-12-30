extends Node
## Over-the-air updates for Godot games. Keep it the FIRST autoload.
##
## An update is a package that holds a resource pack (.pck). It is downloaded and
## verified while the game runs, and mounted over res:// when the game next starts.
## "PROTOCOL.md" below is the delivery contract of the server, Codemagic Patch:
## https://github.com/codemagic-ci-cd/codemagic-patch/blob/3585ba1a1c6767ff9e015203174c134d324bc743/PROTOCOL.md

## Emitted when a sync() ends, with the result it returned.
signal synced(result: Dictionary)

const Payload := preload("payload.gd")

const ROOT := "user://code-push"
const STATE_PATH := ROOT + "/state/state.json"
const DEVICE_ID_PATH := ROOT + "/state/device_id"
const BUILD_RECORD_PATH := "res://CodePushBuild.json"
const MAX_MANIFEST_BYTES := 1024 * 1024
const MAX_BUNDLE_BYTES := 1024 * 1024 * 1024
const DOWNLOAD_CHUNK_BYTES := 512 * 1024

## Read before a pack is mounted, so an update cannot change them for this launch.
var _deployment_key: String = _setting("code_push/deployment_key", "")
var _download_base_url: String = _setting("code_push/download_base_url", "").trim_suffix("/")
var _public_key: String = _setting("code_push/public_key", "")
var _max_launch_attempts: int = maxi(1, _setting("code_push/max_launch_attempts", 2))
var _binary_version: String = _setting("application/config/version", "")
## Unix milliseconds of the store build, or 0 when unknown.
var _build_time_ms := _read_build_time()

## Package hash of the update this launch runs, or "" for the game as shipped.
var _running := ""
var _syncing := false
## How long a request may go without receiving anything. Godot itself waits forever.
var _silence_limit_ms := 30_000


# Autoloads are created in order, and _init() runs before the next one is loaded.
# A script that is already loaded keeps its old code, so mount the pack here.
func _init() -> void:
	# In the editor and in runs from it, the project files are the ones to use. A build without a
	# key has no updates, not even one that an earlier build left behind.
	if OS.has_feature("editor") or _deployment_key == "":
		return
	_boot()


## With feature overrides, so iOS and Android can have their own deployment keys.
static func _setting(name: String, default: Variant) -> Variant:
	return ProjectSettings.get_setting_with_override(name) if ProjectSettings.has_setting(name) else default


func _boot() -> void:
	var state := _read_state()
	if _is_from_another_build(state.pending) or _is_from_another_build(state.current):
		# The app was replaced, or a package lost its record: start over from what the app ships with.
		state = _empty_state()
		_write_state(state)
		_remove_unused_packages(state)
		return
	_settle_unconfirmed_launch(state)

	var pending: String = state.pending
	if pending != "":
		# Charge the launch before the pack runs: it may crash the process.
		state.pending_start_count = state.pending_start_count + 1 if state.pending_started == pending else 1
		state.pending_started = pending
		if _write_state(state) and _mount(pending):
			_running = pending
			return
		_fail_pending(state, "mount_failed")

	var current: String = state.current
	if current != "" and _mount(current):
		_running = current


## Rolls back a pending package that used up its launches without a confirmation.
func _settle_unconfirmed_launch(state: Dictionary) -> void:
	if state.pending == "" or state.pending_started != state.pending:
		return
	if state.pending_start_count >= _max_launch_attempts:
		_fail_pending(state, "crash_rollback")


func _fail_pending(state: Dictionary, reason: String) -> void:
	push_warning("Code Push: %s for package %s" % [reason, state.pending])
	state.failed_install = { "package_hash": state.pending, "reason": reason }
	_clear_pending(state)
	_write_state(state)


## A package runs only on the binary version it was released for, and not on a
## binary that was built after the release. Without its record nobody can tell.
func _is_from_another_build(package_hash: String) -> bool:
	if package_hash == "":
		return false
	var metadata := _read_json("%s/update.json" % _package_dir(package_hash))
	var released_at: Variant = metadata.get("released_at_ms")
	return (
		metadata.get("package_hash") != package_hash
		or metadata.get("binary_version") != _binary_version
		or (_is_number(released_at) and _is_older_than_binary(int(released_at)))
	)


## PROTOCOL.md, "Releases Older Than the Binary". An unknown time is never older.
func _is_older_than_binary(released_at_ms: int) -> bool:
	return released_at_ms > 0 and _build_time_ms > 0 and released_at_ms < _build_time_ms


func _read_build_time() -> int:
	var value: Variant = _read_json(BUILD_RECORD_PATH).get("buildTime")
	return maxi(0, int(value)) if _is_number(value) else 0


func _mount(package_hash: String) -> bool:
	var contents := "%s/contents" % _package_dir(package_hash)
	var mounted := false
	for file in DirAccess.get_files_at(contents):
		if file.get_extension() != "pck":
			continue
		if not ProjectSettings.load_resource_pack("%s/%s" % [contents, file]):
			return false
		mounted = true
	if mounted:
		_reload_translations()
	return mounted


## Godot loads the project's translations before the first autoload, so swap them
## for the ones in the pack. The list itself is a project setting and stays as shipped.
func _reload_translations() -> void:
	var paths: PackedStringArray = ProjectSettings.get_setting("internationalization/locale/translations", PackedStringArray())
	for path in paths:
		var shipped := load(path) as Translation # Cached: the instance the server holds.
		if shipped != null:
			TranslationServer.remove_translation(shipped)
		var updated := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as Translation
		if updated != null:
			updated.take_over_path(path)
			TranslationServer.add_translation(updated)


## Package hash of the update this launch runs, or "" for the game as shipped.
func get_running_package_hash() -> String:
	return _running


## Release label of that update, or "" for the game as shipped.
func get_running_release_label() -> String:
	return _read_json("%s/update.json" % _package_dir(_running)).get("release_label", "") if _running != "" else ""


## The last package that was rolled back or could not be mounted, or {}.
func get_failed_install() -> Dictionary:
	return _read_state().failed_install


## Call this once the game has started correctly. Without the call, an update is
## rolled back after `code_push/max_launch_attempts` launches (default 2).
func notify_app_ready() -> void:
	var state := _read_state()
	if _running == "" or state.pending != _running or state.pending_started != _running:
		return
	state.current = _running
	_clear_pending(state)
	if _write_state(state):
		_remove_unused_packages(state)


## Checks for an update and prepares it for the next launch.
## Returns { "status": String, "failure": String }. The status is "up-to-date",
## "update-installed", "embedded-revert-installed", "in-progress" or "error".
func sync() -> Dictionary:
	# The editor shares user:// with a desktop build, and never runs an update.
	if OS.has_feature("editor"):
		return _result("up-to-date")
	if _syncing:
		return _result("in-progress")
	_syncing = true
	var result := await _sync()
	_syncing = false
	synced.emit(result)
	return result


func _sync() -> Dictionary:
	if _deployment_key == "" or _download_base_url == "" or _binary_version == "":
		return _result("error", "deployment_key, download_base_url and application/config/version are required")

	var fetched := await _fetch_manifest()
	if fetched.has("failure"):
		return _result("error", fetched.failure)
	var manifest: Dictionary = fetched.manifest
	if manifest.is_empty():
		return _result("up-to-date")

	var state := _read_state()
	if manifest.target_package_hash == null or _is_older_than_binary(Payload.parse_time_ms(manifest.get("released_at"))):
		return _revert_to_embedded(state)

	var target := _select_target(manifest)
	if target.is_empty():
		return _result("up-to-date")
	if _is_older_than_binary(target.released_at_ms):
		return _revert_to_embedded(state)
	var package_hash: String = target.package_hash
	if package_hash == _running:
		return _keep_running(state)
	if package_hash == state.pending:
		return _result("up-to-date")
	if state.failed_install.get("package_hash") == package_hash:
		return _result("up-to-date")

	if _public_key != "" and not Payload.verify_signature(target.signature, package_hash, _public_key):
		return _result("error", "signature verification failed")

	var failure := await _download(target)
	if failure != "":
		return _result("error", failure)

	state = _read_state()
	state.pending = package_hash
	state.pending_started = ""
	state.pending_start_count = 0
	return _result("update-installed") if _write_state(state) else _result("error", "state write failed")


func _revert_to_embedded(state: Dictionary) -> Dictionary:
	if state.current == "" and state.pending == "":
		return _result("up-to-date")
	state.current = ""
	_clear_pending(state)
	return _result("embedded-revert-installed") if _write_state(state) else _result("error", "state write failed")


## The running package is the target again: drop what was staged to replace it.
func _keep_running(state: Dictionary) -> Dictionary:
	if state.pending == _running or (state.pending == "" and state.current == _running):
		return _result("up-to-date")
	_clear_pending(state)
	if state.current != _running:
		state.pending = _running
	return _result("up-to-date") if _write_state(state) else _result("error", "state write failed")


func _clear_pending(state: Dictionary) -> void:
	state.pending = ""
	state.pending_started = ""
	state.pending_start_count = 0


func _result(status: String, failure := "") -> Dictionary:
	return { "status": status, "failure": failure }


## PROTOCOL.md, "Path Rule": the running package's manifest, then the fallback.
func _fetch_manifest() -> Dictionary:
	var base := "%s/%s/%s" % [_download_base_url, _deployment_key.uri_encode(), _binary_version.uri_encode()]
	var urls := [base + "/manifest.json"]
	if _running != "":
		urls.push_front("%s/%s/manifest.json" % [base, _running])
	for url: String in urls:
		var response := await _request(url, MAX_MANIFEST_BYTES)
		if response.code == 404:
			continue
		if response.code < 200 or response.code > 299:
			return { "failure": "manifest request failed (result %d, status %d)" % [response.result, response.code] }
		var manifest: Variant = JSON.parse_string(response.body.get_string_from_utf8())
		if not _is_valid_manifest(manifest):
			return { "failure": "invalid manifest" }
		return { "manifest": manifest }
	return { "manifest": {} }


func _is_valid_manifest(manifest: Variant) -> bool:
	if not manifest is Dictionary or not manifest.has("target_package_hash"):
		return false
	if manifest.target_package_hash == null:
		return true
	if not _is_valid_release(manifest, "target_package_hash"):
		return false
	var previous: Variant = manifest.get("previous_package_info")
	return previous == null or (previous is Dictionary and _is_valid_release(previous, "package_hash"))


func _is_valid_release(release: Dictionary, hash_key: String) -> bool:
	return (
		Payload.is_package_hash(release.get(hash_key))
		and release.get("release_label") is String
		and release.get("full_bundle_url") is String
		and _is_number(release.get("full_bundle_size"))
		and release.full_bundle_size > 0
		and (release.get("rollout_percentage") == null or _is_number(release.rollout_percentage))
		and (release.get("signature") == null or release.signature is String)
	)


func _is_number(value: Variant) -> bool:
	return value is float or value is int


## The latest release, or the one before it for a device outside the rollout.
func _select_target(manifest: Dictionary) -> Dictionary:
	var percentage: Variant = manifest.get("rollout_percentage")
	if percentage == null or Payload.rollout_bucket(_device_id(), manifest.release_label) < percentage:
		return _target(manifest, manifest.target_package_hash)
	var previous: Variant = manifest.get("previous_package_info")
	return {} if previous == null else _target(previous, previous.package_hash)


func _target(release: Dictionary, package_hash: String) -> Dictionary:
	var signature: Variant = release.get("signature")
	return {
		"package_hash": package_hash,
		"release_label": release.release_label,
		"url": release.full_bundle_url,
		"size": int(release.full_bundle_size),
		"released_at_ms": Payload.parse_time_ms(release.get("released_at")),
		"signature": "" if signature == null else signature,
	}


## Downloads, verifies and unpacks a package. Returns "" or what went wrong.
func _download(target: Dictionary) -> String:
	var response := await _request(target.url, target.size)
	if response.code < 200 or response.code > 299:
		return "bundle request failed (result %d, status %d)" % [response.result, response.code]
	# Hashing a large pack takes long enough to drop frames, so leave the main thread.
	var thread := Thread.new()
	if thread.start(_unpack.bind(target, response.body)) != OK:
		return "could not start the unpack thread"
	while thread.is_alive():
		await get_tree().process_frame
	return thread.wait_to_finish()


## Runs on a worker thread. Returns "" or what went wrong.
func _unpack(target: Dictionary, bundle: PackedByteArray) -> String:
	var archive := Payload.decompress_zstd(bundle, MAX_BUNDLE_BYTES)
	if archive.is_empty():
		return "bundle is not a valid zstd frame"
	var tar := Payload.read_tar(archive)
	if tar.has("error"):
		return "bundle archive rejected: %s" % tar.error
	if Payload.package_hash(tar.files) != target.package_hash:
		return "package hash mismatch"
	return _store(target, tar.files)


## Writes to a temporary directory first, so a partial package is never used.
func _store(target: Dictionary, files: Dictionary) -> String:
	var staging := "%s/tmp/%s" % [ROOT, target.package_hash]
	_remove_tree(staging)
	for path: String in files:
		var destination := "%s/contents/%s" % [staging, path]
		DirAccess.make_dir_recursive_absolute(destination.get_base_dir())
		if not _write_bytes(destination, files[path]):
			return "could not write the package"
	var metadata := {
		"package_hash": target.package_hash,
		"release_label": target.release_label,
		"binary_version": _binary_version,
	}
	if target.released_at_ms > 0:
		metadata["released_at_ms"] = target.released_at_ms
	if not _write_bytes("%s/update.json" % staging, JSON.stringify(metadata).to_utf8_buffer()):
		return "could not write the package"
	var destination := _package_dir(target.package_hash)
	_remove_tree(destination)
	DirAccess.make_dir_recursive_absolute(destination.get_base_dir())
	if DirAccess.rename_absolute(staging, destination) != OK:
		return "could not store the package"
	return ""


func _request(url: String, max_bytes: int) -> Dictionary:
	var request := HTTPRequest.new()
	request.body_size_limit = max_bytes
	# Not on a thread: cancelling a silent request would then block the game until the server answers.
	# So it reads once per frame, also while the game is paused, and needs a larger chunk to be fast.
	request.process_mode = Node.PROCESS_MODE_ALWAYS
	request.download_chunk_size = DOWNLOAD_CHUNK_BYTES
	add_child(request)
	var response := { "result": HTTPRequest.RESULT_REQUEST_FAILED, "code": 0, "body": PackedByteArray(), "done": false }
	request.request_completed.connect(
		func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
			response.result = result
			response.code = code if result == HTTPRequest.RESULT_SUCCESS else 0
			response.body = body
			response.done = true
	)
	if request.request(url) == OK:
		await _wait_for(request, response)
	request.queue_free()
	return response


## Returns when the request is done, or cancels it when the server has gone silent. A slow
## download goes on for as long as something arrives.
func _wait_for(request: HTTPRequest, response: Dictionary) -> void:
	var received := 0
	var silence_ms := 0
	var last_tick := Time.get_ticks_msec()
	while not response.done:
		await get_tree().process_frame
		var tick := Time.get_ticks_msec()
		# The time the app spent suspended is one long frame, and not the server's silence.
		silence_ms += mini(tick - last_tick, 1000)
		last_tick = tick
		if request.get_downloaded_bytes() != received:
			received = request.get_downloaded_bytes()
			silence_ms = 0
		elif silence_ms > _silence_limit_ms and not response.done:
			request.cancel_request()
			response.result = HTTPRequest.RESULT_TIMEOUT
			return


func _device_id() -> String:
	var id := FileAccess.get_file_as_string(DEVICE_ID_PATH) if FileAccess.file_exists(DEVICE_ID_PATH) else ""
	if id == "":
		id = Crypto.new().generate_random_bytes(16).hex_encode()
		_write_bytes(DEVICE_ID_PATH, id.to_utf8_buffer())
	return id


func _package_dir(package_hash: String) -> String:
	return "%s/packages/%s" % [ROOT, package_hash]


func _remove_unused_packages(state: Dictionary) -> void:
	for package_hash in DirAccess.get_directories_at(ROOT + "/packages"):
		if not package_hash in [state.current, state.pending, _running]:
			_remove_tree(_package_dir(package_hash))


func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for directory in DirAccess.get_directories_at(path):
		_remove_tree("%s/%s" % [path, directory])
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute("%s/%s" % [path, file])
	DirAccess.remove_absolute(path)


func _empty_state() -> Dictionary:
	return { "current": "", "pending": "", "pending_started": "", "pending_start_count": 0, "failed_install": {} }


func _read_state() -> Dictionary:
	var stored := _read_json(STATE_PATH)
	var state := _empty_state()
	for key: String in ["current", "pending", "pending_started"]:
		var value: Variant = stored.get(key)
		state[key] = value if Payload.is_package_hash(value) else ""
	var count: Variant = stored.get("pending_start_count")
	state.pending_start_count = maxi(0, int(count)) if _is_number(count) else 0
	var failed: Variant = stored.get("failed_install")
	state.failed_install = failed if failed is Dictionary else {}
	return state


## Replaces the whole file, so a crash leaves the old state or the new one.
func _write_state(state: Dictionary) -> bool:
	var temporary := STATE_PATH + ".tmp"
	if not _write_bytes(temporary, JSON.stringify(state).to_utf8_buffer()):
		return false
	return DirAccess.rename_absolute(temporary, STATE_PATH) == OK


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return value if value is Dictionary else {}


func _write_bytes(path: String, bytes: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var stored := file.store_buffer(bytes)
	file.close()
	return stored
