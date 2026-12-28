class_name RuleShifts
extends Node
## The mechanic of the Astral Sanctum: every so often one rule of the world
## changes for a while. The sky turns first, so that everyone can get ready.
##
##   RuleShifts
##   ├── LowGravity    everyone floats, and islands are one jump apart
##   ├── SlowTime      the swarm crawls, the player does not
##   └── StarFall      stars rain on friend and foe
##
## To try one alone, start the game with "-- floor=6 shift=slow_time".
## Made by AstralSanctum. It runs only while the clock runs, and never when the
## floor collapses.

const _FIRST_AFTER: float = 36.0
const _PAUSE_LEAST: float = 40.0
const _PAUSE_MOST: float = 54.0
const _WARNING: float = 3.0
const _FADE: float = 1.6
## How far the sky turns while it only warns.
const _WARNING_SHARE: float = 0.45
const _TRY_AFTER: float = 1.0

## How fast the things turn that this world moves by itself. 1 is normal.
static var world_pace: float = 1.0

enum State { PAUSE, WARNING, ON }

var state: State = State.PAUSE
var rule: RuleShift

var _left: float = _FIRST_AFTER
var _share: float = 0.0
var _wanted_share: float = 0.0
var _only: String = ""
var _bag: Array[Node] = []
var _run: RunDirector
var _map: WorldMap
var _weather: WorldWeather
var _moon: DirectionalLight3D
var _air: WorldEnvironment


func _ready() -> void:
	_add_rule(LowGravity.new(), "LowGravity")
	_add_rule(SlowTime.new(), "SlowTime")
	_add_rule(StarFall.new(), "StarFall")
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("shift="):
			_only = argument.trim_prefix("shift=").to_pascal_case()
			_left = _TRY_AFTER
	_connect.call_deferred()


func _exit_tree() -> void:
	_stop()
	world_pace = 1.0


func _physics_process(delta: float) -> void:
	if _run == null or _run.phase != RunDirector.Phase.RAID:
		return
	_fade(delta)
	_left -= delta
	match state:
		State.PAUSE:
			if _left <= 0.0:
				_warn()
		State.WARNING:
			_say(rule.title + "  ·  The sky turns", 1.0 - _left / _WARNING)
			if _left <= 0.0:
				_begin()
		State.ON:
			rule.step(delta)
			_say("%s  ·  %s" % [rule.title, rule.hint], _left / rule.seconds)
			if _left <= 0.0:
				_finish()


func _add_rule(new_rule: RuleShift, rule_name: String) -> void:
	new_rule.name = rule_name
	add_child(new_rule)


func _connect() -> void:
	_run = RunDirector.find(self)
	_map = WorldMap.find(self)
	var world: Node = get_parent()
	_weather = world.get_node("Weather")
	_moon = world.get_node("Moon")
	_air = world.get_node("WorldEnvironment")
	for child: RuleShift in get_children():
		child.player = PlayerController.find(self)
		child.horde = HordeSim.find(self)
	if _run != null:
		_run.phase_changed.connect(_on_phase_changed)


## The collapse ends every rule at once. It paints the light itself.
func _on_phase_changed(phase: RunDirector.Phase) -> void:
	if phase == RunDirector.Phase.RAID:
		return
	_stop()
	_share = 0.0
	_weather.sky.set_shader_parameter("shift", 0.0)


func _warn() -> void:
	state = State.WARNING
	_left = _WARNING
	rule = _pick()
	_wanted_share = _WARNING_SHARE
	_weather.sky.set_shader_parameter("shift_color", rule.color)
	GameEvents.announced.emit("THE RULES SHIFT  ·  " + rule.title)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"judgement", -4.0)


func _begin() -> void:
	state = State.ON
	_left = rule.seconds
	_wanted_share = 1.0
	rule.begin()
	BlastRing.spawn(Level.of(self), rule.player.global_position, 16.0, rule.color)
	Sfx.play(&"spell")


func _finish() -> void:
	_stop()
	state = State.PAUSE
	_left = randf_range(_PAUSE_LEAST, _PAUSE_MOST)
	if _only != "":
		_left = _TRY_AFTER
	Sfx.play(&"well", -6.0)


func _stop() -> void:
	if state == State.ON:
		rule.end()
	state = State.PAUSE
	_wanted_share = 0.0


## Every rule comes once before one comes again.
func _pick() -> RuleShift:
	if _only != "":
		return get_node(_only) as RuleShift
	if _bag.is_empty():
		_bag = get_children()
		_bag.shuffle()
		if _bag.back() == rule:
			_bag.reverse()
	return _bag.pop_back() as RuleShift


## A line at the bottom of the screen, unless a place needs it.
func _say(text: String, share: float) -> void:
	if _map.get_hint() == "" or _map.get_hint().begins_with(rule.title):
		_map.show_hint(text, share)


func _fade(delta: float) -> void:
	if _share == _wanted_share or rule == null:
		return
	_share = move_toward(_share, _wanted_share, delta / _FADE)
	var mood: WorldMood = _weather.mood
	_weather.sky.set_shader_parameter("shift", _share)
	rule.paint(_weather.sky, _share)
	_moon.light_color = mood.sun_color.lerp(rule.moon_color, _share)
	_air.environment.ambient_light_color = mood.ambient_color.lerp(rule.shade_color, _share)
	_air.environment.fog_light_color = mood.mist_color.lerp(rule.color * 0.5, _share * 0.6)
