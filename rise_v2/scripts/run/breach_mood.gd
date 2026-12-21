extends WorldEnvironment
## Turns the floor's light red and shakes the camera while the core is
## breaking.
##
## Attach to the floor's WorldEnvironment node.

@export var breach_ambient: Color = Color(0.75, 0.16, 0.12)
## Seconds between tremors.
@export var tremor_interval: float = 2.5

var _is_breaching: bool = false
var _tremor_left: float = 0.0


func _ready() -> void:
	_connect.call_deferred()


func _process(delta: float) -> void:
	if not _is_breaching:
		return
	_tremor_left -= delta
	if _tremor_left <= 0.0:
		_tremor_left = tremor_interval
		GameEvents.camera_shake_requested.emit(0.45)


func _connect() -> void:
	var run: RunDirector = RunDirector.find(self)
	if run != null:
		run.phase_changed.connect(_on_phase_changed)


func _on_phase_changed(phase: RunDirector.Phase) -> void:
	if phase != RunDirector.Phase.BREACH:
		return
	_is_breaching = true
	# Change a copy, so the saved environment file is never edited.
	environment = environment.duplicate()
	var tween: Tween = create_tween()
	tween.tween_property(environment, "ambient_light_color", breach_ambient, 1.5)
