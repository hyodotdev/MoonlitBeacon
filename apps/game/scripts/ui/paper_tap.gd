class_name PaperTap
extends AudioStreamPlayer
## A finger on paper: the sound of every button. One player on the root serves all of them, so a
## button that closes its own panel is still heard to the end.

const TAP: AudioStream = preload("res://assets/custom/audio/sfx/ui_focus.wav")
const NODE_NAME: StringName = &"PaperTap"
const LOUDNESS_DB: float = -10.0


static func play_for(from: Node) -> void:
	# A run without a screen has nobody to hear it, and it may quit before the sound has ended.
	if not from.is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var root: Window = from.get_tree().root
	var player := root.get_node_or_null(NodePath(NODE_NAME)) as PaperTap
	if player == null:
		player = PaperTap.new()
		player.name = NODE_NAME
		player.stream = TAP
		player.volume_db = LOUDNESS_DB
		player.bus = &"Sfx"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		root.add_child(player)
	player.pitch_scale = randf_range(0.92, 1.12)
	player.play()
