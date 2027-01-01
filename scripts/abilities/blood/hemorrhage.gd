extends Ability
## Bursts every wound on the most wounded enemy near the player, tough
## ones first. If nothing is Bleeding, it opens three wounds instead.
##
## Values read from the data file: damage (for each wound), cooldown, range,
## spray (enemies the burst wounds), targets, keep (the share of the wounds
## that stay open), implode (neighbors dragged into the target first, see
## Implosion).
## Switches: bleeds_on, bursting_heart.

const _FIRST_WOUNDS: int = 3
const _SPRAY_RADIUS: float = 3.5
const _BLEED_TIME: int = 6
const _CRUSH_DAMAGE: float = 1.6
const _HEART_RADIUS: float = 5.0
## The burst of a heart reaches at most this many enemies.
const _HEART_LIMIT: int = 60

## Tough enemies that keep bleeding: [prey, seconds left].
var _bleeding: Array[Array] = []
var _bleed_wait: float = 1.0


func _physics_process(delta: float) -> void:
	super(delta)
	_bleed_wait -= delta
	if _bleed_wait <= 0.0:
		_bleed_wait = 1.0
		_bleed()


## Extra projectiles are further targets.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var reach: float = value("range", 11.0)
	var skip: Dictionary = {}
	var own: int = maxi(int(value("targets", 1.0)), 1)
	for n in own + get_extra_count():
		var prey: Prey = Prey.most_wounded(self, global_position, reach, skip)
		if prey == null:
			break
		skip[prey.key] = true
		set_share(n, own)
		if value("implode") >= 1.0:
			_implode(prey)
		else:
			_burst(prey)
	shot_share = 1.0
	if not skip.is_empty():
		return true
	var fresh: Prey = Prey.toughest(self, global_position, reach)
	if fresh == null:
		return false
	fresh.open(_FIRST_WOUNDS, _get_damage())
	BloodFx.tendril(self, player.global_position + Vector3.UP * 1.2, fresh.get_place() + Vector3.UP, 0.13)
	BloodFx.ring(self, fresh.get_place(), 1.2)
	Sfx.play(&"spell", -8.0)
	return true


## Drags the neighbors in, then bursts it among them.
func _implode(prey: Prey) -> void:
	var implosion: Implosion = Implosion.new()
	implosion.prey = prey
	implosion.limit = int(value("implode"))
	implosion.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _CRUSH_DAMAGE, 2.0)
	implosion.crushed.connect(_burst.bind(prey))
	Level.of(self).add_child(implosion)


func _burst(prey: Prey) -> void:
	var place: Vector3 = prey.get_place()
	var size: float = prey.get_size()
	var is_tough: bool = prey.is_tough()
	BloodFx.tendril(self, player.global_position + Vector3.UP * 1.2, place + Vector3.UP * size, 0.16)
	prey.burst(_get_damage(), value("keep"), definition.id)
	BloodFx.burst(self, place, 2.4 * size)
	Sfx.play(&"impact", -3.0)
	if value("spray") >= 1.0:
		_spray(place, prey.key)
	if prey.is_alive():
		if is_on("bleeds_on") and is_tough:
			_bleeding.append([prey, _BLEED_TIME])
	elif is_on("bursting_heart"):
		_burst_heart(place)


## Wounds the enemies around the one that burst.
func _spray(place: Vector3, key: int) -> void:
	var skip: Dictionary = {key: true}
	for n in int(value("spray")):
		var other: Prey = Prey.nearest(self, place, _SPRAY_RADIUS, skip)
		if other == null:
			return
		skip[other.key] = true
		other.open(1, _get_damage())
		if n < 8:
			BloodFx.tendril(self, place + Vector3.UP * 1.1, other.get_place() + Vector3.UP, 0.09)


## The dead enemy explodes, and with it every wound near.
func _burst_heart(place: Vector3) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * 3.0, 12.0)
	hit.bursts_wounds = true
	hit.is_secondary = true
	for index in horde.query_circle(place, _HEART_RADIUS).slice(0, _HEART_LIMIT):
		var away: Vector3 = (horde.get_agent_position(index) - place).slide(Vector3.UP).normalized()
		horde.damage_agent(index, hit, away)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(place) <= _HEART_RADIUS + enemy.radius:
			enemy.take_hit(hit, Vector3.ZERO)
	BloodFx.burst(self, place, _HEART_RADIUS)
	BloodFx.mist(self, place + Vector3.UP, 2.0)
	SpilledBlood.of(self).spill(place, 2.2)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"blast", -5.0)


func _bleed() -> void:
	for n in range(_bleeding.size() - 1, -1, -1):
		var prey: Prey = _bleeding[n][0]
		_bleeding[n][1] -= 1
		if not prey.is_alive() or _bleeding[n][1] < 0:
			_bleeding.remove_at(n)
			continue
		prey.open(1, _get_damage())
		SpilledBlood.of(self).spill(prey.get_place(), 0.8)


## The damage for one wound. It is a hit and a bursting wound at once, so it
## takes the bonus that does more.
func _get_damage() -> float:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	return maxf(hit.damage, hit.wound_damage)
