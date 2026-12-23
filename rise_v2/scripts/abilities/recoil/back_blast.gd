class_name BackBlast
extends RefCounted
## Kinetic Explosion with the Recoil Fusion. A launch throws everything behind
## the player the other way, as hard as the player was thrown forward. A launch
## straight up presses everyone around flat on the floor. Used by
## kinetic_explosion.gd, which calls step() every tick.

const _MOST: int = 40
const _REACH: float = 2.0
const _BEHIND: float = 0.15
const _FASTEST: float = 21.0
const _DOWN_TIME: float = 1.4

var _seen: int = -1


func step(ability: Ability, radius: float) -> void:
	var rule: RecoilRule = RecoilRule.of(ability)
	if rule == null:
		return
	if _seen == -1:
		_seen = rule.flight.shots
	if rule.flight.shots != _seen:
		_seen = rule.flight.shots
		_fire(ability, rule.flight, radius)


func _fire(ability: Ability, flight: RecoilFlight, radius: float) -> void:
	var here: Vector3 = ability.player.global_position
	var horde: HordeSim = HordeSim.find(ability)
	var hit: HitInfo = ability.make_hit(HitInfo.Kind.BLUNT, ability.value("damage"), 0.0)
	var count: int = 0
	for foe in LightningTargets.around(ability, here, radius * _REACH):
		var out: Vector3 = RiftSpots.flat(foe.get_position() - here)
		if out.dot(flight.way) > radius * _BEHIND:
			continue
		foe.strike(hit, out.normalized())
		var index: int = foe.get_index()
		if index == -1 or count >= _MOST or horde.is_agent_heavy(index):
			continue
		count += 1
		if flight.way == Vector3.ZERO:
			horde.bodies.put_down(index, _DOWN_TIME)
		else:
			var speed: float = minf(flight.get_speed(), _FASTEST)
			horde.bodies.force.throw(index, -flight.way * speed + Vector3.UP * speed * 0.3, hit.damage * 0.7, ability.definition.id)
	_show(ability, here, flight.way, radius)


func _show(ability: Ability, here: Vector3, way: Vector3, radius: float) -> void:
	ForceFx.burst(ability, here, radius)
	if way == Vector3.ZERO:
		return
	for n in range(1, 5):
		ForceFx.ring(ability, here - way * radius * 0.5 * n + Vector3.UP * 0.9, radius * (0.3 + 0.17 * n))
	ForceFx.beam(ability, here + Vector3.UP, here + Vector3.UP - way * radius * 2.2, 0.6)
	Destruction.blast(ability.get_tree(), here - way * radius, radius, 16.0)
	DustClouds.puff(ability, here - way * 1.5, 1.6)
