extends Control
## Three short lines beside the map: the floor, the raid clock and the kills
## of the whole run.
##
## Attach to a full-screen Control in the HUD, named "Clock". It reads the
## RunDirector. In a level without one it stays hidden.

const _GAP: float = 24.0
## Seconds left at which the clock turns to the danger colour.
const _LAST_MINUTE: float = 60.0

var _run: RunDirector
var _floor: Label
var _clock: Label
var _kills: Label


func _ready() -> void:
	_build()
	visible = false
	_connect.call_deferred()


func _process(_delta: float) -> void:
	if _run == null:
		return
	_floor.text = "Floor %d / %d" % [Ascent.depth, Ascent.get_floor_count()]
	_kills.text = str(Ascent.total_kills + _run.kills)
	match _run.phase:
		RunDirector.Phase.CORE_ROOM:
			_show_time(_run.floor_time, UiKit.MUTED)
		RunDirector.Phase.RAID:
			var color: Color = UiKit.TEXT
			if _run.time_left <= _LAST_MINUTE:
				color = UiKit.DANGER
			_show_time(_run.time_left, color)
		_:
			# It beats once a second.
			_show_time(_run.collapse_left, UiKit.DANGER.lerp(UiKit.TEXT, pow(fposmod(_run.collapse_left, 1.0), 3.0)))


func _show_time(seconds: float, color: Color) -> void:
	_clock.text = UiKit.clock_text(seconds)
	_clock.add_theme_color_override("font_color", color)


func _connect() -> void:
	_run = RunDirector.find(self)
	visible = _run != null


func _build() -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The strip runs on behind the map, which is drawn over it.
	var strip: PanelContainer = UiKit.strip(column)
	strip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	strip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	strip.offset_right = -(HudMap.MARGIN.x + HudMap.RADIUS)
	strip.offset_left = strip.offset_right
	strip.offset_top = HudMap.MARGIN.y + 26.0
	var style: StyleBoxFlat = strip.get_theme_stylebox("panel") as StyleBoxFlat
	style.content_margin_right = HudMap.RADIUS + _GAP
	add_child(strip)
	_floor = UiKit.label("", 20)
	_floor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_floor)
	_clock = _add_row(column, HudIcon.Kind.CLOCK)
	_kills = _add_row(column, HudIcon.Kind.SKULL)


func _add_row(column: VBoxContainer, kind: HudIcon.Kind) -> Label:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	row.add_child(HudIcon.new(kind))
	var text: Label = UiKit.label("", 20)
	row.add_child(text)
	return text
