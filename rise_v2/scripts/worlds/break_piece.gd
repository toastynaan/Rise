class_name BreakPiece
extends BreakableWall
## A piece of a building: a wall, a floor, a roof, a gate. It can have any
## shape. Whole it is one mesh, so hundreds of them cost little. Hit hard
## enough, it bursts into flying chunks.
##
## A piece can rest on others. When one of those breaks, it falls, crushes
## who stands below, and breaks too. So a tower comes down when its foot is
## shot away:
##
##   roof.rest_on(wall)
##
## Usually made by WorldMason. The origin is the middle of the piece's base.

## Seconds between a support breaking and the fall, so that one can see it.
const _LOOSE: float = 0.16
const _PULL: float = 26.0
const _LAND_FORCE: float = 14.0
const _CRUSH_SHARE: float = 0.6
## The most chunks one piece bursts into. All pieces share WallChunk's limit.
const _MOST_CHUNKS: int = 10

## The mesh, standing on its origin inside `size`. Without one it is a box.
var whole_mesh: Mesh
var material: Material
## False for something the player runs through and breaks with a blast only.
var is_solid: bool = true
var dust_color: Color = Color(0.7, 0.66, 0.6)

var _visual: MeshInstance3D
var _is_falling: bool = false
var _fall_speed: float = 0.0
var _ground_y: float = 0.0
var _tilt: Vector3 = Vector3.ZERO


func _ready() -> void:
	super()
	set_physics_process(false)
	if not is_solid:
		_collider.disabled = true


## This piece falls when `support` breaks.
func rest_on(support: BreakableWall) -> void:
	support.broken.connect(_lose_support)


func _build_chunk_meshes() -> void:
	_visual = MeshInstance3D.new()
	_visual.mesh = whole_mesh
	if whole_mesh == null:
		_visual.mesh = WorldMason.get_box(size)
		_visual.position.y = size.y * 0.5
	if material == null:
		material = ForestLook.get_ruin()
	_visual.material_override = material
	add_child(_visual)


func _throw_pieces(origin: Vector3, force: float) -> void:
	_visual.hide()
	var count: Vector3i = _get_chunk_grid()
	var part: Vector3 = size / Vector3(count)
	var box: BoxMesh = BoxMesh.new()
	box.size = part * 0.82
	for x in count.x:
		for y in count.y:
			for z in count.z:
				var mesh: MeshInstance3D = MeshInstance3D.new()
				mesh.mesh = box
				mesh.material_override = material
				add_child(mesh)
				mesh.position = Vector3(x + 0.5 - count.x * 0.5, y + 0.5, z + 0.5 - count.z * 0.5) * part
				WallChunk.launch(mesh, origin, force, chunk_damage)
	ForestRemains.scatter(self, global_position, maxf(size.x, size.z) * 1.2, mini(3 + roundi(size.length()), 9))


func _get_dust_color() -> Color:
	return dust_color


## Chunks about as wide as they are high, and never too many.
func _get_chunk_grid() -> Vector3i:
	var part: float = 1.1
	while true:
		var count: Vector3i = Vector3i((size / part).ceil()).max(Vector3i.ONE)
		if count.x * count.y * count.z <= _MOST_CHUNKS:
			return count
		part *= 1.2
	return Vector3i.ONE


func _lose_support() -> void:
	if _is_broken or _is_falling:
		return
	_is_falling = true
	_ground_y = global_position.y - 30.0
	var horde: HordeSim = HordeSim.find(self)
	if horde != null and horde.nav.ground != null:
		_ground_y = horde.nav.ground.get_height(global_position)
	_tilt = Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5))
	await get_tree().create_timer(_LOOSE * randf_range(0.6, 1.6), false).timeout
	if is_inside_tree() and not _is_broken:
		_collider.set_deferred("disabled", true)
		_visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		set_physics_process(true)


func _physics_process(delta: float) -> void:
	_fall_speed += _PULL * delta
	global_position.y -= _fall_speed * delta
	rotation += _tilt * delta
	if global_position.y > _ground_y:
		return
	set_physics_process(false)
	global_position.y = _ground_y
	if _fall_speed > 3.0:
		var side: Vector3 = global_basis.x.slide(Vector3.UP).normalized() * size.x * 0.5
		Crush.line(self, global_position - side, global_position + side, size.z * 0.5 + 1.0, _CRUSH_SHARE, &"falling_ruin")
	_break_apart(global_position + Vector3.DOWN, 4.0 + _fall_speed * 0.4)
	Destruction.blast(get_tree(), global_position + Vector3.UP, 1.2, _LAND_FORCE)
