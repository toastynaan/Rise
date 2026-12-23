class_name ColdPair
extends Node
## One summon of Cold Embrace and the enemy it throws its arms around. It
## runs there, both freeze, the ice breaks, and the summon steps out of it
## in a plate. ArmyBrain does not move it meanwhile (Summon.is_led), and
## while it is ice nothing can hurt it.

const _SPEED: float = 19.0
const _MAX_RUN: float = 1.6
const _ARMS: float = 0.62
const _GAP: float = 0.45
const _MAX_BIG: float = 2.0

## Dealt to the enemy when the ice breaks.
var hit: HitInfo
var time: float = 3.0
## Winter Muster: the ring of cold that then runs out. Null for none.
var ring_hit: HitInfo
var ring_reach: float = 2.6

var _army: ArmySim
var _summon: Summon
var _foe: Foe
var _age: float = 0.0
var _is_ice: bool = false


func start(army: ArmySim, summon: Summon, foe: Foe) -> void:
	_army = army
	_summon = summon
	_foe = foe
	summon.is_led = true
	# A passing body must live to see the ice break.
	if summon.is_passing():
		summon.life_left += time
	army.add_child(self)
	army.guards.push_front(_take_blow)


func _exit_tree() -> void:
	_army.guards.erase(_take_blow)
	_summon.is_led = false
	_summon.arms = 0.0


func is_ice() -> bool:
	return _is_ice


func _physics_process(delta: float) -> void:
	_age += delta
	if not _summon.is_up() or not _army.summons.has(_summon):
		queue_free()
		return
	if _is_ice:
		# Dead before its time: the summon steps out all the same.
		if _age >= time or not _foe.is_alive():
			_break()
		return
	if not _foe.is_alive() or _age > _MAX_RUN:
		queue_free()
		return
	_run(delta)


func _run(delta: float) -> void:
	var way: Vector3 = (_foe.get_position() - _summon.position).slide(Vector3.UP)
	_summon.face(way)
	_summon.arms = _ARMS
	var room: float = _GAP * _summon.size
	if _foe.get_boss() != null:
		room += _foe.get_boss().radius
	if way.length() <= room + 0.1:
		_freeze()
		return
	var step: float = minf(_SPEED * delta, way.length() - room)
	_summon.position += way.normalized() * step
	_summon.position.y = _army.horde.nav.height_at(_summon.position)
	_summon.walk_phase += step * 1.2


func _freeze() -> void:
	_is_ice = true
	_age = 0.0
	var ice: IceRules = _army.horde.status.ice
	if _foe.get_boss() != null:
		ice.freeze_boss(_foe.get_boss(), time)
	else:
		ice.freeze(_foe.get_index(), time + 0.3, true)
	var middle: Vector3 = (_summon.position + _foe.get_position()) * 0.5
	middle.y = _summon.position.y
	for n in 6:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 6.0 + randf() * 0.5)
		IceSpikes.raise(self, middle + out * 0.45 * _summon.size, randf_range(0.6, 1.15) * minf(_summon.size, _MAX_BIG), 0.42, time - 0.2, out * 0.35)
	FrostFx.ring(self, middle, 1.2)
	Sfx.play(&"spell", -10.0)


func _break() -> void:
	var place: Vector3 = _foe.get_position() if _foe.is_alive() else _summon.position
	_foe.strike(hit, _summon.get_forward())
	FrostFx.burst(self, _summon.position, 1.5)
	if ring_hit != null:
		var ring: FrostRing = FrostRing.new()
		ring.hit = ring_hit
		ring.reach = ring_reach
		ring.release(self, _army.player, place)
	var plates: IcePlates = IcePlates.of(self)
	if plates != null:
		plates.wear(_summon, _summon.position + Vector3.UP)
	GameEvents.camera_shake_requested.emit(0.06)
	Sfx.play(&"impact", -8.0)
	queue_free()


## One of the army's guards: ice around a summon stops every blow.
func _take_blow(summon: Summon, _striker: Foe) -> bool:
	return _is_ice and summon == _summon
