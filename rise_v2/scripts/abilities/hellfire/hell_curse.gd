class_name HellCurse
extends RefCounted
## The curse of Hell Lance, a Hellfire transformation. An enemy that burns and
## bleeds at once is Cursed. The fire on it drains its life into the player.
##
## The healing goes through PlayerBlood, so it obeys the same limit as every
## other Blood power. Blood Lance calls step() on every tick.

const _BEAT: float = 0.5
const _RANGE: float = 18.0
const _HEAL_SHARE: float = 0.0012
const _MOST: int = 12
const _BOSS_WEIGHT: int = 4
const _THREADS: int = 3

var _wait: float = 0.0


func step(player: PlayerController, delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _BEAT
	var horde: HordeSim = HordeSim.find(player)
	if horde == null or not horde.is_running():
		return
	var count: int = 0
	for index in horde.status.burn.find_near(player.global_position, _RANGE):
		if count >= _MOST:
			break
		if horde.agents.wounds[index] == 0:
			continue
		if count < _THREADS:
			BloodFx.draw_in(player, horde.get_agent_position(index) + Vector3.UP, player, 0.16)
		count += 1
	for enemy in BurnRules.get_burning_bosses(player):
		if enemy.status.wounds > 0 and enemy.get_flat_distance_to(player.global_position) <= _RANGE:
			BloodFx.draw_in(player, enemy.global_position + Vector3.UP * 1.5, player, 0.24)
			count += _BOSS_WEIGHT
	player.blood.heal_share(_HEAL_SHARE * mini(count, _MOST))
