class_name DrawnFlame
extends RefCounted
## Drawn Flame, Soul Drain with the Soulflame Fusion. A drain pulls the fire
## out of a Burning enemy: it suffers all that was left of it at once. The
## fire streams to the player and lights everyone standing in between.
## SoulDrain calls it for each thread that drains.

const _WIDTH: float = 0.95
const _MOST_SECONDS: float = 4.0
const _MOST_LIT: int = 8
const _SHARE: float = 0.6
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)


## Returns the damage to add to the drain.
static func pull(drain: Ability, foe: Foe, share: float = _SHARE) -> float:
	var horde: HordeSim = HordeSim.find(drain)
	var index: int = foe.get_index()
	var power: float = 0.0
	var seconds: float = 0.0
	if index != -1 and horde.status.burn.is_burning(index):
		var slot: int = index * Status.COUNT + Status.Kind.BURNING
		power = horde.agents.status_powers[slot]
		seconds = horde.agents.status_times[slot]
	elif index == -1 and foe.is_alive() and foe.get_boss().status.has(Status.Kind.BURNING):
		power = foe.get_boss().status.get_power(Status.Kind.BURNING)
		seconds = foe.get_boss().status.get_time(Status.Kind.BURNING)
	if power <= 0.0:
		return 0.0
	seconds = minf(seconds, _MOST_SECONDS)
	_light_between(drain, foe, power, share)
	BlueFire.of(drain).stream(foe.get_position() + _CHEST, drain.player, 0.7)
	return power * seconds


## Call after the drain has hurt it, so that one killed by it died Burning.
static func put_out(drain: Ability, foe: Foe) -> void:
	if foe.get_index() != -1:
		HordeSim.find(drain).status.burn.put_out(foe.get_index())
	elif foe.is_alive():
		foe.get_boss().status.clear(Status.Kind.BURNING)


static func _light_between(drain: Ability, foe: Foe, power: float, share: float) -> void:
	var hit: HitInfo = SoulflameRule.make_hit(drain.player, share)
	hit.source = drain.definition.id
	hit.status_power = maxf(hit.status_power, power)
	var struck: Dictionary = {foe.get_key(): true}
	var lit: int = 0
	for other in LightningTargets.along(drain, foe.get_position(), drain.global_position, _WIDTH, struck):
		if lit >= _MOST_LIT:
			return
		lit += 1
		other.strike(hit, Vector3.ZERO)
		BlueFire.of(drain).rise(other.get_position(), 0.7, 1.5, 0.4, lit * 0.03)
