extends TrophyPower
## Bowling Skull. Every ten seconds a giant skull rolls through the crowd.
## More of them make it come sooner, and after that hit harder.

const _GAP: float = 10.0
const _SHORTEST_GAP: float = 1.5
const _DAMAGE: float = 30.0
const _DAMAGE_PER_LEVEL: float = 1.5
const _FORCE: float = 14.0
const _RANGE: float = 18.0
const _GROUP_RADIUS: float = 4.0

var _wait: float = 2.0


func _physics_process(delta: float) -> void:
	_wait -= delta
	if count == 0 or _wait > 0.0:
		return
	var target: Vector3 = Targeting.densest(player, player.global_position, _RANGE, _GROUP_RADIUS)
	if not Targeting.found(target):
		return
	_wait = maxf(_GAP / count, _SHORTEST_GAP)
	_roll(target)


func _roll(target: Vector3) -> void:
	var skull: RollingSkull = RollingSkull.new()
	skull.hit = make_hit(_DAMAGE, _DAMAGE_PER_LEVEL, _FORCE)
	skull.hit.damage *= maxf(_SHORTEST_GAP * count / _GAP, 1.0)
	skull.hit.throws = true
	skull.power = self
	skull.radius *= player.stats.get_area_multiplier()
	Level.of(player).add_child(skull)
	skull.roll(player.global_position, target)
