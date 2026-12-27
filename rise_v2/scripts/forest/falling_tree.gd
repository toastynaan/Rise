class_name FallingTree
extends Node3D
## One tree on its way down. It tips over, slams into the floor, crushes the
## swarm under it, lies there a while and sinks.
##
##   FallingTree.start(node, place, way)
##
## It never hurts the player. `finished` comes when it is gone.

signal finished

## How hard it tips. Higher is faster.
const _PULL: float = 5.2
const _FIRST_PUSH: float = 0.55
## What it does to what it lands on: this share of an enemy's full health,
## or this much, whichever is more.
const _CRUSH_SHARE: float = 0.4
const _CRUSH_LEAST: float = 60.0
const _BOSS_DAMAGE: float = 120.0
const _HALF_WIDTH: float = 1.5
const _LIES_FOR: float = 5.0
const _SINKS_FOR: float = 1.6

var _way: Vector3 = Vector3.FORWARD
var _size: float = 1.0
var _start: Basis = Basis.IDENTITY
var _angle: float = 0.02
var _speed: float = _FIRST_PUSH
var _lying: float = -1.0
## The angle at which it meets the ground. More than a right angle where the
## ground falls away.
var _last_angle: float = PI * 0.5


static func start(source: Node, place: Transform3D, way: Vector3) -> FallingTree:
	var tree: FallingTree = FallingTree.new()
	tree._way = way.slide(Vector3.UP).normalized()
	if tree._way == Vector3.ZERO:
		tree._way = Vector3.FORWARD
	tree._size = place.basis.get_scale().y
	tree._start = place.basis
	tree.transform = place
	Level.of(source).add_child(tree)
	return tree


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_add_part(TreeShapes.make_trunk(), ForestLook.get_bark())
	_add_part(TreeShapes.make_crown(), ForestLook.get_leaves())
	Sfx.play(&"cleave", -8.0)
	_find_last_angle()


func _process(delta: float) -> void:
	if _lying >= 0.0:
		_lie(delta)
		return
	_speed += _PULL * sin(_angle) * delta
	_angle += _speed * delta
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
		position.y -= delta * 1.1
	if _lying > _LIES_FOR + _SINKS_FOR:
		finished.emit()
		queue_free()


func _land() -> void:
	var length: float = TreeShapes.HEIGHT * _size
	for step in 3:
		var place: Vector3 = global_position + basis.y.normalized() * length * (0.3 + 0.32 * step)
		DustClouds.puff(self, place, 1.8, Color(0.16, 0.2, 0.14))
	GameEvents.camera_shake_requested.emit(0.22)
	Sfx.play(&"impact", -3.0)
	_crush(length)


func _crush(length: float) -> void:
	var middle: Vector3 = global_position + _way * length * 0.5
	var horde: HordeSim = HordeSim.find(self)
	for index in horde.query_circle(middle, length * 0.5 + _HALF_WIDTH):
		if not _is_under(horde.get_agent_position(index), length):
			continue
		horde.damage_agent(index, _make_hit(maxf(horde.agents.max_healths[index] * _CRUSH_SHARE, _CRUSH_LEAST)), _way)
	for enemy in Hits.get_big_enemies(self):
		if _is_under(enemy.global_position, length):
			enemy.take_hit(_make_hit(_BOSS_DAMAGE), _way)


func _is_under(place: Vector3, length: float) -> bool:
	var gap: Vector3 = (place - global_position).slide(Vector3.UP)
	var along: float = gap.dot(_way)
	return along > 1.0 and along < length and (gap - _way * along).length() < _HALF_WIDTH


func _make_hit(damage: float) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.kind = HitInfo.Kind.BLUNT
	hit.damage = damage
	hit.force = 4.0
	hit.is_secondary = true
	hit.source = &"falling_tree"
	return hit


func _add_part(mesh: ArrayMesh, material: Material) -> void:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	add_child(part)
