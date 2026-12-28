class_name FallingTree
extends Node3D
## One tree on its way down. It tips over, slams into the floor, crushes the
## swarm under it and pushes the next tree over. After a while its crown sinks
## and its log stays.
##
##   FallingTree.start(node, place, way, TreeShapes.Kind.BROAD)
##
## It never hurts the player. `finished` comes when it is gone.

signal finished

## How hard it tips. Higher is faster.
const _PULL: float = 5.2
const _FIRST_PUSH: float = 0.55
## The share of an enemy's full health it takes. See Crush.
const _CRUSH_SHARE: float = 0.4
const _HALF_WIDTH: float = 1.5
const _LIES_FOR: float = 5.0
const _SINKS_FOR: float = 1.6
## The most trees that fell each other in a row.
const _MOST_IN_ROW: int = 4
## The angle at which it hits the next tree, and how far beside it that one
## may stand.
const _HITS_AT: float = 0.8
const _HIT_WIDTH: float = 1.7

var _way: Vector3 = Vector3.FORWARD
var _size: float = 1.0
var _start: Basis = Basis.IDENTITY
var _angle: float = 0.02
var _speed: float = _FIRST_PUSH
var _lying: float = -1.0
## The angle at which it meets the ground. More than a right angle where the
## ground falls away.
var _last_angle: float = PI * 0.5
## 1 for a tree that was felled, 2 for the one it pushed over, and so on.
var _row: int = 1
var _kind: TreeShapes.Kind = TreeShapes.Kind.BROAD
var _has_pushed: bool = false
var _trunk: MeshInstance3D
var _crown: MeshInstance3D


static func start(source: Node, place: Transform3D, way: Vector3, kind: TreeShapes.Kind, row: int = 1) -> FallingTree:
	var tree: FallingTree = FallingTree.new()
	tree._way = way.slide(Vector3.UP).normalized()
	if tree._way == Vector3.ZERO:
		tree._way = Vector3.FORWARD
	tree._row = row
	tree._kind = kind
	tree._size = place.basis.get_scale().y
	tree._start = place.basis
	tree.transform = place
	Level.of(source).add_child(tree)
	return tree


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_trunk = _add_part(TreeShapes.make_wood(_kind), ForestLook.get_bark())
	_crown = _add_part(TreeShapes.make_crown(_kind), ForestLook.get_leaves(true))
	Sfx.play(&"cleave", -8.0)
	_find_last_angle()


func _process(delta: float) -> void:
	if _lying >= 0.0:
		_lie(delta)
		return
	_speed += _PULL * sin(_angle) * delta
	_angle += _speed * delta
	if _angle > _HITS_AT and not _has_pushed:
		_has_pushed = true
		_push_next()
	if _angle >= _last_angle:
		_angle = _last_angle
		_lying = 0.0
		_land()
	basis = Basis(Vector3.UP.cross(_way), _angle) * _start


func _find_last_angle() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	var length: float = TreeShapes.HEIGHT * _size * 0.8
	var rise: float = horde.nav.height_at(global_position + _way * length) - global_position.y
	_last_angle = PI * 0.5 - clampf(atan(rise / length), -0.6, 0.6)


func _lie(delta: float) -> void:
	_lying += delta
	if _lying > _LIES_FOR:
		if _trunk.visible:
			_trunk.visible = false
			ForestRemains.lay_log(self, global_transform)
		_crown.global_position.y -= delta * 1.1
	if _lying > _LIES_FOR + _SINKS_FOR:
		finished.emit()
		queue_free()


func _land() -> void:
	var length: float = TreeShapes.HEIGHT * _size
	for step in 3:
		var place: Vector3 = global_position + basis.y.normalized() * length * (0.3 + 0.32 * step)
		DustClouds.puff(self, place, 1.8, Color(0.62, 0.56, 0.40))
	LeafPuff.burst(self, global_position + basis.y.normalized() * length * 0.7, 3.0)
	GameEvents.camera_shake_requested.emit(0.22)
	Sfx.play(&"impact", -3.0)
	_crush(length)


func _crush(length: float) -> void:
	Crush.line(self, global_position + _way, global_position + basis.y.normalized() * length, _HALF_WIDTH, _CRUSH_SHARE, &"falling_tree")


## The first tree it hits on its way down goes over too.
func _push_next() -> void:
	var trees: ForestTrees = ForestTrees.find(self)
	if trees == null or _row >= _MOST_IN_ROW:
		return
	var length: float = TreeShapes.HEIGHT * _size * 0.85
	var next: int = -1
	var nearest: float = length
	for index in trees.get_near(global_position + _way * length * 0.5, length * 0.5 + _HIT_WIDTH):
		var gap: Vector3 = (trees.get_foot(index) - global_position).slide(Vector3.UP)
		var along: float = gap.dot(_way)
		if along > 1.0 and along < nearest and (gap - _way * along).length() < _HIT_WIDTH:
			nearest = along
			next = index
	if next != -1:
		trees.fell(next, _way, _row + 1)


func _add_part(mesh: ArrayMesh, material: Material) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	add_child(part)
	return part
