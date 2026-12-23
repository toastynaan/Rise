class_name Wraiths
extends Node3D
## The summons that have shed their bones (Death Dominion). For ten seconds
## one is healed in full, walks through the crowd, Marks what it strikes and
## executes the Fading. It catches nobody. Eight at most. Colossi stay as
## they are.
##
##   wraiths.turn(summon, 10.0)    true if it is a wraith now
##   wraiths.can_turn(summon)
##
## Summon.is_wraith tells the rest of the army. ArmySim leaves a wraith out
## of the crowd and Marks with its hits, and ArmyCombat calls reap() where a
## blow lands. A wraith that falls leaves a grave as always.
##
## Traits handled here:
##   fed_by_the_fallen   an execution gives it two seconds more, up to 20
##   unburied_court      when eight stand at once every other summon turns
##                       too, for six seconds. Again after thirty

const MOST: int = 8
const SECONDS: float = 10.0
const _FED: float = 2.0
const _MOST_SECONDS: float = 20.0
const _COURT_TIME: float = 6.0
const _COURT_REST: float = 30.0
const _WISP_TICKS: int = 9


var army: ArmySim
## Counted for tests.
var turn_count: int = 0
var execute_count: int = 0
var court_count: int = 0

## Seconds left, by summon.
var _left: Dictionary = {}
var _court_rest: float = 0.0


func count() -> int:
	return _left.size()


func can_turn(summon: Summon) -> bool:
	return summon.is_alive() and not summon.is_wraith and not summon.is_led and summon.unit != ArmySim.Unit.COLOSSUS and summon.unit != ArmySim.Unit.ASSASSIN and summon.state != Summon.State.HIDDEN


func turn(summon: Summon, seconds: float, ignores_limit: bool = false) -> bool:
	if not can_turn(summon) or (_left.size() >= MOST and not ignores_limit):
		return false
	summon.is_wraith = true
	summon.health = summon.max_health
	summon.grips.clear()
	_left[summon] = seconds
	turn_count += 1
	army.bones.burst(summon.position, 7, Vector3.UP * 3.0, summon.size)
	SoulFx.implode(army, summon.position, 1.3)
	Sfx.play(&"raise", -10.0)
	if _left.size() >= MOST and _court_rest <= 0.0 and army.has_trait(&"unburied_court"):
		_call_court()
	return true


func let_all_go() -> void:
	for summon: Summon in _left:
		summon.is_wraith = false
	_left.clear()


## A wraith's blow landed. Whoever is Fading there dies.
func reap(summon: Summon, place: Vector3, radius: float) -> void:
	var marks: MarkRules = army.horde.status.marks
	var way: Vector3 = summon.get_forward()
	SoulFx.sweep(army, summon.position, way, radius + 0.6, PI * 0.7, 0.22)
	var dead: int = 0
	for index in marks.find_fading_near(place, radius):
		dead += int(marks.execute(index, summon.source, way))
	for enemy in Hits.get_big_enemies(army):
		if enemy.get_flat_distance_to(place) <= radius + enemy.radius and marks.is_boss_fading(enemy):
			marks.bite_boss(enemy, summon.source)
	if dead == 0:
		return
	execute_count += dead
	if army.has_trait(&"fed_by_the_fallen") and _left.has(summon):
		_left[summon] = minf(_left[summon] + _FED * dead, _MOST_SECONDS)
		if summon.is_passing():
			summon.life_left = maxf(summon.life_left, _left[summon])


func _call_court() -> void:
	_court_rest = _COURT_REST
	court_count += 1
	for summon in army.summons.duplicate():
		turn(summon, _COURT_TIME, true)
	SoulFx.ring(army, army.player.global_position, 9.0)
	SoulFx.flash(army, army.player.global_position, 12.0)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"judgement", -4.0)


func _physics_process(delta: float) -> void:
	_court_rest -= delta
	for summon: Summon in _left.keys():
		_left[summon] -= delta
		if summon.is_alive() and _left[summon] > 0.0 and army.summons.has(summon):
			continue
		_left.erase(summon)
		summon.is_wraith = false
	if Engine.get_physics_frames() % _WISP_TICKS == 0:
		for summon: Summon in _left:
			if summon.is_up():
				var lag: Vector3 = summon.get_forward() * -0.9 * summon.size
				SoulThreads.of(army).flash(summon.position + Vector3.UP * 1.2 * summon.size, summon.position + lag + Vector3.UP * randf_range(0.2, 1.7), 0.06, 0.12)
