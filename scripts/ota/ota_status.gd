extends CanvasLayer
## Test app only: shows which update runs and what the last check found.
## ota.mjs adds this autoload to its staged copy; the store build never has it.

const FONT := "res://assets/third_party/fonts/NotoSansCJKsc-Regular.otf"
## Put this file in the app's data to have it fight by itself after the title.
const FIGHT_FILE := "user://ota-fight"
const ARENA := "res://scenes/gameplay/arena.tscn"
const RESULTS := {
	"up-to-date": "최신입니다",
	"update-installed": "받았습니다. 앱을 완전히 껐다 켜세요",
	"embedded-revert-installed": "되돌립니다. 앱을 완전히 껐다 켜세요",
}

var _label := Label.new()


func _ready() -> void:
	layer = 128
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_override("font", load(FONT))
	_label.add_theme_font_size_override("font_size", 11)
	_label.add_theme_constant_override("outline_size", 4)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(_label)
	CodePush.synced.connect(_on_synced)
	_show("업데이트 확인 중")


func _on_synced(result: Dictionary) -> void:
	_show(RESULTS.get(result.status, "확인 실패: %s" % result.failure))
	await RenderingServer.frame_post_draw
	if DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_png("user://ota.png")
	print("[ota] tap text: %s" % tr("TAP_TO_START"))
	if FileAccess.file_exists(FIGHT_FILE):
		_fight()


## Goes straight into a night. The hero strikes on its own once a spirit is near.
func _fight() -> void:
	get_tree().change_scene_to_file(ARENA)
	await get_tree().create_timer(25.0).timeout
	print("[ota] still running after 25 s of fighting")


func _show(status: String) -> void:
	var running: String = CodePush.get_running_release_label()
	var failed := " · 직전 업데이트는 되돌렸습니다" if not CodePush.get_failed_install().is_empty() else ""
	_label.text = "시험 앱 · %s · %s%s" % ["처음 설치한 그대로" if running == "" else "적용됨: " + running, status, failed]
	print(_label.text.insert(0, "[ota] "))
