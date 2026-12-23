class_name ShockwaveRing
extends Node3D
## A ring of force that spreads across the floor from a boss's slam. It
## hurts the player once if it reaches them on the ground. Jumping over it
## avoids it. It hurts every summon it crosses.
##
## Made in code with ShockwaveRing.spawn(). It frees itself at full size.

const _COLOR: Color = Color(1.0, 0.35, 0.2, 0.75)
## How tall the ring is drawn, in meters. A jump clears it.
const _WALL_HEIGHT: float = 0.6
## How thick the dangerous band is, in meters.
const _BAND: float = 0.9
## Feet higher than this above the ring are clear of it.
const _CLEAR_HEIGHT: float = 0.7

## The boss whose slam it is.
var striker: BigEnemy

var _speed: float = 13.0
var _max_radius: float = 26.0
var _damage: float = 20.0
var _radius: float = 1.0
var _has_hit: bool = false
var _player: PlayerController
var _mesh: MeshInstance3D


static func spawn(level: Node, origin: Vector3, max_radius: float, speed: float, damage: float, boss: BigEnemy = null) -> void:
	var ring: ShockwaveRing = ShockwaveRing.new()
	ring._max_radius = max_radius
	var cell: RiftCell = RiftCell.find_around(level, origin)
	if cell != null:
		ring._max_radius = minf(max_radius, cell.radius)
	ring._speed = speed
	ring._damage = damage
	ring.striker = boss
	level.add_child(ring)
	ring.global_position = origin


func _ready() -> void:
	_player = PlayerController.find(self)
	_build()


func _physics_process(delta: float) -> void:
	delta *= EnemyAttacks.tempo
	var radius_before: float = _radius
	_radius += _speed * delta
	_mesh.scale = Vector3(_radius, 1.0, _radius)
	if _radius >= _max_radius:
		queue_free()
		return
	# Summons cannot jump. Each one is hit as the ring crosses it.
	EnemyAttacks.hurt_army_ring(self, global_position, radius_before, _radius, _damage)
	if _has_hit or _player == null or EnemyAttacks.passes_under:
		return
	var offset: Vector3 = _player.global_position - global_position
	var height: float = offset.y
	offset.y = 0.0
	if absf(offset.length() - _radius) <= _BAND and height < _CLEAR_HEIGHT and height > -1.0:
		_has_hit = true
		EnemyAttacks.strike_player(self, _player, _damage * EnemyAttacks.damage_scale, EnemyAttacks.Style.SLAM)


## The ring is drawn as a low wall of light: an open tube 1 m across that
## is scaled out to the ring's size.
func _build() -> void:
	var tube: CylinderMesh = CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = _WALL_HEIGHT
	tube.radial_segments = 64
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = _COLOR
	tube.material = material
	_mesh = MeshInstance3D.new()
	_mesh.mesh = tube
	_mesh.position = Vector3.UP * _WALL_HEIGHT * 0.5
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
