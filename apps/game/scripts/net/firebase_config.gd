extends RefCounted

## Reads the build's network settings from one place.
##
## `firebase.cfg` is a local file injected at build time. It holds the Firebase
## web API key, which cannot be fully hidden in a mobile binary, and where game
## analytics go. Analytics need their own server with a daily limit
## (`services/analytics`), never Firestore directly: its rules check a shape but
## cannot stop a flood. `ingestion_hardened` says that server was checked live.
## `ingest_key` is what that server asks for; a build without it does not collect.
## This class never puts a key in logs or analytics events.

const PROJECT_ID: String = "moonlitbeacon-778ee"
const KEY_PATH: String = "res://firebase.cfg"


static func read() -> Dictionary:
	var result: Dictionary = {
		"web_api_key": "",
		"analytics_enabled": false,
		"analytics_ingestion_hardened": false,
		"analytics_allow_debug": false,
		"analytics_ingest_url": "",
		"analytics_ingest_key": "",
	}
	var config: ConfigFile = ConfigFile.new()
	if config.load(KEY_PATH) != OK:
		return result

	var key: Variant = config.get_value("firebase", "web_api_key", "")
	if typeof(key) == TYPE_STRING:
		result["web_api_key"] = str(key).strip_edges()
	var analytics_enabled: Variant = config.get_value(
		"analytics", "enabled", false)
	if typeof(analytics_enabled) == TYPE_BOOL:
		result["analytics_enabled"] = bool(analytics_enabled)
	var ingestion_hardened: Variant = config.get_value(
		"analytics", "ingestion_hardened", false)
	if typeof(ingestion_hardened) == TYPE_BOOL:
		result["analytics_ingestion_hardened"] = bool(ingestion_hardened)
	var allow_debug: Variant = config.get_value(
		"analytics", "allow_debug", false)
	if typeof(allow_debug) == TYPE_BOOL:
		result["analytics_allow_debug"] = bool(allow_debug)
	var ingest_url: Variant = config.get_value("analytics", "ingest_url", "")
	if typeof(ingest_url) == TYPE_STRING:
		result["analytics_ingest_url"] = str(ingest_url).strip_edges()
	var ingest_key: Variant = config.get_value("analytics", "ingest_key", "")
	if typeof(ingest_key) == TYPE_STRING:
		result["analytics_ingest_key"] = str(ingest_key).strip_edges()
	return result


static func configured_for_analytics(config: Dictionary = {}) -> bool:
	var resolved: Dictionary = read() if config.is_empty() else config
	return bool(resolved.get("analytics_enabled", false)) \
		and bool(resolved.get("analytics_ingestion_hardened", false)) \
		and is_ingest_url(str(resolved.get("analytics_ingest_url", ""))) \
		and is_ingest_key(str(resolved.get("analytics_ingest_key", "")))


## Only what fits in a header line as it is.
static func is_ingest_key(key: String) -> bool:
	return RegEx.create_from_string("^[A-Za-z0-9_-]{32,64}$").search(key) != null


## Only an encrypted address. A debug build may also talk to a server running on
## the same machine, which is how the two sides are tried together.
static func is_ingest_url(url: String) -> bool:
	var pattern: RegEx = RegEx.create_from_string(
		"^https://[a-z0-9][a-z0-9.-]*(/[A-Za-z0-9._-]+)+$")
	if pattern.search(url) != null:
		return true
	return OS.is_debug_build() and RegEx.create_from_string(
		"^http://127\\.0\\.0\\.1:[0-9]+(/[A-Za-z0-9._-]+)+$").search(url) != null
