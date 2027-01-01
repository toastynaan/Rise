class_name AstralHangingStone
extends Node3D
## A great stone that floats over the ground. Hit it, or anything under it,
## and it lets go: it crushes who stands below and bursts. It never hurts the
## player, so its mark on the ground is gold.
##
## Its origin is on the ground, below the stone. Call drop() to let it go.

signal landed

## Weaker blasts leave it in the air.
const _FORCE: float = 7.0
const _LOOSE: float = 0.45
const _SHARE: float = 0.9
const _LAND_FORCE: float = 20.0

var size: float = 5.0
var height: float = 8.0
var mesh: Mesh
var material: Material
var find: int = 4

var is_loose: bool = false

var _stone: MeshInstance3D
var _wait: float = 0.0
var _fall: float = 0.0
var _turn: float = 0.0
var _luck: float = 0.0


func _ready() -> void:
	add_to_group(BreakableWall.WALL_GROUP)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if mesh == null:
		mesh = AstralShapes.get_floater()
	if material == null:
		material = AstralLook.get_marble(1.0)
	_luck = position.x * 1.7 + position.z
	_turn = 0.10 * signf(sin(_luck))
	_stone = MeshInstance3D.new()
	_stone.mesh = mesh
	_stone.material_override = material
	_stone.scale = Vector3.ONE * size
	_stone.rotation.y = _luck
	_stone.position.y = height
	add_child(_stone)


func _process(delta: float) -> void:
	if is_loose:
		_step_fall(delta)
		return
	_stone.rotate_y(_turn * delta * RuleShifts.world_pace)
	_stone.position.y = height + 0.35 * sin(Time.get_ticks_msec() * 0.0007 + _luck)


## Called by Destruction.blast(). Whoever hits the ground below it hits it too.
func try_break(origin: Vector3, radius: float, force: float) -> bool:
	if is_loose or force < _FORCE:
		return false
	var gap: Vector3 = origin - global_position
	if Vector2(gap.x, gap.z).length() > radius + size * 0.42 or gap.y < -3.0 or gap.y > height + size:
		return false
	drop()
	return true


func drop() -> void:
	if is_loose:
		return
	is_loose = true
	_wait = _LOOSE
	Telegraph.circle(Level.of(self), global_position, size * 0.62, _LOOSE + 0.55, AstralLook.GOLD)
	Sfx.play(&"impact", -8.0)


func _step_fall(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		_stone.rotation.z = 0.06 * sin(_wait * 70.0)
		return
	# Everything falls slowly while gravity is low.
	_fall += MovementFeel.get_feel().gravity * 1.5 * delta
	_stone.position.y -= _fall * delta
	if _stone.position.y <= size * 0.35:
		_land()


func _land() -> void:
	set_process(false)
	_stone.hide()
	var place: Vector3 = global_position
	Crush.line(self, place, place, size * 0.62, _SHARE, &"hanging_stone", {}, 9.0)
	RockPieces.throw(self, place + Vector3.UP * size * 0.3, size * 0.32, 9, Vector3.ZERO, material)
	ForestRemains.scatter(self, place, size * 1.3, 9)
	DustClouds.puff(self, place + Vector3.UP * 0.6, 2.4, AstralLook.DUST)
	BlastRing.spawn(Level.of(self), place, size * 0.9, AstralLook.GOLD)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"blast", -6.0)
	Destruction.blast(get_tree(), place + Vector3.UP * 0.8, size * 0.55, _LAND_FORCE)
	var orbs: XpOrbs = get_tree().get_first_node_in_group(XpOrbs.GROUP) as XpOrbs
	if orbs != null:
		orbs.add_burst(place, find, 3)
	landed.emit()
	queue_free()
