class_name BossFall
extends Node3D
## The end of a boss: it stands still, sinks to its knees, and then comes apart
## in all its pieces while the light goes out of it.
##
## BossFall.begin(enemy, rig) takes the body away from the enemy, who can then
## be freed. It frees itself.

const _KNEEL: float = 1.5
const _LIE: float = 5.0
const _GRAVITY: float = 20.0
const _BOUNCE: float = 0.32

var _rig: BossRig
var _blood: Color
var _age: float = 0.0
var _is_apart: bool = false
var _pieces: Array[Node3D] = []
var _speeds: Array[Vector3] = []
var _spins: Array[Vector3] = []


static func begin(enemy: BigEnemy, rig: BossRig) -> void:
	var fall: BossFall = BossFall.new()
	Level.of(enemy).add_child(fall)
	fall.global_position = enemy.global_position
	fall._rig = rig
	fall._blood = rig.look.blood
	rig.walk_speed = 0.0
	rig.reparent(fall)
	rig.pose(&"dead", _KNEEL * 0.8)
	rig.set_glow(5.0, _KNEEL)
	Sfx.play(&"boss_falls")
	HitStop.stop(0.14)
	GameEvents.camera_shake_requested.emit(1.0)


func _process(delta: float) -> void:
	_age += delta
	if not _is_apart:
		if _age >= _KNEEL:
			_come_apart()
		return
	for n in _pieces.size():
		_step(n, delta)
	if _age > _KNEEL + _LIE:
		queue_free()


func _come_apart() -> void:
	_is_apart = true
	var size: float = _rig.scale.x
	var gore: DeathDirector = DeathDirector.find(self)
	for joint: StringName in _rig.joints:
		var piece: MeshInstance3D = _rig.joints[joint] as MeshInstance3D
		if piece == null or not piece.is_visible_in_tree():
			continue
		_pieces.append(piece)
	for piece in _pieces:
		piece.reparent(self)
		var out: Vector3 = (piece.global_position - global_position).slide(Vector3.UP).normalized()
		_speeds.append(out * randf_range(1.5, 4.5) + Vector3.UP * randf_range(2.0, 6.5))
		_spins.append(Vector3(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0), randf_range(-3.0, 3.0)))
		if gore != null and randf() < 0.6:
			gore.bursts.fire(piece.global_position, out + Vector3.UP, size * 0.6, _blood)
			gore.splats.add(global_position + out * randf_range(0.5, 3.5), randf_range(0.8, 1.6) * size, _blood)
	_rig.set_process(false)
	_rig.set_glow(0.0, 2.5)
	GroundSpikes.spawn(Level.of(self), global_position, size * 0.9, &"star", 0.5, 1.6)
	GameEvents.camera_shake_requested.emit(0.9)
	Sfx.play(&"heavy_blow")


func _step(n: int, delta: float) -> void:
	var piece: Node3D = _pieces[n]
	_speeds[n].y -= _GRAVITY * delta
	piece.global_position += _speeds[n] * delta
	piece.rotation += _spins[n] * delta
	if piece.global_position.y < global_position.y + 0.25 and _speeds[n].y < 0.0:
		piece.global_position.y = global_position.y + 0.25
		_speeds[n] = Vector3(_speeds[n].x * 0.5, -_speeds[n].y * _BOUNCE, _speeds[n].z * 0.5)
		_spins[n] *= 0.4
	# At the end they sink into the ground.
	if _age > _KNEEL + _LIE - 1.2:
		piece.global_position.y -= delta * 1.6
