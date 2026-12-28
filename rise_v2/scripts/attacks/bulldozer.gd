class_name Bulldozer
extends Node3D
## A pane of force that sweeps light enemies ahead of it and crushes them
## all against the first wall. With no wall in reach it throws them on.
##
## Made in code by ForceBolt: set the values below, add it to the level
## and put it where the first body stands.

const _SPEED: float = 17.0
const _MAX_DISTANCE: float = 24.0
const _MAX_BODIES: int = 16
const _SWEEP_RADIUS: float = 1.7
## Bodies ride in rows of this many, two rows high.
const _ROW: int = 4
const _ROW_GAP: float = 0.7
const _PANE_SIZE: Vector3 = Vector3(3.6, 2.6, 1.0)
const _DUST_GAP: float = 0.18
const _MAX_SPLATS: int = 8

var direction: Vector3 = Vector3.FORWARD
## Dealt to every body at the wall. Built by the ability.
var crush_hit: HitInfo

var _carried: Array[int] = []
## Heavy enemies already shoved aside, by serial.
var _shoved: Dictionary = {}
var _dust_wait: float = 0.0
var _travelled: float = 0.0
var _horde: HordeSim


func _ready() -> void:
	_horde = HordeSim.find(self)
	var shield: SphereMesh = SphereMesh.new()
	shield.radius = 1.0
	shield.height = 2.0
	var pane: MeshInstance3D = ForceLook.make_visual(shield, ForceLook.air(0.06, 0.9))
	pane.scale = _PANE_SIZE * 0.5
	pane.position = Vector3.UP * 1.1
	add_child(pane)
	var trail: MeshInstance3D = ShotTrail.make(Schools.School.FORCE, 1.1, 5.0)
	trail.position.y = 0.9
	add_child(trail)
	rotation.y = atan2(-direction.x, -direction.z)
	Sfx.play(&"grasp")


func _physics_process(delta: float) -> void:
	if _horde == null:
		queue_free()
		return
	global_position += direction * _SPEED * delta
	global_position.y = _horde.nav.height_at(global_position)
	_travelled += _SPEED * delta
	_sweep()
	_carry()
	_dust_wait -= delta
	if _dust_wait <= 0.0:
		_dust_wait = _DUST_GAP
		DustClouds.puff(self, global_position + Vector3.UP * 0.2, 0.8)
	if not _horde.nav.is_walkable_at(global_position + direction * 1.2) or _meets_boss():
		_crush()
	elif _travelled >= _MAX_DISTANCE:
		_let_go()


func _sweep() -> void:
	var agents: HordeAgents = _horde.agents
	var front: Vector3 = global_position + direction
	for serial in _horde.bodies.force.pick_light(front, _SWEEP_RADIUS, _MAX_BODIES - _carried.size()):
		_carried.append(serial)
	for index in _horde.query_circle(front, _SWEEP_RADIUS):
		if _horde.is_agent_heavy(index) and not _shoved.has(agents.serials[index]):
			_shoved[agents.serials[index]] = true
			_horde.damage_agent(index, crush_hit, direction)
			_horde.bodies.put_down(index)


func _carry() -> void:
	var side: Vector3 = direction.cross(Vector3.UP)
	for n in _carried.size():
		var index: int = _horde.agents.find(_carried[n])
		if index == -1:
			continue
		@warning_ignore("integer_division")
		var row: int = n / _ROW
		var slot: Vector3 = global_position + direction * (0.6 + (row / 2) * 0.6)
		slot += side * (n % _ROW - (_ROW - 1) * 0.5) * _ROW_GAP + Vector3.UP * (0.3 + (row % 2) * 0.9)
		_horde.bodies.carry(index, slot, _SPEED * 1.8)


func _meets_boss() -> bool:
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position + direction) <= enemy.radius + 1.0:
			enemy.take_hit(crush_hit, direction)
			return true
	return false


func _crush() -> void:
	var gore: DeathDirector = DeathDirector.find(self)
	var splats: int = 0
	for serial in _carried:
		var index: int = _horde.agents.find(serial)
		if index == -1:
			continue
		if gore != null and splats < _MAX_SPLATS:
			splats += 1
			gore.show_wall_hit(_horde.get_agent_position(index), -direction * 3.0)
		_horde.damage_agent(index, crush_hit, -direction)
		if _horde.get_agent_health(index) > 0.0:
			_horde.bodies.toss(index, -direction * randf_range(2.0, 5.0) + Vector3.UP * 4.0)
	ForceFx.burst(self, global_position + direction, 3.0)
	GameEvents.camera_shake_requested.emit(0.5)
	Sfx.play(&"impact")
	queue_free()


func _let_go() -> void:
	for serial in _carried:
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_horde.bodies.toss(index, direction * _SPEED + Vector3.UP * randf_range(3.0, 6.0), crush_hit.damage * 0.5, crush_hit.source)
	queue_free()
