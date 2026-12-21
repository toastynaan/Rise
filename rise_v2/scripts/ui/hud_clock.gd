extends Control
## The top-middle of the HUD: the raid clock and the current objective.
##
## Attach to a full-screen Control in the HUD, named "Clock". It reads the
## RunDirector. In a level without one it stays hidden.

var _run: RunDirector
var _clock: Label
var _objective: Label


func _ready() -> void:
	_build()
	visible = false
	_connect.call_deferred()


func _process(_delta: float) -> void:
	if _run == null:
		return
	_objective.text = "Floor %d of %d  ·  %s" % [Ascent.depth, Ascent.get_floor_count(), _run.get_objective_text()]
	match _run.phase:
		RunDirector.Phase.CORE_ROOM:
			_clock.text = UiKit.clock_text(_run.floor_time)
			_clock.modulate = UiKit.MUTED
		RunDirector.Phase.RAID:
			_clock.text = UiKit.clock_text(_run.time_left)
			_clock.modulate = Color.WHITE
			if _run.time_left <= 60.0:
				_clock.modulate = UiKit.GOLD
		_:
			_clock.text = UiKit.clock_text(_run.collapse_left)
			_clock.modulate = UiKit.DANGER


func _connect() -> void:
	_run = RunDirector.find(self)
	visible = _run != null


func _build() -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_TOP_WIDE)
	column.offset_top = 14.0
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_clock = UiKit.label("10:00", 48)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_clock)
	_objective = UiKit.label("", 19, UiKit.MUTED)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_objective)
