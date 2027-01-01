class_name SpeedBag
extends Node3D
## Speed Bag (Ball Lightning with Galvanic Fist). The ball hangs at arm's
## length in front of the player. Each of their punches knocks it into the
## crowd, and it snaps back. Whoever it passes, both ways, is hurt a little
## and left Shocked. It sets no charge off.
##
## Made by ball_lightning.gd, which sets the values.

const _ARM: float = 1.5
## To the right, so that the player's own body does not hide it.
const _ASIDE: float = 0.8
const _HEIGHT: float = 1.3
const _OUT_SPEED: float = 34.0
const _BACK_SPEED: float = 26.0
const _WIDTH: float = 0.9
## It crosses the line of the punch at this share of its way.
const _CROSS: float = 0.45
const _MOST_STRUCK: int = 8
## With no punch for this long it swings by itself.
const _ALONE: float = 3.0

enum State { HANG, OUT, BACK }

var player: PlayerController
## The hit of one pass. A side effect.
var hit: HitInfo
var distance: float = 5.0
var size: float = 0.5
## Counted for tests.
var knock_count: int = 0

var _state: State = State.HANG
var _way: Vector3 = Vector3.FORWARD
var _gone: float = 0.0
var _idle: float = 0.0
var _struck: Dictionary = {}
var _look: BallLook


func _ready() -> void:
	top_level = true
	_look = BallLook.new()
	add_child(_look)
	var watch: FistWatch = FistWatch.new()
	watch.player = player
	watch.struck.connect(knock)
	add_child(watch)
	global_position = _home()
	reset_physics_interpolation()


## Sends it off, if it hangs or is nearly back.
func knock(way: Vector3) -> void:
	_idle = 0.0
	if _state == State.OUT or global_position.distance_to(_home()) > 1.4:
		return
	knock_count += 1
	_state = State.OUT
	# It hangs to the side, but flies to the line of the punch.
	var chest: Vector3 = Vector3(player.global_position.x, _home().y, player.global_position.z)
	_way = (chest + way * (_ARM + distance * _CROSS) - global_position).normalized()
	_gone = 0.0
	_struck.clear()
	LightningFx.sparks(self, global_position)
	Sfx.play(&"impact", -13.0)


func _physics_process(delta: float) -> void:
	var before: Vector3 = global_position
	match _state:
		State.HANG:
			global_position = before.lerp(_home(), 1.0 - exp(-14.0 * delta))
			_idle += delta
			if _idle >= _ALONE:
				_swing_alone()
			return
		State.OUT:
			_gone += _OUT_SPEED * delta
			global_position = before + _way * _OUT_SPEED * delta
			if _gone >= distance or not HordeSim.find(self).nav.is_walkable_at(global_position):
				_state = State.BACK
				_struck.clear()
		State.BACK:
			global_position = before.move_toward(_home(), _BACK_SPEED * delta)
			if global_position.distance_to(_home()) < 0.1:
				_state = State.HANG
	_pass(before)


func _process(delta: float) -> void:
	_look.show_ball(size, 1.0, delta)


func _pass(before: Vector3) -> void:
	if _struck.size() >= _MOST_STRUCK:
		return
	for foe in LightningTargets.along(self, before, global_position, _WIDTH, _struck):
		foe.strike(hit, _way)
		LightningBolts.draw(self, global_position, foe.get_position() + Vector3.UP, 0.12, 0.12, 0.2)


func _swing_alone() -> void:
	_idle = 0.0
	var foe: Foe = LightningTargets.nearest(self, player.global_position, distance)
	if foe != null:
		var way: Vector3 = RiftSpots.flat(foe.get_position() - player.global_position)
		if way.length_squared() > 0.01:
			knock(way.normalized())


func _home() -> Vector3:
	var facing: Vector3 = player.get_facing_direction()
	return player.global_position + facing * _ARM + facing.cross(Vector3.UP) * _ASIDE + Vector3.UP * _HEIGHT
