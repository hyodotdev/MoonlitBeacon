class_name NightVeil
extends CanvasLayer
## The picture of the loading screen, held over the moment one scene goes and the next one comes.
##
## The first frames of an arena are not fit to be seen: its camera has not found the hero yet and
## its shaders are still being made. The veil hangs on the root, so it outlives the scene that put
## it up, waits until the new scene has been drawn a few times, and then fades.

const PICTURE: Texture2D = preload("res://assets/custom/ui/boot_splash.png")
const NODE_NAME: StringName = &"NightVeil"
## Frames of the new scene that stay behind the picture.
const HIDDEN_FRAMES: int = 6
const FADE_SECONDS: float = 0.45
## If no other scene comes, the old one is given back after this long.
const GIVE_UP_SECONDS: float = 6.0

var _sheet: TextureRect = null
var _old_scene: Node = null
var _drawn: int = 0
var _waited: float = 0.0


static func cover(tree: SceneTree) -> NightVeil:
	var hanging := tree.root.get_node_or_null(NodePath(NODE_NAME)) as NightVeil
	if hanging != null and not hanging.is_queued_for_deletion():
		return hanging
	var veil := NightVeil.new()
	veil.name = NODE_NAME
	veil._old_scene = tree.current_scene
	tree.root.add_child(veil)
	return veil


## The same picture on a plain sheet, for a screen that has its own way to come and go.
static func sheet() -> TextureRect:
	var one := TextureRect.new()
	one.texture = PICTURE
	one.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	one.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	one.set_anchors_preset(Control.PRESET_FULL_RECT)
	one.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return one


func _init() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_sheet = sheet()
	add_child(_sheet)


func _process(delta: float) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null or scene == _old_scene:
		_waited += delta
		if _waited < GIVE_UP_SECONDS:
			return
	_drawn += 1
	if _drawn <= HIDDEN_FRAMES:
		return
	# A long first frame must not swallow the whole fade.
	_sheet.modulate.a -= minf(delta, 0.05) / FADE_SECONDS
	if _sheet.modulate.a <= 0.0:
		queue_free()
