class_name DepthsHangingStone
extends Node3D
## A stone that hangs from the roof. A blast under it shakes it loose: a circle
## on the ground shows where it will land, and then it comes down, crushes the
## enemies there, and its landing breaks what is near. It never hurts the
## player.
##
## Its origin is on the ground below its tip. With a `root` it hangs from the
## roof of the cavern itself: the root stays when the stone falls.
##
##   DepthsHangingStone.hang(world, at, 9.0, 8.0)
##   DepthsHangingStone.hang(world, at, 11.0, 12.0, 2.2, 50.0)

## Every blast is enough, but not a touch.
const FORCE: float = 5.0
const _WARNING: float = 0.35
const _PULL: float = 32.0
const _SHARE: float = 1.2
const _LAND_FORCE: float = 14.0
const _CIRCLE: Color = Color(0.72, 0.95, 1.0)

## How high its tip is above the ground, how long it is, and how thick.
var tip: float = 9.0
var length: float = 8.0
var width: float = 1.6
## How far the part above it goes on. That part never falls.
var root: float = 0.0

var _is_loose: bool = false
var _is_falling: bool = false
var _speed: float = 0.0
var _stone: MeshInstance3D


static func hang(world: WorldFloor, at: Vector2, wanted_tip: float, wanted_length: float, wanted_width: float = 1.6, wanted_root: float = 0.0) -> DepthsHangingStone:
	var stone: DepthsHangingStone = DepthsHangingStone.new()
	stone.tip = wanted_tip
	stone.length = snappedf(wanted_length, 1.0)
	stone.width = snappedf(wanted_width, 0.2)
	stone.root = wanted_root
	return world.put(world.add(stone, "DepthsHangingStone"), at, at.x) as DepthsHangingStone


func _ready() -> void:
	add_to_group(BreakableWall.WALL_GROUP)
	_stone = MeshInstance3D.new()
	_stone.mesh = CaveShapes.get_spike(posmod(get_index(), 3), width, length)
	_stone.material_override = DepthsLook.get_loose_rock()
	_stone.position.y = tip
	add_child(_stone)
	if root > 0.0:
		_add_root()
	set_physics_process(false)


func _add_root() -> void:
	var stump: MeshInstance3D = MeshInstance3D.new()
	stump.mesh = CaveShapes.get_stump(width, root)
	stump.material_override = DepthsLook.get_giant(false)
	stump.position.y = tip + length - 0.3
	stump.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stump)


## Called by Destruction.blast().
func try_break(origin: Vector3, radius: float, force: float) -> bool:
	if _is_loose or force < FORCE:
		return false
	if (global_position - origin).slide(Vector3.UP).length() > radius + _get_reach() * 0.6 or absf(origin.y - global_position.y) > tip + length:
		return false
	_is_loose = true
	_shake_loose()
	return true


func _shake_loose() -> void:
	var fall: float = sqrt(2.0 * tip / _PULL)
	Telegraph.circle(Level.of(self), global_position, _get_reach(), _WARNING + fall, _CIRCLE)
	DustClouds.puff(self, global_position + Vector3.UP * (tip + length * 0.8), 1.6, Color(0.40, 0.46, 0.52))
	Sfx.play(&"impact")
	var tween: Tween = create_tween()
	for n in 6:
		tween.tween_property(_stone, "rotation", Vector3(randf_range(-0.05, 0.05), 0.0, randf_range(-0.05, 0.05)), _WARNING / 6.0)
	tween.tween_callback(func() -> void:
		_stone.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		set_physics_process(true))


func _physics_process(delta: float) -> void:
	_speed += _PULL * delta
	_stone.position.y -= _speed * delta
	if _stone.position.y <= -0.6:
		set_physics_process(false)
		_land()


func _land() -> void:
	_stone.hide()
	remove_from_group(BreakableWall.WALL_GROUP)
	var here: Vector3 = global_position
	Crush.line(self, here, here + Vector3.FORWARD * 0.1, _get_reach(), _SHARE, &"hanging_stone", {}, 9.0)
	for step in 2:
		RockPieces.throw(self, here + Vector3.UP * (1.0 + step * length * 0.3), width * 0.9, 5)
	ForestRemains.scatter(self, here, width * 3.4, 9)
	DustClouds.puff(self, here + Vector3.UP * 0.8, 2.6, Color(0.46, 0.52, 0.58))
	BlastRing.spawn(Level.of(self), here, _get_reach(), _CIRCLE)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"land_hard")
	Destruction.blast(get_tree(), here + Vector3.UP, _get_reach() * 0.8, _LAND_FORCE)


## How far around its foot it crushes.
func _get_reach() -> float:
	return width * 1.6 + 1.8
