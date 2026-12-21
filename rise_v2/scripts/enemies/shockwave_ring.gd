class_name ShockwaveRing
extends Node3D
## A ring of force that spreads across the floor from a boss's slam. It
## hurts the player once if it reaches them on the ground. Jumping over it
## avoids it.
##
## Made in code with ShockwaveRing.spawn(). It frees itself at full size.

const _COLOR: Color = Color(1.0, 0.35, 0.2)
## How thick the dangerous band is, in meters.
const _BAND: float = 0.9
## Feet higher than this above the ring are clear of it.
const _CLEAR_HEIGHT: float = 0.7

var _speed: float = 13.0
var _max_radius: float = 26.0
var _damage: float = 20.0
var _radius: float = 1.0
var _has_hit: bool = false
var _player: PlayerController
var _mesh: MeshInstance3D


static func spawn(level: Node, origin: Vector3, max_radius: float, speed: float, damage: float) -> void:
	var ring: ShockwaveRing = ShockwaveRing.new()
	ring._max_radius = max_radius
	ring._speed = speed
	ring._damage = damage
	level.add_child(ring)
	ring.global_position = origin


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as PlayerController
	_build()


func _physics_process(delta: float) -> void:
	_radius += _speed * delta
	_mesh.scale = Vector3(_radius, 1.0, _radius)
	if _radius >= _max_radius:
		queue_free()
		return
	if _has_hit or _player == null:
		return
	var offset: Vector3 = _player.global_position - global_position
	var height: float = offset.y
	offset.y = 0.0
	if absf(offset.length() - _radius) <= _BAND and height < _CLEAR_HEIGHT and height > -1.0:
		_has_hit = true
		_player.health.take_damage(_damage)


func _build() -> void:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.97
	torus.outer_radius = 1.0
	torus.rings = 64
	torus.ring_segments = 6
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = _COLOR
	torus.material = material
	_mesh = MeshInstance3D.new()
	_mesh.mesh = torus
	_mesh.position = Vector3.UP * 0.25
	# The torus is 0.03 thick at radius 1. Stretch it upward so it reads as
	# a low wall of force at any size.
	_mesh.scale = Vector3(1.0, 1.0, 1.0)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
