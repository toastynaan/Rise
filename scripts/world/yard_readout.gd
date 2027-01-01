class_name YardReadout
extends CanvasLayer
## The numbers of the movement yard, at the bottom right: speed, the best
## speed of the last ten seconds, the last jump and the last piece of tech.
##
## Add to the yard as a CanvasLayer. The labels are built in code.

const _BEST_SECONDS: float = 10.0
const _MARGIN: float = 34.0
const _WIDTH: float = 300.0
## A row of tech ends when the player has only run for this long, in seconds.
const _ROW_ENDS: float = 0.6
const _KEYS: String = "R  top     L  level     T  upgrades"

var _player: PlayerController
var _walk: PlayerWalk
var _jump: JumpMeter = JumpMeter.new()
## The speed in every tick of the last ten seconds. The oldest is replaced.
var _speeds: Array[float] = []
var _next: int = 0
## How many pieces of tech in a row, and how long the player has only run.
var _row: int = 0
var _calm_seconds: float = 0.0

var _speed_text: Label
var _best_text: Label
var _jump_text: Label
var _tech_text: Label


func _ready() -> void:
	_speeds.resize(roundi(_BEST_SECONDS * Engine.physics_ticks_per_second))
	_speeds.fill(0.0)
	_build()
	_connect.call_deferred()


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	_jump.step(_player, delta)
	_speeds[_next] = _player.get_horizontal_speed()
	_next = (_next + 1) % _speeds.size()
	_watch_row(delta)


func _process(_delta: float) -> void:
	if _player == null:
		return
	_speed_text.text = "%.1f m/s" % _player.get_horizontal_speed()
	_best_text.text = "Best in 10 s   %.1f" % _speeds.max()
	_jump_text.text = "Last jump   %.1f m far, %.1f m high" % [_jump.distance, _jump.height]


func _connect() -> void:
	_player = PlayerController.find(self)
	_walk = _player.get_node("Walk") as PlayerWalk
	_player.tech.done.connect(_on_move_done)


func _on_move_done(move: PlayerTech.Move, _place: Vector3, _way: Vector3) -> void:
	_row += 1
	_calm_seconds = 0.0
	_tech_text.text = "%s   %d in a row" % [PlayerTech.NAMES[move], _row]
	_tech_text.add_theme_color_override("font_color", UiKit.COLD)


func _watch_row(delta: float) -> void:
	if not _player.is_on_floor() or _player.get_horizontal_speed() > _walk.run_speed + 0.5:
		_calm_seconds = 0.0
		return
	_calm_seconds += delta
	if _row > 0 and _calm_seconds >= _ROW_ENDS:
		_row = 0
		_tech_text.add_theme_color_override("font_color", UiKit.MUTED)


func _build() -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.custom_minimum_size.x = _WIDTH
	_speed_text = _add_line(column, 34, UiKit.TEXT)
	_best_text = _add_line(column, 18, UiKit.MUTED)
	_jump_text = _add_line(column, 18, UiKit.TEXT)
	_tech_text = _add_line(column, 18, UiKit.MUTED)
	_tech_text.text = "No tech yet"
	_add_line(column, 16, UiKit.MUTED).text = _KEYS
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.INK, UiKit.STRIP)))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -_MARGIN
	panel.offset_bottom = -_MARGIN
	panel.add_child(column)
	add_child(panel)


func _add_line(column: VBoxContainer, size: int, color: Color) -> Label:
	var line: Label = UiKit.label("", size, color)
	column.add_child(line)
	return line
