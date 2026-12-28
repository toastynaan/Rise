class_name RuinColumn
extends BreakableWall
## An old column. Hit hard enough, it falls the way it was hit, crushes who
## stands there, breaks what it lands on, and comes apart.

const _PULL: float = 7.0
const _FIRST_PUSH: float = 0.9
const _CRUSH_SHARE: float = 0.7
const _HALF_WIDTH: float = 1.6
## Strong enough for the next column, for ruins and for a boulder.
const _LAND_FORCE: float = 14.0

@export var find: int = 3

var _visual: MeshInstance3D
var _way: Vector3 = Vector3.FORWARD
var _angle: float = 0.02
var _speed: float = _FIRST_PUSH


func _ready() -> void:
	super()
	set_process(false)


func _build_chunk_meshes() -> void:
	_visual = MeshInstance3D.new()
	_visual.mesh = RuinShapes.make_column(size)
	_visual.material_override = ForestLook.get_ruin()
	add_child(_visual)
	var luck: int = roundi(global_position.x + global_position.z)
	if luck % 3 != 0:
		Ivy.hang_on_column(_visual, size, luck)
	_visual.set_instance_shader_parameter("chunk_offset", global_position.posmod(16.0))


## It does not burst where it stands. It falls first.
func _throw_pieces(origin: Vector3, _force: float) -> void:
	var push: Vector3 = (global_position - origin).slide(Vector3.UP)
	if push.length() > 0.01:
		_way = push.normalized()
	_visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_process(true)


func _process(delta: float) -> void:
	_speed += _PULL * sin(_angle) * delta
	_angle += _speed * delta
	_visual.global_basis = Basis(Vector3.UP.cross(_way), minf(_angle, PI * 0.5)) * global_basis
	if _angle >= PI * 0.5:
		set_process(false)
		_land()


func _land() -> void:
	_visual.visible = false
	var end: Vector3 = global_position + _way * size.y
	Crush.line(self, global_position + _way * 0.8, end, _HALF_WIDTH, _CRUSH_SHARE, &"ruin_column")
	for step in 3:
		var place: Vector3 = global_position + _way * size.y * (0.25 + 0.3 * step)
		RockPieces.throw(self, place + Vector3.UP * 0.7, size.x * 0.7, 3)
		ForestRemains.scatter(self, place, 2.4, 4)
		DustClouds.puff(self, place, 1.3, Color(0.74, 0.66, 0.52))
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"impact")
	Destruction.blast(get_tree(), end - _way + Vector3.UP, 1.4, _LAND_FORCE)
	var orbs: XpOrbs = get_tree().get_first_node_in_group(XpOrbs.GROUP) as XpOrbs
	if orbs != null:
		orbs.add_burst(end, find, 2)
