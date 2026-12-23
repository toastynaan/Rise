class_name FlyingSlab
extends Node3D
## A slab of stone that The Bottom Falls Out fires when nobody fell. It hits
## everyone in its way once and breaks on the first wall.
##
##   FlyingSlab.launch(self, from, way, hit)

const _SPEED: float = 26.0
const _RANGE: float = 24.0
const _HALF_WIDTH: float = 1.3
const _WALL_FORCE: float = 26.0

var _way: Vector3
var _hit: HitInfo
var _left: float = _RANGE
var _cuts: CutOnce = CutOnce.new()
var _look: MeshInstance3D
var _horde: HordeSim


static func launch(source: Node, from: Vector3, way: Vector3, hit: HitInfo) -> void:
	var slab: FlyingSlab = FlyingSlab.new()
	slab._way = way
	slab._hit = hit
	hit.throws = true
	hit.lift = 0.5
	hit.impact_damage = hit.damage * 0.3
	Level.of(source).add_child(slab)
	slab.global_position = from


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_look = ForceLook.make_visual(ForceLook.make_slab(1.2), ForceLook.stone())
	_look.rotation.x = PI * 0.5
	add_child(_look)


func _physics_process(delta: float) -> void:
	var from: Vector3 = global_position
	global_position += _way * _SPEED * delta
	_left -= _SPEED * delta
	_look.rotate_object_local(Vector3.UP, 9.0 * delta)
	_cuts.strip(self, from, global_position, _HALF_WIDTH, _hit, _way)
	var is_at_wall: bool = not _horde.nav.is_walkable_at(global_position)
	if is_at_wall:
		Destruction.blast(get_tree(), global_position, 1.8, _WALL_FORCE)
	if is_at_wall or _left <= 0.0:
		ForceFx.burst(self, RiftSpots.on_floor(_horde, from), 2.4)
		DustClouds.puff(self, from, 1.8)
		Sfx.play(&"blast", -6.0)
		queue_free()
