extends CanvasLayer
## The way from one floor to the next: the light goes out, the next world is
## loaded behind it, its name stands there for a moment, and the light comes
## back. Registered as the autoload "Descent".
##
##   Descent.go("res://scenes/worlds/hollow_depths.tscn", Ascent.plan)
##
## The end of each floor and the start of the next are built to match: the
## player leaves through a city gate and arrives on its other side.

const _FADE_OUT: float = 0.55
const _FADE_IN: float = 1.1
const _READ_TIME: float = 1.3
## Frames the new world gets to build its shadows and light before it is seen.
const _WARM_UP: int = 12
const _INK: Color = Color(0.016, 0.018, 0.03)

var is_travelling: bool = false

var _shade: ColorRect = ColorRect.new()
var _column: VBoxContainer
var _depth: Label
var _title: Label
var _line: Label


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_shade.color = _INK
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	_column = UiKit.centered_column()
	add_child(_column)
	_depth = _add_line(20, UiKit.MUTED)
	_title = _add_line(58, UiKit.GOLD)
	_column.add_child(UiOrnament.new())
	_line = _add_line(22, UiKit.TEXT)


func go(path: String, plan: FloorPlan) -> void:
	if is_travelling:
		return
	is_travelling = true
	_depth.text = "FLOOR %d" % Ascent.depth
	_title.text = plan.display_name.to_upper()
	_line.text = plan.tagline
	_shade.modulate.a = 0.0
	_column.modulate.a = 0.0
	visible = true
	ResourceLoader.load_threaded_request(path)
	var tween: Tween = create_tween()
	tween.tween_property(_shade, "modulate:a", 1.0, _FADE_OUT)
	tween.tween_property(_column, "modulate:a", 1.0, 0.35)
	await tween.finished
	await get_tree().process_frame
	GamePause.reset()
	get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(path) as PackedScene)
	for n in _WARM_UP:
		await get_tree().process_frame
	await get_tree().create_timer(_READ_TIME).timeout
	tween = create_tween()
	tween.tween_property(_column, "modulate:a", 0.0, 0.4)
	tween.parallel().tween_property(_shade, "modulate:a", 0.0, _FADE_IN)
	await tween.finished
	visible = false
	is_travelling = false


func _add_line(size: int, color: Color) -> Label:
	var line: Label = UiKit.label("", size, color)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(line)
	return line
