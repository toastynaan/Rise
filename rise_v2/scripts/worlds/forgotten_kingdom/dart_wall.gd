class_name DartWall
extends StreetTrap
## A wall with three stone faces in it that spit darts across the street. Its
## plate lies in front of it and strikes a strip as wide as the wall. Break
## the wall and the trap is dead.
##
## Its origin is the middle of the plate. The wall stands behind it, at +Z,
## and shoots along -Z.

const _VOLLEYS: int = 3
const _VOLLEY_GAP: float = 0.17
const _HARM: float = 8.0
const _SHARE: float = 0.34
const _FORCE: float = 7.0
const _DARTS: int = 6
const _FLIGHT: float = 0.14

## How far the darts fly, and how far behind the plate the wall stands.
@export var length: float = 13.0
@export var wall_gap: float = 3.4

var wall: KingdomWall

var _darts: Mesh


## Breaks with the trap, so the mason builds it. Call before the trap is added.
static func make_faces(wall_size: Vector3) -> Mesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	for n in 3:
		var x: float = (n - 1) * wall_size.x * 0.31
		blocks.add_box(Vector3(x, 1.75, -wall_size.z * 0.5), Vector3(0.95, 1.05, 0.5))
		blocks.add_box(Vector3(x, 2.40, -wall_size.z * 0.55), Vector3(1.15, 0.28, 0.65))
		blocks.add_box(Vector3(x, 1.42, -wall_size.z * 0.5 - 0.26), Vector3(0.42, 0.36, 0.12))
	return blocks.make()


func _build() -> void:
	var blocks: MeshBlocks = MeshBlocks.new()
	for n in _DARTS:
		var foot: Vector3 = Vector3((n + 0.5) * plate.x / _DARTS - plate.x * 0.5, 0.75 + 0.5 * (n % 2), 0.4 * (n % 3))
		blocks.add_limb(foot, foot + Vector3.FORWARD * 1.3, 0.06, 0.015, 4)
	_darts = blocks.make()
	if wall != null:
		wall.broken.connect(disarm)


func _warn() -> void:
	Telegraph.line(Level.of(self), _get_mouth(), get_way(), length, plate.x, WARNING_SECONDS)


func _strike() -> void:
	for volley in _VOLLEYS:
		if not is_physics_processing():
			return
		_shoot()
		await get_tree().create_timer(_VOLLEY_GAP, false).timeout


func _shoot() -> void:
	var flight: MeshInstance3D = MeshInstance3D.new()
	flight.mesh = _darts
	flight.material_override = KingdomLook.get_bronze()
	flight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flight.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(flight)
	flight.global_position = _get_mouth()
	var tween: Tween = create_tween()
	tween.tween_property(flight, "global_position", _get_mouth() + get_way() * (length - 1.0), _FLIGHT)
	tween.tween_callback(flight.queue_free)
	Sfx.play(&"arrow")
	hit_strip(_get_mouth(), get_way(), length, plate.x * 0.5, _SHARE, _HARM, _FORCE)


func _get_mouth() -> Vector3:
	return global_position - get_way() * (wall_gap - 0.6)
