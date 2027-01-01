class_name CopperRod
extends Node3D
## A lance of blood that stands where it stopped. Copper Lance (Live Blood).
## Bolts, chains and storms that fire near it strike it first, and the
## current runs down the line of blood behind it.
##
##   CopperRod.plant(self, from, to, hit, 4.0)   the lance flew from `from`
##   var place: Vector3 = CopperRod.draw_in(self, from)
##       the rod for the next strike, which runs down the line at once.
##       Targeting.NONE if none is near with an enemy beside it. Called by
##       LightningRods.next()

const REACH: float = 8.0
const _MOST: int = 6
const _GROUP: StringName = &"copper_rods"
const _CROWD_REACH: float = 4.0
const _HALF_WIDTH: float = 1.1
const _REST: float = 0.25
const _LENGTH_SCALE: float = 1.25

var _from: Vector3
var _hit: HitInfo
var _time_left: float
var _rest: float = 0.0
var _visual: Node3D


static func plant(source: Node, from: Vector3, to: Vector3, hit: HitInfo, seconds: float) -> void:
	var rods: Array[Node] = source.get_tree().get_nodes_in_group(_GROUP)
	if rods.size() >= _MOST:
		rods[0].remove_from_group(_GROUP)
		rods[0].queue_free()
	var rod: CopperRod = CopperRod.new()
	var nav: NavGrid = HordeSim.find(source).nav
	rod._from = Vector3(from.x, nav.height_at(from), from.z)
	rod._hit = hit
	rod._time_left = seconds
	rod.position = Vector3(to.x, nav.height_at(to), to.z)
	Level.of(source).add_child(rod)


static func draw_in(source: Node, from: Vector3) -> Vector3:
	for node in source.get_tree().get_nodes_in_group(_GROUP):
		var rod: CopperRod = node
		if rod._time_left > 0.0 and rod.global_position.distance_to(from) <= REACH and LightningTargets.nearest(source, rod.global_position, _CROWD_REACH) != null:
			rod._run_down()
			return rod.global_position
	return Targeting.NONE


func _ready() -> void:
	add_to_group(_GROUP)
	_visual = BloodLook.make_lance()
	add_child(_visual)
	var way: Vector3 = (global_position - _from).slide(Vector3.UP).normalized()
	if way == Vector3.ZERO:
		way = Vector3.FORWARD
	# Its head is in the floor and it leans back the way it came.
	_visual.look_at_from_position(global_position + Vector3.UP * 1.1, global_position + Vector3.UP * 1.1 + way * 0.45 + Vector3.DOWN)
	_visual.scale = Vector3(1.5, 1.5, _LENGTH_SCALE)
	SpilledBlood.of(self).spill(global_position, 1.0)
	BloodFx.ring(self, global_position, 1.1)
	Sfx.play(&"impact", -10.0)


func _physics_process(delta: float) -> void:
	_time_left -= delta
	_rest -= delta
	if _time_left < 0.2:
		_visual.scale = Vector3(1.5, 1.5, _LENGTH_SCALE) * maxf(_time_left / 0.2, 0.01)
	if _time_left <= 0.0:
		queue_free()


func _run_down() -> void:
	if _rest > 0.0:
		return
	_rest = _REST
	var here: Vector3 = global_position
	var way: Vector3 = (_from - here).slide(Vector3.UP)
	LightningBolts.draw(self, here + Vector3.UP * 2.1, here, 0.5, 0.3, 0.6, BloodCurrent.TINT)
	var count: int = maxi(ceili(way.length() / 2.2), 1)
	for n in count:
		var lift: Vector3 = Vector3.UP * 0.18
		LightningBolts.draw(self, here + way * n / count + lift, here + way * (n + 1) / count + lift, 0.42, 0.32, 0.8, BloodCurrent.TINT)
	for foe in LightningTargets.along(self, here, _from, _HALF_WIDTH, {}):
		LightningFx.sparks(self, foe.get_position() + Vector3.UP)
		foe.strike(_hit, way.normalized())
	LightningFx.flash(self, here, 7.0, 0.8)
	Sfx.play(&"bolt", -7.0)
