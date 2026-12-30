@tool
extends EditorPlugin

const AUTOLOAD_NAME := "CodePush"

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = ExportPlugin.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)


func _enable_plugin() -> void:
	add_autoload_singleton(AUTOLOAD_NAME, "res://addons/code_push/code_push.gd")
	push_warning("Code Push: move the CodePush autoload to the top of the list, so it runs before the scripts it updates.")


func _disable_plugin() -> void:
	remove_autoload_singleton(AUTOLOAD_NAME)


## Embeds the build time, so the client can tell releases older than the binary, and
## compiles every script. Godot exports a broken one without a word; loading it prints
## the error, which release.mjs looks for.
class ExportPlugin extends EditorExportPlugin:
	func _get_name() -> String:
		return "CodePush"


	func _export_begin(_features: PackedStringArray, _debug: bool, _path: String, _flags: int) -> void:
		var record := { "buildTime": int(Time.get_unix_time_from_system() * 1000) }
		add_file("res://CodePushBuild.json", JSON.stringify(record).to_utf8_buffer(), false)


	func _export_file(path: String, type: String, _features: PackedStringArray) -> void:
		if type == "GDScript":
			load(path)
