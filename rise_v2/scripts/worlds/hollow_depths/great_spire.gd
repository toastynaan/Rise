class_name GreatSpire
extends BreakableWall
## A stone as tall as a tower that leans over the terraces. When its foot
## breaks, it falls slowly, the way it was hit, and flattens everything along
## its whole length. What it lands on breaks, and crystals under it go up.
##
##   GreatSpire.stand(world, at, 24.0)

const _FORCE: float = 14.0
const _PULL: float = 2.6
const _FIRST_PUSH: float = 0.16
const _HALF_WIDTH: float = 3.4
const _SHARE: float = 1.5
const _LAND_FORCE: float = 22.0
## A blast every this many meters along it.
const _STEP: float = 4.0

var _visual: MeshInstance3D
var _way: Vector3 = Vector3.FORWARD
var _angle: float = 0.03
var _speed: float = _FIRST_PUSH


static func stand(world: WorldFloor, at: Vector2, height: float) -> GreatSpire:
	var spire: GreatSpire = GreatSpire.new()
	spire.size = Vector3(4.2, snappedf(height, 2.0), 4.2)
	spire.break_force = _FORCE
	spire.color = Color(0.36, 0.40, 0.46)
	return world.put(world.add(spire, "GreatSpire"), at) as GreatSpire


func _ready() -> void:
	super()
	set_process(false)


func _build_chunk_meshes() -> void:
	_visual = MeshInstance3D.new()
	_visual.mesh = _get_mesh()
	_visual.material_override = ForestLook.get_cracked_rock()
	add_child(_visual)
	_visual.set_instance_shader_parameter("chunk_offset", global_position.posmod(16.0))


func _get_mesh() -> ArrayMesh:
	var wide: float = size.x * 0.5
	var profile: Array[Vector2] = [
		Vector2(0.05, size.y), Vector2(wide * 0.34, size.y * 0.90), Vector2(wide * 0.62, size.y * 0.62), Vector2(wide * 0.78, size.y * 0.34),
		Vector2(wide * 0.92, size.y * 0.12), Vector2(wide * 1.3, 0.0), Vector2(wide * 1.4, -1.0)]
	return CaveShapes.turn(profile, 8, 0.16, roundi(global_position.x), Vector2(2.4, 1.0))


## It falls before it bursts.
func _throw_pieces(origin: Vector3, _strength: float) -> void:
	var push: Vector3 = (global_position - origin).slide(Vector3.UP)
	if push.length() > 0.01:
		_way = push.normalized()
	_visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	RockPieces.throw(self, global_position + Vector3.UP * 1.5, 2.0, 8)
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"boss_roar")
	set_process(true)


func _process(delta: float) -> void:
	_speed += _PULL * sin(_angle) * delta
	_angle += _speed * delta
	_visual.global_basis = Basis(Vector3.UP.cross(_way), _angle) * global_basis
	if _angle >= _get_rest_angle():
		set_process(false)
		_land()


## It lands sooner on a slope that rises, and later over an edge.
func _get_rest_angle() -> float:
	var tip: Vector3 = global_position + _way * size.y * 0.75
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or horde.nav.ground == null:
		return PI * 0.5
	var fall: float = global_position.y - horde.nav.ground.get_height(tip)
	return clampf(PI * 0.5 + atan2(fall, size.y * 0.75), 1.1, 2.1)


func _land() -> void:
	_visual.hide()
	var flat: Vector3 = Vector3.UP.rotated(Vector3.UP.cross(_way).normalized(), _angle)
	var seen: Dictionary = {}
	var out: float = 1.0
	while out < size.y:
		var place: Vector3 = global_position + flat * out
		Crush.line(self, place, place + _way * _STEP, _HALF_WIDTH, _SHARE, &"great_spire", seen, 12.0)
		var thick: float = lerpf(1.9, 0.6, out / size.y)
		RockPieces.throw(self, place + Vector3.UP * 0.8, thick, 4)
		ForestRemains.scatter(self, place, 5.0, 6)
		DustClouds.puff(self, place + Vector3.UP, 2.6, Color(0.46, 0.52, 0.58))
		Destruction.blast(get_tree(), place + Vector3.UP, 3.0, _LAND_FORCE)
		out += _STEP
	GameEvents.camera_shake_requested.emit(0.8)
	Sfx.play(&"land_hard")
	Sfx.play(&"blast")
	if seen.size() >= 10:
		GameEvents.announced.emit("The spire crushed %d" % seen.size())
