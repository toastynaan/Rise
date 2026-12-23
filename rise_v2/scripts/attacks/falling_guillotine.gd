class_name FallingGuillotine
extends Node3D
## One blade of the Guillotine ability. It gathers over an enemy, follows
## it, drops, and melts back into blood on the floor.
##
## Made in code: set the values below, add it to the level, then call
## draw_from() with the places its blood comes from. It frees itself.

signal fell(way: Vector3)

enum State { GATHERING, FALLING, STUCK }

const _GATHER_TIME: float = 0.7
const _FALL_TIME: float = 0.12
const _STUCK_TIME: float = 0.3
const _MELT_TIME: float = 0.35
const _HEIGHT: float = 3.3
## The blade rises this much further just before it drops.
const _RAISE: float = 0.7
const _HALF_REACH: float = 0.95
const _MOST_STREAMS: int = 16
const _FOLLOW: float = 9.0
const _SPILL_STEP: float = 0.9

var player: PlayerController
var prey: Prey
var hit: HitInfo
var width: float = 3.0

var _state: State = State.GATHERING
var _time: float = 0.0
var _ground: Vector3 = Vector3.ZERO
## Away from the player. The blade lies across it.
var _way: Vector3 = Vector3.FORWARD
var _blade: Node3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ground = prey.get_place()
	_turn()
	_blade = CrimsonShapes.make_guillotine(width, clampf(width * 0.42, 1.5, 3.0))
	_blade.scale = Vector3.ONE * 0.05
	add_child(_blade)
	_blade.create_tween().tween_property(_blade, "scale", Vector3.ONE, _GATHER_TIME * 0.85).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	global_position = _ground + Vector3.UP * _HEIGHT
	Sfx.play(&"well", -6.0)


## Shows blood streaming up from these places.
func draw_from(places: PackedVector3Array) -> void:
	for n in mini(places.size(), _MOST_STREAMS):
		var from: Vector3 = places[n * places.size() / mini(places.size(), _MOST_STREAMS)]
		BloodFx.draw_in(self, from + Vector3.UP * 0.1, self, 0.24, n * 0.012)


func _physics_process(delta: float) -> void:
	_time += delta
	match _state:
		State.GATHERING:
			if prey.is_alive():
				_ground = _ground.lerp(prey.get_place(), 1.0 - exp(-_FOLLOW * delta))
			_turn()
			var raise: float = smoothstep(_GATHER_TIME * 0.6, _GATHER_TIME, _time) * _RAISE
			global_position = _ground + Vector3.UP * (_HEIGHT + raise)
			if _time >= _GATHER_TIME:
				_enter(State.FALLING)
				if prey.is_alive():
					_ground = prey.get_place()
				fell.emit(_way)
				Sfx.play(&"slash")
		State.FALLING:
			var share: float = minf(_time / _FALL_TIME, 1.0)
			global_position = _ground + Vector3.UP * (_HEIGHT + _RAISE) * (1.0 - share * share)
			if share >= 1.0:
				_land()
		State.STUCK:
			if _time >= _STUCK_TIME:
				_melt()


func _enter(state: State) -> void:
	_state = state
	_time = 0.0


func _turn() -> void:
	var way: Vector3 = (_ground - player.global_position).slide(Vector3.UP)
	if way.length_squared() > 0.01:
		_way = way.normalized()
	basis = Basis.looking_at(_way)


func _land() -> void:
	_enter(State.STUCK)
	var side: Vector3 = _way.cross(Vector3.UP)
	var from: Vector3 = _ground - side * width * 0.5
	var to: Vector3 = _ground + side * width * 0.5
	Hits.strip(self, from, to, _HALF_REACH, hit, _way)
	for n in ceili(width / 3.0):
		var place: Vector3 = from.lerp(to, (n + 0.5) / ceilf(width / 3.0))
		DustClouds.puff(self, place + Vector3.UP * 0.2, 0.9)
		BloodFx.spray(self, place + Vector3.UP * 0.3, Vector3.UP, 1.5)
	SlashFlash.along(Level.of(self), _ground + Vector3.UP * 0.1, side, width * 1.3, 0.16)
	BloodFx.burst(self, _ground, width * 0.5)
	GameEvents.camera_shake_requested.emit(remap(width, 3.0, 9.0, 0.3, 0.6))
	Sfx.play(&"judgement", -4.0)
	Sfx.play(&"impact")


func _melt() -> void:
	set_physics_process(false)
	var side: Vector3 = _way.cross(Vector3.UP)
	var steps: int = ceili(width / _SPILL_STEP)
	for n in steps:
		SpilledBlood.of(self).spill(_ground + side * width * ((n + 0.5) / steps - 0.5), 0.0)
	var tween: Tween = create_tween()
	tween.tween_property(_blade, "scale", Vector3(1.0, 0.02, 1.0), _MELT_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(queue_free)
