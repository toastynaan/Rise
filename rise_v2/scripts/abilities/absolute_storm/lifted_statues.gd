class_name LiftedStatues
extends Node3D
## The statues of Frozen Sky on their pillars of ice. They rise, lightning
## passes from one to the next, the pillars crack, and they fall on whoever
## is below. Set the values and add it to the level. Frees itself.

const _RISE_TIME: float = 0.55
const _PASS_GAP: float = 0.09
const _CRACK_WAIT: float = 0.35
const _FALL_REACH: float = 3.5
const _FALL_TIME: float = 0.6
const _WIDTH: float = 0.62
const _CHEST: Vector3 = Vector3(0.0, 1.0, 0.0)

static var _mesh: ArrayMesh

## The Frozen enemies to lift.
var serials: Array[int] = []
var height: float = 3.0
var hit: HitInfo
var fall_damage: float = 20.0

var _horde: HordeSim
var _places: Array[Vector3] = []
var _heights: Array[float] = []
var _age: float = 0.0
var _passed: int = 0
var _batch: MultiMesh


func _ready() -> void:
	_horde = HordeSim.find(self)
	_put_in_order()
	for serial in serials:
		var index: int = _horde.agents.find(serial)
		var place: Vector3 = _horde.agents.positions[index]
		place.y = _horde.nav.height_at(place)
		_places.append(place)
		_heights.append(height * randf_range(0.75, 1.1))
		_horde.bodies.hang(index, 0.1, 1.0, fall_damage, hit.source)
		_horde.agents.spins[index] = 0.0
		IceSpikes.ring(self, place, 0.6, 0.9, 0.5)
		FrostFx.chips(self, place)
	_batch = PooledBatch.add_to(self, _get_mesh(), FrostLook.ice_block(), serials.size(), true)
	_batch.visible_instance_count = serials.size()


## Each next one is the nearest to the last, so the lightning makes one line.
func _put_in_order() -> void:
	var agents: HordeAgents = _horde.agents
	for n in range(1, serials.size()):
		var from: Vector3 = agents.positions[agents.find(serials[n - 1])]
		var best: int = n
		for other in range(n, serials.size()):
			if from.distance_squared_to(agents.positions[agents.find(serials[other])]) < from.distance_squared_to(agents.positions[agents.find(serials[best])]):
				best = other
		var picked: int = serials[best]
		serials[best] = serials[n]
		serials[n] = picked


func _physics_process(delta: float) -> void:
	_age += delta
	_hold()
	while _passed < serials.size() and _age >= _RISE_TIME + _passed * _PASS_GAP:
		_strike(_passed)
		_passed += 1
	if _age >= _RISE_TIME + serials.size() * _PASS_GAP + _CRACK_WAIT:
		_crack()


## Keeps them on their pillars, and Frozen until they fall.
func _hold() -> void:
	var agents: HordeAgents = _horde.agents
	for n in serials.size():
		var index: int = agents.find(serials[n])
		if index == -1:
			continue
		_horde.bodies.carry(index, _places[n] + Vector3.UP * _heights[n] * smoothstep(0.0, _RISE_TIME * 0.7, _age), 4.0)
		agents.tilts[index] = 0.0
		var time: int = index * Status.COUNT + Status.Kind.FROZEN
		if agents.status_times[time] > 0.0:
			agents.status_times[time] = maxf(agents.status_times[time], 0.5)


func _strike(n: int) -> void:
	var to: Vector3 = _places[n] + Vector3.UP * _heights[n] + _CHEST
	var from: Vector3 = to + Vector3(1.0, 12.0, -1.0)
	if n > 0:
		from = _places[n - 1] + Vector3.UP * _heights[n - 1] + _CHEST
	LightningBolts.draw(self, from, to, 0.5, 0.35, 0.7, AbsoluteStormRule.TINT)
	LightningFx.sparks(self, to)
	LightningFx.flash(self, to, 9.0)
	Sfx.play(&"bolt", -9.0)
	var index: int = _horde.agents.find(serials[n])
	if index != -1:
		AbsoluteStormRule.set_off(self, Foe.from_swarm(_horde, index), hit)


func _crack() -> void:
	var own: Dictionary = {}
	for serial in serials:
		own[serial] = true
	for n in serials.size():
		IceShatter.throw(self, _places[n] + Vector3.UP * _heights[n] * 0.6, 4, Vector3.UP)
		FrostFx.chips(self, _places[n] + Vector3.UP * _heights[n] * 0.5)
		var index: int = _horde.agents.find(serials[n])
		if index != -1:
			_drop(index, own)
	FrostFx.glint(self, _places[0], 8.0)
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"impact", -2.0)
	queue_free()


## It falls on the nearest enemy that walks below.
func _drop(index: int, own: Dictionary) -> void:
	var place: Vector3 = _horde.agents.positions[index]
	var below: Foe = LightningTargets.nearest(self, place, _FALL_REACH, own)
	var way: Vector3 = Vector3.ZERO
	if below != null:
		way = (below.get_position() - place).slide(Vector3.UP) / _FALL_TIME
	_horde.bodies.toss(index, way, fall_damage, hit.source)


func _process(_delta: float) -> void:
	for n in _places.size():
		var grown: float = maxf(smoothstep(0.0, _RISE_TIME * 0.7, _age), 0.02)
		_batch.set_instance_transform(n, Transform3D(Basis(Vector3.UP, n * 1.7).scaled_local(Vector3(_WIDTH, _heights[n] * grown, _WIDTH)), _places[n]))
		_batch.set_instance_color(n, FrostLook.TINT)
		_batch.set_instance_custom_data(n, Color(n * 0.17, 0.5 if n < _passed else 0.15, 0.0, 0.0))


## A pillar of crystals, 1 m high.
static func _get_mesh() -> ArrayMesh:
	if _mesh == null:
		var parts: Array[Array] = [[Vector3.ZERO, Vector3.UP, 0.42, 1.03]]
		for n in 6:
			var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 6.0)
			parts.append([out * 0.38, (Vector3.UP + out * 0.05).normalized(), 0.26, 0.55 + 0.42 * float(n * 5 % 6) / 5.0])
		_mesh = FrostLook.make_crystals(parts)
	return _mesh
