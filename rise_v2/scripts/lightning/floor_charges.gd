class_name FloorCharges
extends Node3D
## What lightning leaves on the floor.
##
##   FloorCharges.of(self).lay(place, radius, seconds, shock_time, power)
##       a live floor: whoever steps on it is Shocked
##   FloorCharges.of(self).mark(place, radius, seconds)
##       the sign of a bolt that is about to land. Visual only
##   FloorCharges.of(self).burn(place, radius)    a burn. Visual only
##
## All of them are drawn in one batch. The oldest makes room for a new one.

enum Look { LIVE, MARK, BURN }

const _GROUP: String = "floor_charges"
const _SHADER: Shader = preload("res://shaders/charged_floor.gdshader")
const _CAPACITY: int = 90
const _MOST_LIVE: int = 30
const _BURN_TIME: float = 4.5
const _BEAT_TICKS: int = 6
const _LIFT: float = 0.06

## Each one is [look, place, radius, seconds, age, seed, shock time, power].
var _all: Array[Array] = []
var _batch: MultiMesh


static func of(source: Node) -> FloorCharges:
	var floor_charges: FloorCharges = source.get_tree().get_first_node_in_group(_GROUP) as FloorCharges
	if floor_charges == null:
		floor_charges = FloorCharges.new()
		Level.of(source).add_child(floor_charges)
	return floor_charges


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	_batch = PooledBatch.add_to(self, plane, material, _CAPACITY, false)


func lay(place: Vector3, radius: float, seconds: float, shock_time: float, power: float) -> void:
	if count_live() < _MOST_LIVE:
		_add([Look.LIVE, place, radius, seconds, 0.0, randf(), shock_time, power])


func mark(place: Vector3, radius: float, seconds: float) -> void:
	_add([Look.MARK, place, radius, seconds, 0.0, randf(), 0.0, 0.0])


func burn(place: Vector3, radius: float) -> void:
	for charge in _all:
		if charge[0] == Look.BURN and (charge[1] as Vector3).distance_to(place) < 0.6:
			return
	_add([Look.BURN, place, radius, _BURN_TIME, 0.0, randf(), 0.0, 0.0])


func count_live() -> int:
	var count: int = 0
	for charge in _all:
		count += int(charge[0] == Look.LIVE)
	return count


func _add(charge: Array) -> void:
	if _all.size() >= _CAPACITY:
		_all.pop_front()
	_all.append(charge)


func _physics_process(_delta: float) -> void:
	if _all.is_empty() or Engine.get_physics_frames() % _BEAT_TICKS != 0:
		return
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	var shock: ShockRules = horde.status.shock
	for charge in _all:
		if charge[0] != Look.LIVE:
			continue
		for index in horde.query_circle(charge[1], charge[2]):
			if not shock.is_shocked(index) and horde.agents.body_flags[index] & HordeBodies.Flag.FLYING == 0:
				shock.shock(index, charge[6], charge[7])
				shock.jolt(index)
		for enemy in Hits.get_big_enemies(self):
			if enemy.get_flat_distance_to(charge[1]) <= float(charge[2]) + enemy.radius and not shock.is_boss_shocked(enemy):
				enemy.status.put(Status.Kind.SHOCKED, charge[6], charge[7])


func _process(delta: float) -> void:
	var shown: int = 0
	for n in range(_all.size() - 1, -1, -1):
		_all[n][4] += delta
		if _all[n][4] >= _all[n][3]:
			_all.remove_at(n)
	for charge in _all:
		var size: float = charge[2]
		var lift: float = _LIFT + 0.02 * float(charge[0] != Look.BURN) + 0.004 * (shown % 5)
		_batch.set_instance_transform(shown, Transform3D(Basis(Vector3.UP, float(charge[5]) * TAU).scaled(Vector3(size, 1.0, size)), charge[1] + Vector3.UP * lift))
		_batch.set_instance_custom_data(shown, Color(charge[5], float(charge[4]) / float(charge[3]), charge[0], 0.0))
		shown += 1
	_batch.visible_instance_count = shown
