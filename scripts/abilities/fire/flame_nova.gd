extends "res://scripts/abilities/common/nova_ability.gd"
## Flame Nova. The rings of common/nova_ability.gd, which run outward as a
## curtain of flame. See FireRing.
##
## More values read from the data file: throws_dead (1: bodies it kills fly
## and burn what they land on), throws (1: the living fly too), wall
## (seconds the ring stays standing), chain (1: burning enemies let off a
## small ring).
## Switch that Hellfire sets: spills_fire (Bloodflame Nova: enemies it kills
## spill burning blood where they fall).
## Switch that Dragon Fist sets: coils (Coiled Dragon: the fire stays around
## the player until the next heavy blow. See CoiledDragon).
## Switch that Divine Flame sets: dawn (Crown of Dawn: the ring comes back and
## heats the barrier).
## Switch that Thermal Shock sets: whiteout (Whiteout: Chilled enemies turn to
## steam as the ring crosses them).

const _WALL_SHARE: float = 0.4
const _CHAIN_SHARE: float = 0.6
const _LANDING_SHARE: float = 0.8
## Bodies must fly at least this fast to go anywhere, in m/s.
const _MIN_THROW: float = 9.0
const _SPILL_RADIUS: float = 1.5
const _MOST_SPILLS: int = 14
const _STREAMS: int = 3
const _COIL_SHARE: float = 0.5
const _RETURN_SHARE: float = 0.6

## Kills of the present ring that have spilled fire.
var _spills: int = 0


func _burst(radius: float) -> void:
	var damage: float = value("damage")
	var ring: FireRing = FireRing.new()
	ring.reach = radius
	ring.hit = make_hit(HitInfo.Kind.BLUNT, damage, value("force", 9.0))
	if is_on("throws"):
		ring.hit.throws = true
		ring.hit.impact_damage = ring.hit.damage * 0.4
	if is_on("throws_dead"):
		ring.hit.force = maxf(ring.hit.force, _MIN_THROW)
		ring.landing_hit = make_hit(HitInfo.Kind.BLUNT, damage * _LANDING_SHARE, 4.0)
		ring.landing_hit.is_secondary = true
	# The first ring of two does not stand: only the widest one does.
	if value("wall", 0.0) > 0.0 and radius >= _get_last_radius() - 0.01:
		ring.wall_time = value("wall") * player.stats.get_duration_multiplier()
		ring.wall_hit = make_lasting_hit(HitInfo.Kind.BLUNT, damage * _WALL_SHARE, 6.0)
	if is_on("chain"):
		ring.chain_hit = make_hit(HitInfo.Kind.BLUNT, damage * _CHAIN_SHARE, 5.0)
	if is_on("spills_fire"):
		_spills = 0
		ring.on_kill = _spill_fire
	ring.steams = is_on("whiteout")
	if is_on("dawn"):
		ring.home = player
		ring.return_hit = make_hit(HitInfo.Kind.BLUNT, damage * _RETURN_SHARE, 2.0)
		ring.on_return = DivineFlameRule.warm.bind(self)
	ring.release(self, global_position)
	if is_on("coils") and get_parent() == player.loadout and DragonFistRule.find(self) != null:
		CoiledDragon.feed(self, make_hit(HitInfo.Kind.BLUNT, damage * _COIL_SHARE, 2.0))
	Sfx.play(&"blast", -7.0)


## Bloodflame Nova. A burning pool, and a few gouts that carry it outward.
func _spill_fire(place: Vector3) -> void:
	_spills += 1
	if _spills > _MOST_SPILLS:
		return
	HellfireRule.pour(self, place, _SPILL_RADIUS)
	BloodFx.ring(self, place, _SPILL_RADIUS)
	var out: Vector3 = (place - global_position).slide(Vector3.UP).normalized()
	for n in _STREAMS:
		var way: Vector3 = out.rotated(Vector3.UP, (n - 1) * 0.6)
		BloodRain.of(self).toss(place + Vector3.UP, place + way * randf_range(1.8, 3.4), randf_range(0.3, 0.45), null, 0.8, 0.22)


func _get_last_radius() -> float:
	return scaled_area(value("radius", 3.5)) * pow(_PULSE_GROWTH, value("pulses", 1.0) - 1.0)
