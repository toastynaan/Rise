extends TraitRule
## The Red Harvest (Blood Reaper, Mythic). All spilled blood crawls toward
## the player and wounds what it passes.

const _SPEED: float = 2.6
const _DAMAGE: float = 9.0
const _EVERY_TICKS: int = 6
const _AGAIN: float = 1.2
const _MOST_AT_ONCE: int = 20

var _tick: int = 0
## The tick each enemy was last wounded on, by serial.
var _wounded: Dictionary = {}


func _step(delta: float) -> void:
	_tick += 1
	var blood: SpilledBlood = SpilledBlood.of(self)
	if blood.get_count() == 0:
		return
	blood.crawl(player.global_position, _SPEED * delta)
	if _tick % _EVERY_TICKS == 0:
		_wound_who_stands_in(blood)


func _wound_who_stands_in(blood: SpilledBlood) -> void:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, _DAMAGE, 0.0, Schools.School.BLOOD)
	hit.source = &"red_harvest"
	var agents: HordeAgents = horde.agents
	var pause: int = int(_AGAIN * Engine.physics_ticks_per_second)
	var count: int = 0
	for index in agents.count:
		if agents.healths[index] <= 0.0 or not blood.is_wet(agents.positions[index]):
			continue
		var serial: int = agents.serials[index]
		if _tick - int(_wounded.get(serial, -pause)) < pause:
			continue
		_wounded[serial] = _tick
		horde.damage_agent(index, hit, Vector3.ZERO)
		count += 1
		if count >= _MOST_AT_ONCE:
			break
	if _tick % (_EVERY_TICKS * 50) == 0:
		_wounded.clear()
	if _tick % (_EVERY_TICKS * 4) == 0:
		for enemy in Hits.get_big_enemies(self):
			if blood.is_wet(enemy.global_position):
				enemy.take_hit(hit, Vector3.ZERO)
