class_name ArrowsFromBelow
extends RefCounted
## Arrows from Below: an archer that cannot shoot anybody shoots down into a
## grave close by. The arrow flies up out of the grave with the most enemies
## around it. Each arrow does this once.
##
## Owned by the Shadow Archer ability, which calls step() every tick.
## ArmyCombat asks shoot() before each shot.

const _NEAR: float = 11.0
const _FAR: float = 30.0
const _CROWD: float = 7.0
const _THINK_TICKS: int = 6
const _LOOK_LENGTH: float = 0.05
const _UP: Vector3 = Vector3(0.0, 0.3, 0.0)
const _CHEST: Vector3 = Vector3(0.0, 0.9, 0.0)


class Way:
	var arrow: DeadArrows.Arrow
	var exit: Vector3


## Arrows that have come up. For tests.
var risen_count: int = 0

var _ways: Array[Way] = []
var _tick: int = 0


func step(army: ArmySim) -> void:
	for n in range(_ways.size() - 1, -1, -1):
		var way: Way = _ways[n]
		if way.arrow.time_left > _LOOK_LENGTH:
			continue
		_ways.remove_at(n)
		var target: Vector3 = _find_target(army, way.exit)
		if not target.is_finite():
			target = way.exit
		RiftHoles.open(army, way.exit, 0.6, 0.12)
		army.arrows.redirect(way.arrow, way.exit + _UP, target)
		risen_count += 1
	_tick += 1
	if _tick % _THINK_TICKS == 0:
		_let_idle_shoot(army)


## An archer that sees nobody raises its bow all the same.
func _let_idle_shoot(army: ArmySim) -> void:
	if army.graves.count() < 2:
		return
	var exit: Grave = _find_exit(army)
	if exit == null:
		return
	for summon in army.summons:
		if summon.unit != ArmySim.Unit.ARCHER or not summon.is_up() or summon.is_led or summon.strike_age >= 0.0 or summon.attack_wait > 0.0:
			continue
		if summon.aim.is_finite() and summon.aim.distance_to(summon.position) <= summon.type.attack_range:
			continue
		var entry: Grave = _find_entry(army, summon, exit)
		if entry != null:
			summon.face(entry.position - summon.position)
			summon.strike_age = 0.0
			summon.attack_wait = summon.type.attack_interval


## True if the shot went into a grave.
func shoot(army: ArmySim, summon: Summon, hit: HitInfo, radius: float) -> bool:
	if summon.aim.is_finite() and army.horde.nav.has_clear_line(summon.position, summon.aim):
		return false
	var exit: Grave = _find_exit(army)
	var entry: Grave = _find_entry(army, summon, exit) if exit != null else null
	if entry == null:
		return false
	summon.face(entry.position - summon.position)
	var from: Vector3 = summon.position + Vector3.UP * 1.3 + summon.get_forward() * 0.6
	var before: int = army.arrows.get_flying().size()
	army.arrows.shoot(from, entry.position - _CHEST, hit, radius, army.has_rule(&"piercing_kills"), army.has_rule(&"blast_arrows"), army.has_rule(&"pyre_arrows"))
	var flying: Array[DeadArrows.Arrow] = army.arrows.get_flying()
	if flying.size() > before:
		var way: Way = Way.new()
		way.arrow = flying.back()
		way.exit = exit.position
		_ways.append(way)
	Sfx.play(&"arrow", -10.0)
	return true


func _find_exit(army: ArmySim) -> Grave:
	var best: Grave = null
	var most: int = 0
	for grave in army.graves.find_near(army.player.global_position, _FAR):
		var count: int = army.horde.query_circle(grave.position, _CROWD).size()
		if count > most:
			most = count
			best = grave
	return best


func _find_entry(army: ArmySim, summon: Summon, exit: Grave) -> Grave:
	for grave in army.graves.find_near(summon.position, _NEAR):
		if grave != exit:
			return grave
	return null


## A different one for each arrow, if there are many.
func _find_target(army: ArmySim, exit: Vector3) -> Vector3:
	var around: PackedInt32Array = army.horde.query_circle(exit, _CROWD)
	return army.horde.get_agent_position(around[randi() % around.size()]) if not around.is_empty() else Vector3.INF
