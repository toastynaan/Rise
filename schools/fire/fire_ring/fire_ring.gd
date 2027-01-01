extends "res://scripts/abilities/common/nova_ability.gd"
## Fire Ring: a ring of fire around the player. It opens with a burst that runs
## outward and pushes everyone back. Then the flames stay, turn around the
## player and go along, and burn whoever touches them.
##
##   fire_ring.tres         its numbers, upgrades and forms
##   fire_ring_band.gd      the ring that stays: whom it burns, how it ends
##   ../shared/flame_circle.gd    how the ring that stays looks
##   scripts/attacks/fire_ring.gd    the burst it opens with
##
## More values than in common/nova_ability.gd: stands (seconds the ring
## stays), throws_dead (1: bodies the burst kills fly and burn what they land
## on), throws (1: the living fly too), arms (Fire Spin: how many whips of
## flame reach out of it), falls (1: Colosseum).
## `pulses` of 2 is Second Sun: one more ring further out. An extra projectile
## is one more as well. Every second ring turns the other way.
##
## Its forms can all be on at the same time.
## Switch that Hellfire sets: spills_fire (Bloodflame Nova: enemies it kills
## spill burning blood where they fall).
## Switch that Dragon Fist sets: coils (Coiled Dragon: the fire stays around
## the player until the next heavy blow. See CoiledDragon).
## Switch that Divine Flame sets: dawn (Crown of Dawn: the ring comes back and
## heats the barrier).
## Switch that Thermal Shock sets: whiteout (Whiteout: Chilled enemies turn to
## steam as the ring crosses them).

const _BAND_SHARE: float = 0.32
const _BAND_FORCE: float = 4.0
## Rings around the player at once, and the gap between them in meters.
const _MOST_BANDS: int = 4
const _BAND_GAP: float = 1.5
## Fire Spin: how far the arms reach, in ring sizes, and what they deal.
const _ARM_REACH: float = 1.85
const _ARM_SHARE: float = 0.7
const _ARM_FORCE: float = 8.0
const _FALL_SHARE: float = 1.5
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
## The rings that stay, from the inside out.
var _bands: Array[FireRingBand] = []
## How many rings this cast has lit.
var _lit: int = 0


func _exit_tree() -> void:
	for band in _bands:
		if is_instance_valid(band):
			band.end()


func _activate() -> bool:
	_lit = 0
	return super()


func _burst(radius: float) -> void:
	var damage: float = value("damage")
	var ring: FireRing = FireRing.new()
	ring.reach = radius
	ring.is_of_flames = true
	ring.hit = make_hit(HitInfo.Kind.BLUNT, damage, value("force", 9.0))
	if is_on("throws"):
		ring.hit.throws = true
		ring.hit.impact_damage = ring.hit.damage * 0.4
	if is_on("throws_dead"):
		ring.hit.force = maxf(ring.hit.force, _MIN_THROW)
		ring.landing_hit = make_hit(HitInfo.Kind.BLUNT, damage * _LANDING_SHARE, 4.0)
		ring.landing_hit.is_secondary = true
	if is_on("spills_fire"):
		_spills = 0
		ring.on_kill = _spill_fire
	ring.steams = is_on("whiteout")
	if is_on("dawn"):
		ring.home = player
		ring.return_hit = make_hit(HitInfo.Kind.BLUNT, damage * _RETURN_SHARE, 2.0)
		ring.on_return = DivineFlameRule.warm.bind(self)
	ring.release(self, global_position)
	# The Coiled Dragon takes the place of the ring that stays.
	if not is_on("coils"):
		_light_band(_lit)
	_lit += 1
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


## Lights ring number `n`, counted from the inside, or keeps it alight.
func _light_band(n: int) -> void:
	if n >= _MOST_BANDS:
		return
	while _bands.size() <= n:
		_bands.append(null)
	var band: FireRingBand = _bands[n] if is_instance_valid(_bands[n]) else null
	# With Colosseum the old ring falls, and a new one takes its place.
	if band != null and band.is_standing() and is_on("falls"):
		band.end()
	var is_new: bool = band == null or not band.is_standing()
	if is_new:
		band = FireRingBand.new()
		_bands[n] = band
	_set_up(band, n)
	var seconds: float = value("stands", 2.2) * player.stats.get_duration_multiplier()
	if is_new:
		band.stand(self, seconds)
	else:
		band.renew(seconds)


func _set_up(band: FireRingBand, n: int) -> void:
	var damage: float = value("damage")
	band.player = player
	band.radius = _first_radius + _BAND_GAP * n
	band.way = 1.0 if n % 2 == 0 else -1.0
	band.is_thin = n > 0
	band.hit = make_lasting_hit(HitInfo.Kind.BLUNT, damage * _BAND_SHARE, _BAND_FORCE)
	if value("arms") > 0.0 and n == 0:
		band.arms = int(value("arms"))
		band.arm_reach = band.radius * _ARM_REACH
		band.arm_hit = make_lasting_hit(HitInfo.Kind.BLUNT, damage * _ARM_SHARE, _ARM_FORCE)
	if is_on("falls"):
		band.fall_hit = make_hit(HitInfo.Kind.BLUNT, damage * _FALL_SHARE, value("force", 9.0))
