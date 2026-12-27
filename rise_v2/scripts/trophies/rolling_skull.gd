class_name RollingSkull
extends Node3D
## The giant skull of the Bowling Skull. It rolls straight through the crowd,
## throws everyone aside, and bursts at a wall or at the end of its way.
##
## Made in code by bowling_skull.gd: set the values, add it to the level,
## then call roll().

const _SPEED: float = 13.0
const _RANGE: float = 26.0
const _BONE: Color = Color(0.86, 0.81, 0.68)
const _HOLLOW: Color = Color(0.05, 0.03, 0.03)

var hit: HitInfo
var radius: float = 1.4
## Deals its damage. See TrophyPower.strike().
var power: TrophyPower

var _direction: Vector3 = Vector3.FORWARD
var _travelled: float = 0.0
var _struck: CutOnce = CutOnce.new()
var _horde: HordeSim
var _skull: Node3D


func roll(from: Vector3, target: Vector3) -> void:
	_horde = HordeSim.find(self)
	var way: Vector3 = target - from
	way.y = 0.0
	if way.length() > 0.1:
		_direction = way.normalized()
	_build()
	global_position = from + _direction * 1.5 + Vector3.UP * radius
	reset_physics_interpolation()
	Sfx.play(&"impact", -6.0)


func _physics_process(delta: float) -> void:
	var from: Vector3 = global_position
	var to: Vector3 = from + _direction * _SPEED * delta
	if _travelled >= _RANGE or not _horde.nav.is_walkable_at(to):
		_burst()
		return
	to.y = _horde.nav.height_at(to) + radius
	global_position = to
	_travelled += _SPEED * delta
	_skull.rotate(_direction.cross(Vector3.DOWN).normalized(), _SPEED / radius * delta)
	power.strike(func() -> void: _struck.strip(self, from, to, radius, hit, _direction))


func _burst() -> void:
	power.strike(func() -> void: Hits.circle(self, global_position, radius * 1.8, hit))
	Destruction.blast(get_tree(), global_position, radius * 2.0, 20.0)
	DustClouds.puff(self, global_position, radius, _BONE)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"impact")
	queue_free()


func _build() -> void:
	_skull = Node3D.new()
	add_child(_skull)
	_add_ball(Vector3.ZERO, Vector3(0.9, 0.9, 1.0), _BONE)
	_add_ball(Vector3(0.0, -0.62, -0.5), Vector3(0.55, 0.4, 0.5), _BONE)
	for side: float in [-1.0, 1.0]:
		_add_ball(Vector3(0.36 * side, 0.05, -0.82), Vector3(0.24, 0.28, 0.2), _HOLLOW)


## One ball of the skull. Places and sizes are shares of its radius.
func _add_ball(place: Vector3, size: Vector3, color: Color) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	var ball: SphereMesh = SphereMesh.new()
	ball.radial_segments = 16
	ball.rings = 8
	ball.radius = 1.0
	ball.height = 2.0
	ball.material = material
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = ball
	visual.position = place * radius
	visual.scale = size * radius
	_skull.add_child(visual)
