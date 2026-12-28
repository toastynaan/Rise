class_name EnemyLob
extends MeshInstance3D
## Something thrown high that lands where a mark lies on the ground. Visual
## only: the HazardCircle under it does the harm.
##
## Made in code with EnemyLob.throw(). It frees itself when it lands.

const _HEIGHT: float = 4.5
const _SPIN: Vector3 = Vector3(7.0, 4.0, 2.0)

var _from: Vector3
var _to: Vector3
var _seconds: float
var _age: float = 0.0


static func throw(level: Node, from: Vector3, to: Vector3, seconds: float, look: StringName, size: float = 0.28) -> void:
	var lob: EnemyLob = EnemyLob.new()
	lob._from = from
	lob._to = to
	lob._seconds = seconds
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = size
	ball.height = size * 2.0
	ball.radial_segments = 6
	ball.rings = 3
	lob.mesh = ball
	lob.material_override = GroundSpikes.get_material(look)
	lob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lob.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(lob)
	lob.global_position = from


func _process(delta: float) -> void:
	_age += delta * EnemyAttacks.tempo
	var share: float = _age / _seconds
	if share >= 1.0:
		queue_free()
		return
	global_position = _from.lerp(_to, share) + Vector3.UP * _HEIGHT * 4.0 * share * (1.0 - share)
	rotation += _SPIN * delta
