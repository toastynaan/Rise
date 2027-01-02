class_name IceTrees
extends Node3D
## Frozen Bolt, what Lightning Strike becomes with Absolute Storm. A bolt
## freezes as it lands and stands as a jagged tree of ice. The next bolt
## strikes the tree, which breaks, and its branches hit the enemies nearest
## to it.
##
##   IceTrees.grow(self, place, 3.0)
##   var place: Vector3 = IceTrees.take(self, from, reach)   the tree for the
##       next bolt. It is gone then. Targeting.NONE if none is ready
##   IceTrees.branch_out(self, place, hit)

const MOST: int = 4
const BRANCHES: int = 6
const BRANCH_REACH: float = 8.0
const _GROUP: String = "ice_trees"
const _GROW_TIME: float = 0.09
const _READY_AGE: float = 0.25
const _MELT_TIME: float = 0.3
const _HEIGHT: float = 2.5
const _CROWN: Vector3 = Vector3(0.0, 1.7, 0.0)

static var _mesh: ArrayMesh

## Each one is [place, age, seconds, basis].
var _trees: Array[Array] = []
var _batch: MultiMesh


static func grow(source: Node, place: Vector3, seconds: float) -> void:
	var trees: IceTrees = _find(source)
	if trees == null:
		trees = IceTrees.new()
		Level.of(source).add_child(trees)
	if trees._trees.size() >= MOST:
		trees._break(0)
	trees._trees.append([place, 0.0, seconds, Basis(Vector3.UP, randf() * TAU)])
	IceSpikes.ring(source, place, 0.7, 0.8, 0.4)
	FrostFx.chips(source, place + _CROWN)
	Sfx.play(&"impact", -12.0)


static func take(source: Node, from: Vector3, reach: float) -> Vector3:
	var trees: IceTrees = _find(source)
	if trees == null:
		return Targeting.NONE
	for n in trees._trees.size():
		var place: Vector3 = trees._trees[n][0]
		if trees._trees[n][1] >= _READY_AGE and place.distance_to(from) <= reach and LightningTargets.nearest(source, place, BRANCH_REACH) != null:
			trees._break(n)
			return place
	return Targeting.NONE


static func branch_out(source: Node, place: Vector3, hit: HitInfo) -> void:
	var skip: Dictionary = {}
	for n in BRANCHES:
		var foe: Foe = LightningTargets.nearest(source, place, BRANCH_REACH, skip)
		if foe == null:
			return
		skip[foe.get_key()] = true
		var to: Vector3 = foe.get_position()
		LightningBolts.draw(source, place + _CROWN, to + Vector3.UP, 0.34, 0.26, 0.8, AbsoluteStormRule.TINT)
		IceSpikes.raise(source, to, 0.7, 0.3, 0.15, (to - place).normalized() * 0.5)
		foe.strike(hit, (to - place).slide(Vector3.UP).normalized())


static func count(source: Node) -> int:
	var trees: IceTrees = _find(source)
	return trees._trees.size() if trees != null else 0


static func _find(source: Node) -> IceTrees:
	return source.get_tree().get_first_node_in_group(_GROUP) as IceTrees


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	_batch = PooledBatch.add_to(self, _get_mesh(), FrostLook.ice(), MOST, true)


func _break(slot: int) -> void:
	var place: Vector3 = _trees[slot][0]
	_trees.remove_at(slot)
	IceShatter.throw(self, place + _CROWN, 5, Vector3.UP * 2.0)
	FrostFx.chips(self, place + _CROWN)


func _physics_process(delta: float) -> void:
	for n in range(_trees.size() - 1, -1, -1):
		_trees[n][1] += delta
		if _trees[n][1] >= _trees[n][2]:
			_trees.remove_at(n)


func _process(_delta: float) -> void:
	for n in _trees.size():
		var tree: Array = _trees[n]
		var grown: float = clampf(float(tree[1]) / _GROW_TIME, 0.05, 1.0)
		var left: float = clampf((float(tree[2]) - float(tree[1])) / _MELT_TIME, 0.02, 1.0)
		var size: Vector3 = Vector3(left, grown * left, left) * _HEIGHT
		_batch.set_instance_transform(n, Transform3D((tree[3] as Basis).scaled_local(size), tree[0]))
		_batch.set_instance_color(n, FrostLook.TINT)
		_batch.set_instance_custom_data(n, Color(n * 0.21, 0.25 + 0.75 * maxf(1.0 - float(tree[1]) * 2.0, 0.0), 0.0, 0.0))
	_batch.visible_instance_count = _trees.size()


## A trunk of kinked pieces with branches, 1 m high. A frozen bolt.
static func _get_mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 5
	var parts: Array[Array] = []
	var joint: Vector3 = Vector3(0.0, -0.03, 0.0)
	for n in 5:
		var lean: Vector3 = Vector3(random.randf_range(-0.45, 0.45), 1.0, random.randf_range(-0.45, 0.45)).normalized()
		var length: float = 0.27 - n * 0.015
		parts.append([joint, lean, 0.06 - n * 0.009, length * 1.25])
		joint += lean * length
		if n == 0:
			continue
		for hand in 2:
			var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, n * 2.1 + hand * PI + random.randf_range(-0.5, 0.5))
			var way: Vector3 = (out + Vector3.UP * random.randf_range(0.25, 0.9)).normalized()
			var reach: float = random.randf_range(0.2, 0.32)
			parts.append([joint, way, 0.028, reach])
			parts.append([joint + way * reach * 0.6, (way + Vector3.UP * 0.9).normalized(), 0.018, reach * 0.6])
	_mesh = FrostLook.make_crystals(parts)
	return _mesh
