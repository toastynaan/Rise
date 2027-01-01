class_name StuckAxe
extends Node3D
## Frozen Axe: the axe of ice that Cleave leaves stuck in the floor. Enemies
## that touch it are cut and Chilled. At most MOST stand at once. A strike
## beside one renews it.
##
##   StuckAxe.plant(self, place, direction, hit, 3.0)

const MOST: int = 3
const _GROUP: StringName = &"stuck_axes"
const _RADIUS: float = 1.1
const _SAME_PLACE: float = 1.6
const _BEAT: float = 0.15
const _REST: float = 1.0
const _FALL_TIME: float = 0.09
const _MELT_TIME: float = 0.3
const _HAFT_LENGTH: float = 1.7

var _hit: HitInfo
var _time_left: float = 3.0
var _age: float = 0.0
var _beat: float = 0.0
var _direction: Vector3
var _cuts: CutOnce = CutOnce.new()


static func plant(source: Node, place: Vector3, direction: Vector3, hit: HitInfo, seconds: float) -> void:
	var standing: Array[Node] = source.get_tree().get_nodes_in_group(_GROUP)
	for node in standing:
		var axe: StuckAxe = node as StuckAxe
		if axe.global_position.distance_to(place) < _SAME_PLACE and axe._time_left > 0.0:
			axe._time_left = seconds
			return
	if standing.size() >= MOST:
		(standing[0] as StuckAxe)._time_left = 0.0
		standing[0].remove_from_group(_GROUP)
	var made: StuckAxe = StuckAxe.new()
	made._hit = hit
	made._time_left = seconds
	made._direction = direction
	Level.of(source).add_child(made)
	var horde: HordeSim = HordeSim.find(source)
	if horde.nav.is_walkable_at(place):
		place.y = horde.nav.height_at(place)
	made.look_at_from_position(place, place + direction)


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cuts.again_after = _REST
	_build()
	_lean()
	FrostFx.chips(self, global_position + Vector3.UP * 0.2)


func _physics_process(delta: float) -> void:
	_age += delta
	_time_left -= delta
	_lean()
	if _time_left <= -_MELT_TIME:
		queue_free()
		return
	_beat -= delta
	if _beat > 0.0 or _time_left <= 0.0 or _age < _FALL_TIME:
		return
	_beat = _BEAT
	_cuts.strip(self, global_position, global_position + _direction * 0.4, _RADIUS, _hit, _direction)


## It chops down, stands leaning back, and melts into the floor.
func _lean() -> void:
	var fallen: float = clampf(_age / _FALL_TIME, 0.0, 1.0)
	var melt: float = clampf(1.0 + _time_left / _MELT_TIME, 0.02, 1.0)
	var axe: Node3D = get_child(0) as Node3D
	axe.rotation.x = lerpf(1.3, 0.35, fallen)
	axe.scale = Vector3.ONE * melt


## The haft leans toward the player. Its blade is in the floor, ahead.
func _build() -> void:
	var axe: Node3D = Node3D.new()
	add_child(axe)
	var material: ShaderMaterial = FrostLook.ice_single(2.2)
	var haft: MeshInstance3D = MeshInstance3D.new()
	var rod: CylinderMesh = CylinderMesh.new()
	rod.top_radius = 0.05
	rod.bottom_radius = 0.07
	rod.height = _HAFT_LENGTH
	rod.radial_segments = 6
	haft.mesh = rod
	haft.position = Vector3(0.0, 0.25 + _HAFT_LENGTH * 0.5, 0.0)
	# Two blades side by side make a wide head, edge down and forward.
	var head: MeshInstance3D = MeshInstance3D.new()
	var wedge: PrismMesh = PrismMesh.new()
	wedge.size = Vector3(1.25, 0.8, 0.16)
	head.mesh = wedge
	head.rotation = Vector3(0.0, PI * 0.5, 0.0)
	head.rotate_object_local(Vector3.BACK, PI)
	head.position = Vector3(0.0, 0.3, -0.1)
	for part: MeshInstance3D in [haft, head]:
		part.material_override = material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		axe.add_child(part)
