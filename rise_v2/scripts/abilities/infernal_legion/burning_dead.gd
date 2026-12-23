class_name BurningDead
extends Node3D
## The burning skeletons of the Infernal Legion Fusion (Fire +
## Necromancy). Each runs at the nearest crowd and explodes there, after
## six seconds at the latest. One that is cut down explodes where it falls.
##
##   var burning: BurningDead = BurningDead.of(army)
##   burning.raise(place)                 one climbs out of the floor
##   burning.explode(place, 1.0)          the explosion alone
##   burning.release(summon)              it stops running. Whoever took it
##                                        looks after it from now on
##
## They are passing dead (ArmySim.raise_passing), 20 at most, and never
## more than the army has room for: they push nobody out. ArmyBrain walks
## them, by way of Summon.march_to.

const MOST: int = 20
## What their explosions are counted as. Enemies it kills do not rise.
const SOURCE: StringName = &"burning_dead"
const _GROUP: String = "burning_dead"
const _SECONDS: float = 6.0
## The summon itself lives a little longer, so that it never crumbles
## before it explodes.
const _SPARE: float = 2.0
const _LOOK_TICKS: int = 15
const _SIGHT: float = 11.0
const _CROWD_RADIUS: float = 2.0
## It goes off early when this many stand around it, or a boss does.
const _EARLIEST: float = 0.35
const _CLOSE: float = 1.6
const _ENOUGH: int = 4
const _RADIUS: float = 2.3
const _DAMAGE: float = 10.0
const _FORCE: float = 8.0
const _WALL_FORCE: float = 14.0
const _BURN_TIME: float = 4.0
const _BURN_POWER: float = 3.0
const _MOST_PER_TICK: int = 4
const _FLAMES: int = 3


## One of them.
class Runner:
	var summon: Summon
	var age: float = 0.0
	var ends_at: float = _SECONDS
	var tick: int = randi() % _LOOK_TICKS
	var flame_seed: float = randf()


## How many have exploded since the level began.
var burst_count: int = 0

var _army: ArmySim
var _runners: Array[Runner] = []
var _flames: FlameCards


## The one of this army. Made the first time somebody asks.
static func of(army: ArmySim) -> BurningDead:
	var found: BurningDead = army.get_tree().get_first_node_in_group(_GROUP) as BurningDead
	if found == null or found.is_queued_for_deletion():
		found = BurningDead.new()
		found._army = army
		army.add_child(found)
	return found


func _ready() -> void:
	add_to_group(_GROUP)
	_flames = FlameCards.make((MOST + ArmySim.MAX_BODIES) * _FLAMES)
	add_child(_flames)


func get_count() -> int:
	return _runners.size()


func get_all() -> Array[Summon]:
	var found: Array[Summon] = []
	for runner in _runners:
		found.append(runner.summon)
	return found


## Null when there are 20 already or the army has no room.
func raise(place: Vector3, seconds: float = _SECONDS) -> Summon:
	if _runners.size() >= MOST or _army.get_count() >= ArmySim.MAX_BODIES or not _army.horde.nav.is_walkable_at(place):
		return null
	var summon: Summon = _army.raise_passing(place, seconds + _SPARE, SOURCE)
	if summon == null:
		return null
	summon.look = SummonLooks.Look.EMBER
	var runner: Runner = Runner.new()
	runner.summon = summon
	runner.ends_at = Summon.RISE_TIME + seconds
	_runners.append(runner)
	FireFx.ring(self, summon.position, 1.2)
	return summon


func release(summon: Summon) -> void:
	for n in _runners.size():
		if _runners[n].summon == summon:
			_runners.remove_at(n)
			return


## A burst of fire. `strength` is a share of the usual damage.
func explode(place: Vector3, strength: float) -> void:
	burst_count += 1
	var hit: HitInfo = make_hit(_DAMAGE * strength)
	hit.force = _FORCE
	hit.lift = 0.6
	hit.throws = true
	hit.impact_damage = hit.damage * 0.25
	Hits.circle(self, place, _RADIUS * sqrt(strength), hit)
	Destruction.blast(get_tree(), place, _RADIUS, _WALL_FORCE)
	FireFx.burst(self, place + Vector3.UP * 0.7, _RADIUS * sqrt(strength))
	_army.bones.burst(place, 8, Vector3.UP * 7.0, 1.0)
	if place.distance_to(_army.player.global_position) < 12.0:
		GameEvents.camera_shake_requested.emit(0.1)
	Sfx.play(&"blast", -9.0)


## Fire that grows with the army.
func make_hit(damage: float) -> HitInfo:
	var player: PlayerController = _army.player
	var hit: HitInfo = HitInfo.new()
	hit.damage = damage * player.stats.get_summon_damage_multiplier() * _army.damage_scales[ArmySim.Unit.WARRIOR]
	hit.school = Schools.School.FIRE
	hit.source = SOURCE
	player.offense.add_status(hit, Status.Kind.BURNING, _BURN_TIME, _BURN_POWER)
	return hit


func _physics_process(delta: float) -> void:
	var bursts: int = 0
	for n in range(_runners.size() - 1, -1, -1):
		var runner: Runner = _runners[n]
		var summon: Summon = runner.summon
		runner.age += delta
		runner.tick += 1
		var is_gone: bool = not _army.summons.has(summon)
		if not is_gone and summon.is_up() and runner.tick % _LOOK_TICKS == 0:
			_steer(summon)
		if bursts >= _MOST_PER_TICK or not (is_gone or _is_ready(runner)):
			continue
		bursts += 1
		_runners.remove_at(n)
		_army.dismiss(summon)
		explode(summon.position, 1.0)


func _steer(summon: Summon) -> void:
	var target: Vector3 = Targeting.densest(self, summon.position, _SIGHT, _CROWD_RADIUS)
	summon.march_to = target if Targeting.found(target) else Vector3.INF


func _is_ready(runner: Runner) -> bool:
	if runner.age >= runner.ends_at:
		return true
	if runner.age < Summon.RISE_TIME + _EARLIEST or runner.tick % 4 != 0:
		return false
	var place: Vector3 = runner.summon.position
	if runner.summon.march_to.is_finite() and place.distance_to(runner.summon.march_to) > _CLOSE:
		return false
	if _army.horde.query_circle(place, _CLOSE).size() >= _ENOUGH:
		return true
	return Hits.get_big_enemies(self).any(func(enemy: BigEnemy) -> bool:
		return enemy.get_flat_distance_to(place) <= enemy.radius + 1.0)


## Everyone who wears the EMBER look burns, the Ember Guard too.
func _process(_delta: float) -> void:
	var ahead: float = Engine.get_physics_interpolation_fraction()
	var lit: int = 0
	_flames.clear()
	for summon in _army.summons:
		if summon.state == Summon.State.HIDDEN or _army.get_look(summon) != SummonLooks.Look.EMBER:
			continue
		var place: Vector3 = summon.previous_position.lerp(summon.position, ahead)
		var own: float = fmod(summon.home_angle, 1.0)
		var strength: float = (1.0 - summon.get_depth()) * (1.0 if summon.is_passing() else 0.6)
		if strength <= 0.05:
			continue
		var turn: Basis = Basis(Vector3.UP, summon.yaw)
		if summon.state == Summon.State.THROWN:
			turn *= summon.tumble
		var chest: Vector3 = place + Vector3.UP * summon.size
		for spot: Vector3 in [Vector3(0.0, 0.55, 0.0), Vector3(0.22, 0.0, 0.0), Vector3(-0.2, -0.3, 0.05)]:
			_flames.add(chest + turn * spot * summon.size, 0.5 * strength, (0.75 + own * 0.3) * strength, own + spot.x, 1.0, 0.0, 0.2)
		if lit < 6 and summon.is_passing():
			lit += 1
			FireLights.offer(self, chest, 0.7)
	_flames.show_cards()
