class_name BansheeRun
extends Node3D
## One Banshee: she runs from soul to soul, nearest first, and screams at
## each. Everything in reach of a scream is hurt, Shocked and Marked. A
## scream is a side effect: it charges the crowd and discharges nobody.
##
## Made by the ability: set the values, add it to the level, place it.

const _SPEED: float = 17.0
const _SCREAM_TIME: float = 0.24
const _END_TIME: float = 0.35
const _LONGEST: float = 9.0
const _MARK_TIME: float = 6.0
const _TRAIL_TICKS: int = 3
const _HAIR: int = 5

var follows_souls: bool = true
var stops_left: int = 8
var reach: float = 16.0
var radius: float = 3.0
var hit: HitInfo
## Counted for tests.
var scream_count: int = 0

var _soul: StandingSoul
var _foe: Foe
var _visited: Dictionary = {}
var _pause: float = 0.0
var _age: float = 0.0
var _end: float = -1.0
var _yaw: float = 0.0
var _last: Vector3
var _body: Node3D
var _look: ShaderMaterial
var _hair: Array[MeshInstance3D] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_last = global_position
	_build()


func _physics_process(delta: float) -> void:
	_age += delta
	if _end >= 0.0:
		_end += delta
		if _end >= _END_TIME:
			queue_free()
		return
	_pause -= delta
	if _pause > 0.0:
		return
	if _soul == null and _foe == null and (stops_left <= 0 or _age > _LONGEST or not _choose()):
		_end = 0.0
		return
	_run(delta)


## The next stop. False when there is none.
func _choose() -> bool:
	if follows_souls:
		var souls: StandingSouls = SpiritStormRule.get_souls(self)
		if souls != null:
			_soul = souls.nearest(global_position, reach, _visited)
		if _soul != null:
			_visited[_soul.id] = true
		return _soul != null
	_foe = LightningTargets.nearest(self, global_position, reach, _visited)
	if _foe != null:
		_visited[_foe.get_key()] = true
	return _foe != null


func _run(delta: float) -> void:
	var goal: Vector3 = _soul.place if _soul != null else _foe.get_position()
	var way: Vector3 = RiftSpots.flat(goal - global_position)
	if way.length() > 0.1:
		_yaw = atan2(-way.x, -way.z)
	global_position = global_position.move_toward(goal, _SPEED * delta)
	if Engine.get_physics_frames() % _TRAIL_TICKS == 0:
		LightningBolts.draw(self, _last + Vector3.UP * 0.9, global_position + Vector3.UP * 1.2, 0.34, 0.3, 0.6, StandingSouls.TINT)
		_last = global_position
	if global_position.distance_to(goal) < 0.35:
		_scream()


func _scream() -> void:
	scream_count += 1
	stops_left -= 1
	_pause = _SCREAM_TIME
	if _soul != null:
		_soul.glow = 1.0
	_soul = null
	_foe = null
	var marks: MarkRules = MarkRules.find(self)
	# Marked first, so that whoever the scream kills leaves a soul too.
	for foe in LightningTargets.around(self, global_position, radius):
		marks.mark_foe(foe, _MARK_TIME)
		foe.strike(hit, RiftSpots.flat(foe.get_position() - global_position).normalized())
	SoulFx.ring(self, global_position, radius)
	LightningFx.burst(self, global_position, radius * 0.8)
	LightningFx.flash(self, global_position, radius + 3.0, 0.7)
	Sfx.play(&"bolt", -6.0)


## A ghost with a long torn dress and hair that streams behind her.
func _build() -> void:
	_body = Node3D.new()
	add_child(_body)
	_look = SoulLook.ghost_material(true)
	_look.set_shader_parameter("deep", Color(0.3, 0.72, 0.95))
	_look.set_shader_parameter("pale", Color(1.0, 1.0, 0.86))
	_look.set_shader_parameter("body", 0.42)
	_look.set_shader_parameter("outline", 1.0)
	_look.set_shader_parameter("fray", Vector2(-0.4, 0.1))
	_look.set_shader_parameter("near_fade", Vector2(1.0, 2.6))
	_body.add_child(SoulLook.show(MannequinMesh.build(MannequinSpec.UPPER_PARTS), _look))
	var dress: MeshInstance3D = SoulLook.show(SoulLook.lathe(PackedVector2Array([Vector2(0.16, -0.62), Vector2(0.24, -0.36), Vector2(0.3, 0.0), Vector2(0.44, 0.4), Vector2(0.62, 0.72)]), 14), _look)
	dress.rotation.x = PI * 0.5
	dress.position.y = 0.72
	_body.add_child(dress)
	for n in _HAIR:
		var strand: MeshInstance3D = SoulLook.show(SoulLook.wisp(), _look)
		strand.position = Vector3((n - 2) * 0.07, 1.82 - absf(n - 2) * 0.05, 0.12)
		_hair.append(strand)
		_body.add_child(strand)


func _process(_delta: float) -> void:
	var screams: float = clampf(_pause / _SCREAM_TIME, 0.0, 1.0)
	var shown: float = minf(_age / 0.15, 1.0)
	if _end >= 0.0:
		shown = 1.0 - _end / _END_TIME
	_look.set_shader_parameter("single_strength", shown * (1.0 + screams * 0.5))
	_look.set_shader_parameter("single_walk", _age * 16.0)
	_body.rotation = Vector3(-0.3 * (1.0 - screams) + 0.22 * screams, _yaw, 0.0)
	_body.scale = Vector3.ONE * (1.12 + 0.2 * screams)
	for n in _hair.size():
		var wave: float = sin(_age * 14.0 + n * 1.7) * 0.22
		_hair[n].rotation = Vector3(-0.35 + 0.9 * screams + wave, (n - 2) * (0.14 + 0.35 * screams), 0.0)
		_hair[n].scale = Vector3(0.6, 0.6, 1.25)
