class_name AdventurerStrikes
extends RefCounted
## The blows an adventurer deals to the swarm and to rival parties. Its blows
## against the player are in its own AI script.
##
## A Knight sweeps around itself. An Archer and a Mage pick a target from
## afar. Owned by AdventurerLife.

const _EVERY: float = 1.5
const _MELEE_REACH: float = 3.4
const _SHOT_REACH: float = 15.0
const _SHOT_RADIUS: float = 1.6
## The share of a swarm enemy's full health that one blow takes.
const _SWARM_SHARE: float = 0.7
const _RIVAL_DAMAGE: float = 90.0

var _life: AdventurerLife
var _enemy: BigEnemy
var _horde: HordeSim
var _wait: float = randf() * _EVERY


func _init(life: AdventurerLife) -> void:
	_life = life
	_enemy = life.enemy
	_horde = HordeSim.find(life)


func step(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _EVERY
	if _strike_rival():
		return
	if _enemy.is_shooter():
		_shoot_swarm()
	else:
		_sweep_swarm()


func _sweep_swarm() -> void:
	var place: Vector3 = _enemy.global_position
	var near: PackedInt32Array = _horde.query_circle(place, _MELEE_REACH)
	if near.is_empty():
		return
	BlastRing.spawn(Level.of(_life), place, _MELEE_REACH, Color(0.8, 0.85, 1.0))
	Sfx.play(&"cleave", -14.0)
	_hurt(near, place)


func _shoot_swarm() -> void:
	var from: Vector3 = _enemy.global_position
	var target: int = _horde.find_nearest(from, _SHOT_REACH)
	if target == -1:
		return
	var place: Vector3 = _horde.get_agent_position(target)
	_show_shot(from, place)
	_hurt(_horde.query_circle(place, _SHOT_RADIUS), from)


func _hurt(indices: PackedInt32Array, from: Vector3) -> void:
	for index in indices:
		var hit: HitInfo = HitInfo.new()
		hit.kind = HitInfo.Kind.CUT
		hit.damage = _horde.agents.max_healths[index] * _SWARM_SHARE
		hit.force = 3.0
		hit.is_secondary = true
		hit.source = &"adventurer"
		_horde.damage_agent(index, hit, (_horde.get_agent_position(index) - from).slide(Vector3.UP).normalized())


## Strikes a member of another party in reach. False if there is none.
func _strike_rival() -> bool:
	if _life.is_hunting():
		return false
	var reach: float = _MELEE_REACH + 1.0
	if _enemy.is_shooter():
		reach = _SHOT_REACH
	for other in Hits.get_big_enemies(_life):
		var life: AdventurerLife = other.get_node_or_null("Life") as AdventurerLife
		if life == null or life.party == _life.party or _enemy.get_flat_distance_to(other.global_position) > reach:
			continue
		_enemy.face(other.global_position - _enemy.global_position)
		_show_shot(_enemy.global_position, other.global_position)
		other.health.take_damage(_RIVAL_DAMAGE * _life.party.strength)
		return true
	return false


func _show_shot(from: Vector3, to: Vector3) -> void:
	ArrowTrail.spawn(Level.of(_life), from + Vector3.UP * 1.3, to + Vector3.UP)
	Sfx.play(&"arrow", -12.0)
