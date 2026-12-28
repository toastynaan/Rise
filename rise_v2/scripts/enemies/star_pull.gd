class_name StarPull
extends Node3D
## A point that draws everything towards it for a moment: the player, their
## step and the swarm. What waits in the middle is up to whoever made it.
##
## Made in code with StarPull.spawn(). It frees itself.

const _PLAYER_SPEED: float = 5.2
const _SWARM_SPEED: float = 9.0
## Closer than this nothing is pulled.
const _CORE: float = 0.9
const _RINGS: float = 0.24

## How hard it pulls the player, as a multiple. A boss sets it.
var strength: float = 1.0

var _radius: float
var _time_left: float
var _color: Color
var _ring_wait: float = 0.0
var _player: PlayerController
var _horde: HordeSim


static func spawn(level: Node, place: Vector3, radius: float, seconds: float, color: Color) -> StarPull:
	var pull: StarPull = StarPull.new()
	pull._radius = radius
	pull._time_left = seconds
	pull._color = color
	level.add_child(pull)
	pull.global_position = place
	return pull


func _ready() -> void:
	_player = PlayerController.find(self)
	_horde = HordeSim.find(self)


func _physics_process(delta: float) -> void:
	_time_left -= delta * EnemyAttacks.tempo
	if _time_left <= 0.0:
		queue_free()
		return
	_ring_wait -= delta
	if _ring_wait <= 0.0:
		_ring_wait = _RINGS
		_show_ring()
	if _horde != null:
		_horde.pull_circle(global_position, _radius, _SWARM_SPEED)
	if _player == null:
		return
	var way: Vector3 = (global_position - _player.global_position).slide(Vector3.UP)
	var gap: float = way.length()
	if gap > _CORE and gap < _radius:
		var share: float = 1.0 - 0.6 * gap / _radius
		(_player.get_node("CrowdPush") as PlayerCrowdPush).pull(way / gap * _PLAYER_SPEED * strength * share)


## A ring that closes in, so that the pull can be seen.
func _show_ring() -> void:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 4
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = Color(_color, 0.0)
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(ring)
	ring.position = Vector3.UP * 0.3
	ring.scale = Vector3(_radius, 0.5, _radius)
	var tween: Tween = ring.create_tween().set_parallel(true)
	tween.tween_property(ring, "scale", Vector3(0.3, 0.5, 0.3), 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(material, "albedo_color:a", 0.5, 0.5)
	tween.chain().tween_callback(ring.queue_free)
