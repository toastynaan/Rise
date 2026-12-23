class_name WokenFloor
extends Node
## Wake the Floor, what Hollow Fist makes of Ki Wave. Every open grave the
## wave rolls over sends up one of the passing dead, up to six. They run
## behind the wave, strike whoever it knocked down and crumble after three
## seconds. The graves stay open.
##
##   WokenFloor.follow(ability, wave)   before the wave is launched

const SOURCE: StringName = &"wake_the_floor"
const MOST: int = 6
const _SECONDS: float = 3.0
const _HASTE: float = 1.7
const _DAMAGE: float = 1.6
const _DEPTH: float = 1.2
const _SEE: float = 9.0
const _RETHINK_TICKS: int = 6

var wave: KiWaveFront
var runners: Array[Summon] = []

var _army: ArmySim
var _used: Dictionary = {}
var _front: Vector3
var _way: Vector3


static func follow(ability: Ability, roller: KiWaveFront) -> void:
	var army: ArmySim = ArmySim.find(ability)
	if army == null:
		return
	var floor_node: WokenFloor = WokenFloor.new()
	floor_node.wave = roller
	floor_node._army = army
	Level.of(ability).add_child(floor_node)
	roller.rolled.connect(floor_node._on_rolled)


func _on_rolled(place: Vector3, way: Vector3) -> void:
	_front = place
	_way = way
	if runners.size() >= MOST:
		return
	for grave in _army.graves.find_near(place, wave.width * 0.5 + _DEPTH):
		if _used.has(grave) or runners.size() >= MOST:
			continue
		if absf(RiftSpots.flat(grave.position - place).dot(way)) > _DEPTH:
			continue
		if _army.get_count() >= ArmySim.MAX_BODIES:
			return
		_used[grave] = true
		_wake(grave.position)


func _wake(place: Vector3) -> void:
	var summon: Summon = _army.raise_passing(place, _SECONDS, SOURCE)
	if summon == null:
		return
	# It is up at once, or it would never catch the wave.
	summon.set_state(Summon.State.STANDING)
	summon.life_left = _SECONDS
	summon.haste = _HASTE
	summon.damage_scale = _DAMAGE
	summon.face(_way)
	runners.append(summon)
	GraveFlash.spawn(Level.of(self), place, 1.4, 0.8)


func _physics_process(_delta: float) -> void:
	var is_rolling: bool = is_instance_valid(wave)
	var standing: int = 0
	for summon in runners:
		if summon not in _army.summons:
			continue
		standing += 1
		if Engine.get_physics_frames() % _RETHINK_TICKS == 0:
			_send(summon)
	if standing == 0 and not is_rolling:
		queue_free()


## To the nearest that lies on the floor, or after the wave.
func _send(summon: Summon) -> void:
	if summon.foe != null and summon.foe.is_alive():
		return
	var horde: HordeSim = _army.horde
	var best: int = -1
	var nearest: float = INF
	for index in horde.query_circle(summon.position, _SEE):
		var distance: float = summon.position.distance_squared_to(horde.agents.positions[index])
		if distance < nearest and KiFloor.is_down(horde, index):
			nearest = distance
			best = index
	if best != -1:
		summon.foe = Foe.from_swarm(horde, best)
		summon.march_to = Vector3.INF
	elif is_instance_valid(wave):
		summon.march_to = _front - _way
