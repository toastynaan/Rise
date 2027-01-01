class_name LoopEruption
extends Node3D
## Everything inside a closed loop of Cinder Trail goes up in flames, from
## the edge to the middle.
##
## Made in code by Cinder Trail: set the values and call erupt().

const _TIME: float = 0.35
const _LIFT: float = 1.9
const _MAX_BURSTS: int = 14
const _MAX_PILLARS: int = 8
const _SPACING: float = 1.9

## The outline, flat: x and z.
var loop: PackedVector2Array = PackedVector2Array()
var hit: HitInfo
## Given: every tough enemy inside gets a pillar. It returns a new hit.
var pillar_hit: Callable

var _middle: Vector3 = Vector3.ZERO
var _reach: float = 0.0
var _age: float = 0.0
## Bursts of flame to show: [place, seconds after the start].
var _bursts: Array[Array] = []
## Enemies not struck yet: [Foe, seconds after the start].
var _victims: Array[Array] = []


func erupt(source: Node, height: float) -> void:
	for point in loop:
		_middle += Vector3(point.x, 0.0, point.y) / loop.size()
	_middle.y = height
	for point in loop:
		_reach = maxf(_reach, point.distance_to(Vector2(_middle.x, _middle.z)))
	hit.lift = _LIFT
	hit.throws = true
	hit.impact_damage = hit.damage * 0.3
	Level.of(source).add_child(self)
	_plan_bursts()
	_find_victims()
	FireFx.glow(self, _middle, _reach, 1.4)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"blast", -2.0)


func _contains(place: Vector3) -> bool:
	return Geometry2D.is_point_in_polygon(Vector2(place.x, place.z), loop)


## The fire closes in from the edge.
func _get_delay(place: Vector3) -> float:
	var out: float = Vector2(place.x - _middle.x, place.z - _middle.z).length() / maxf(_reach, 0.1)
	return clampf(1.0 - out, 0.0, 1.0) * _TIME


func _plan_bursts() -> void:
	var gap: float = maxf(_SPACING, _reach * 0.5)
	var steps: int = ceili(_reach / gap)
	for x in range(-steps, steps + 1):
		for z in range(-steps, steps + 1):
			var place: Vector3 = _middle + Vector3(x + randf_range(-0.3, 0.3), 0.0, z + randf_range(-0.3, 0.3)) * gap
			if _bursts.size() < _MAX_BURSTS and _contains(place):
				_bursts.append([place, _get_delay(place), gap])


func _find_victims() -> void:
	var tough: Array[Foe] = []
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		for index in horde.query_circle(_middle, _reach):
			if _contains(horde.get_agent_position(index)):
				var foe: Foe = Foe.from_swarm(horde, index)
				_victims.append([foe, _get_delay(foe.get_position())])
				if horde.is_agent_heavy(index):
					tough.append(foe)
	for enemy in Hits.get_big_enemies(self):
		if _contains(enemy.global_position):
			var foe: Foe = Foe.from_boss(enemy)
			_victims.append([foe, 0.0])
			tough.push_front(foe)
	if pillar_hit.is_valid():
		for foe in tough.slice(0, _MAX_PILLARS):
			var pillar: FlamePillar = FlamePillar.new()
			pillar.target = foe
			pillar.delay = _TIME + 0.15
			pillar.hit = pillar_hit.call()
			pillar.rise(self, foe.get_position())


func _physics_process(delta: float) -> void:
	_age += delta
	for n in range(_bursts.size() - 1, -1, -1):
		if _age >= _bursts[n][1]:
			var place: Vector3 = _bursts[n][0]
			FireFx.pillar(self, place, float(_bursts[n][2]) * 0.5, randf_range(2.6, 4.2), 0.55)
			_bursts.remove_at(n)
	for n in range(_victims.size() - 1, -1, -1):
		if _age >= _victims[n][1]:
			_strike(_victims[n][0])
			_victims.remove_at(n)
	if _bursts.is_empty() and _victims.is_empty():
		queue_free()


func _strike(foe: Foe) -> void:
	if not foe.is_alive():
		return
	var way: Vector3 = foe.get_position() - _middle
	way.y = 0.0
	foe.strike(hit, way.normalized() * 0.5)
