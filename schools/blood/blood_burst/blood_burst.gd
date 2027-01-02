extends Ability
## Blood Burst: the blood of an enemy close by boils up, and it bursts from the inside.
## It hurts everyone around it, and its own wounds burst with it. It picks the one that
## bleeds most, or the nearest. Nothing flies there.
##
##   blood_burst.tres    its numbers, upgrades and forms
##   burst_fuse.gd       the boiling, until it goes off
##
## Values read from the data file: damage (of the burst, and again for each wound of
## its target), cooldown, range, radius, force, fuse (seconds), targets, spray (enemies
## further out that it wounds), keep (the share of the wounds that stay open), implode
## (neighbors dragged into the target first, see Implosion).
## Switches: bleeds_on, bursting_heart.

const _SPRAY_RADIUS: float = 4.5
const _BLEED_TIME: int = 6
const _CRUSH_DAMAGE: float = 1.6
const _HEART_RADIUS: float = 5.0
## The burst of a heart reaches at most this many enemies.
const _HEART_LIMIT: int = 60
## A target that is lit twice goes off twice, this long after each other.
const _SAME_GAP: float = 0.16
const _LIFT: float = 0.5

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
	var own: int = maxi(int(value("targets", 1.0)), 1)
	var total: int = own + get_extra_count()
	var found: Array[Prey] = _find_prey(total)
	if found.is_empty():
		return false
	for n in total:
		set_share(n, own)
		if value("implode") < 1.0:
			_light(found[n % found.size()], value("fuse", 0.35) + _SAME_GAP * (n / found.size()))
		elif n < found.size():
			_implode(found[n])
	shot_share = 1.0
	return true


## Those that bleed most, then the nearest.
func _find_prey(count: int) -> Array[Prey]:
	var found: Array[Prey] = []
	var skip: Dictionary = {}
	var reach: float = value("range", 9.0)
	while found.size() < count:
		var prey: Prey = Prey.most_wounded(self, global_position, reach, skip)
		if prey == null:
			prey = Prey.nearest(self, global_position, reach, skip)
		if prey == null:
			break
		skip[prey.key] = true
		found.append(prey)
	return found


func _light(prey: Prey, seconds: float) -> void:
	var fuse: BloodBurstFuse = BloodBurstFuse.new()
	fuse.prey = prey
	fuse.seconds = seconds
	fuse.on_end = _burst.bind(shot_share)
	fuse.light(self)


## Drags the neighbors in, then bursts it among them.
func _implode(prey: Prey) -> void:
	var implosion: Implosion = Implosion.new()
	implosion.prey = prey
	implosion.limit = int(value("implode"))
	implosion.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _CRUSH_DAMAGE, 2.0)
	# It is already at its end: what it knows of the target is needed for the burst.
	var fuse: BloodBurstFuse = BloodBurstFuse.new()
	fuse.prey = prey
	fuse.size = prey.get_size()
	fuse.is_tough = prey.is_tough()
	implosion.tree_exited.connect(fuse.queue_free)
	implosion.crushed.connect(_burst.bind(fuse, shot_share))
	Level.of(self).add_child(implosion)


func _burst(fuse: BloodBurstFuse, share: float) -> void:
	if not is_inside_tree():
		return
	shot_share = share
	var prey: Prey = fuse.prey
	var place: Vector3 = prey.get_place()
	var was_alive: bool = prey.is_alive()
	var radius: float = scaled_area(value("radius", 1.6))
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 7.0))
	hit.lift = _LIFT
	hit.shreds = true
	prey.burst(_get_damage(), value("keep"), definition.id)
	Hits.circle(self, place, radius, hit)
	if value("spray") >= 1.0:
		_spray(place, prey.key)
	shot_share = 1.0
	_show(place, fuse.size, radius)
	if prey.is_alive():
		if is_on("bleeds_on") and fuse.is_tough:
			_bleeding.append([prey, _BLEED_TIME])
	elif was_alive and is_on("bursting_heart"):
		_burst_heart(place)


func _show(place: Vector3, size: float, radius: float) -> void:
	BloodBlast.play(self, place + Vector3.UP * size, radius)
	BloodFx.ring(self, place, radius)
	BloodFx.mist(self, place + Vector3.UP * size, radius * 0.6)
	BloodFx.spray(self, place + Vector3.UP * size, Vector3.UP, 1.4)
	SpilledBlood.of(self).spill(place, 1.1)
	GameEvents.camera_shake_requested.emit(0.06)
	Sfx.play(&"impact", -3.0)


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
	BloodBlast.play(self, place + Vector3.UP, _HEART_RADIUS * 0.7)
	BloodFx.ring(self, place, _HEART_RADIUS)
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
