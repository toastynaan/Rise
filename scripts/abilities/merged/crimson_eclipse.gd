extends "res://schools/blood/blood_nova/blood_nova.gd"
## Crimson Eclipse (Blood): Blood Burst and Blood Nova in one. A red moon rises,
## a wide ring of blood wounds everyone, and a moment later every wound inside
## it bursts at once.
##
## Values read from the data file: those of Blood Nova, and per_wound (damage
## for each wound that bursts).

const _BURST_AFTER: float = 0.55
const _MOST_BURSTS: int = 70
const _MOST_TENDRILS: int = 12
## The share of a boss's wounds that stay open.
const _BOSS_KEEP: float = 0.5

## Seconds until the wounds burst. 0 when nothing is on its way.
var _wait: float = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if _wait <= 0.0:
		return
	_wait -= delta
	if _wait <= 0.0:
		_burst_all()


func _activate() -> bool:
	if not super():
		return false
	_wait = _BURST_AFTER
	return true


func _burst_all() -> void:
	var horde: HordeSim = HordeSim.find(self)
	var center: Vector3 = player.global_position
	var radius: float = scaled_area(value("radius"))
	var per_wound: float = make_hit(HitInfo.Kind.BLUNT, value("per_wound"), 0.0).damage
	var count: int = 0
	for index in horde.query_circle(center, radius):
		if count >= _MOST_BURSTS:
			break
		if horde.agents.wounds[index] == 0:
			continue
		if count < _MOST_TENDRILS:
			BloodFx.tendril(self, horde.get_agent_position(index) + Vector3.UP, center + Vector3.UP * 3.0, 0.12)
		horde.wounds.burst(index, per_wound, 0.0, definition.id)
		count += 1
	for enemy in Hits.get_big_enemies(self):
		if enemy.status.wounds > 0 and enemy.get_flat_distance_to(center) <= radius + enemy.radius:
			horde.wounds.burst_boss(enemy, per_wound, _BOSS_KEEP, definition.id)
			count += 1
	if count == 0:
		return
	BloodFx.burst(self, center, radius)
	BloodFx.mist(self, center + Vector3.UP, 2.6)
	SpilledBlood.of(self).spill(center, radius * 0.6)
	GameEvents.camera_shake_requested.emit(0.45)
	Sfx.play(&"blast", -2.0)
