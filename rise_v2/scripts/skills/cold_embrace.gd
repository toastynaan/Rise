extends ManualSkill
## Cold Embrace, the class skill of the Frozen Legion line. Every summon
## runs to the nearest enemy, throws its arms around it and freezes together
## with it. See ColdPair. Nobody guards the player meanwhile. With no army,
## a few of the dead rise to do it.
##
## Values read from the data file: cooldown, damage and force (of the
## breaking ice), time (seconds of the embrace), range, least (how many rise
## when there is no army).
##
## Traits handled here:
##   winter_muster   each breaking embrace sends out a ring of cold
##   iron_winter     starts the Iron Winter. See FrozenLegionRule

const _ON_TOUGH: int = 3
const _RISE_WAIT: float = 0.45
const _DEAD_SECONDS: float = 10.0
const _WINTER_TIME: float = 10.0
const _RING_REACH: float = 2.6
const _RING_SHARE: float = 0.3
const _RING_FREEZE: float = 2.0

var _wait: float = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_embrace()


func _on_pressed() -> void:
	var army: ArmySim = ArmySim.find(self)
	var plates: IcePlates = IcePlates.of(self)
	if army == null or plates == null or _wait > 0.0:
		return
	start_cooldown()
	if plates.legion != null and player.traits.has(&"iron_winter"):
		plates.legion.start_winter(_WINTER_TIME)
	Sfx.play(&"spell")
	GameEvents.camera_shake_requested.emit(0.2)
	FrostFx.ring(self, player.global_position, 3.0)
	if not army.summons.any(func(summon: Summon) -> bool: return summon.is_up() and not summon.is_led):
		_raise_some(army)
		_wait = _RISE_WAIT
		return
	_embrace()


func _raise_some(army: ArmySim) -> void:
	var least: int = int(value("least", 4.0))
	for n in least:
		var way: Vector3 = SkillAim.get_flat_direction(player).rotated(Vector3.UP, TAU * (n + 0.5) / least)
		var place: Vector3 = player.global_position + way * 1.8
		if not army.horde.nav.is_walkable_at(place):
			place = player.global_position
		var dead: Summon = army.raise_passing(place, _DEAD_SECONDS, definition.id)
		if dead != null:
			dead.state_age = Summon.RISE_TIME - _RISE_WAIT


func _embrace() -> void:
	var army: ArmySim = ArmySim.find(self)
	var taken: Dictionary = {}
	for summon in army.summons:
		if not summon.is_up() or summon.is_led:
			continue
		var foe: Foe = _find_foe(army, summon, taken)
		if foe == null:
			continue
		taken[foe.get_key()] = int(taken.get(foe.get_key(), 0)) + 1
		var pair: ColdPair = ColdPair.new()
		pair.hit = _make_blow(army, summon)
		pair.time = value("time", 3.0) * player.stats.get_duration_multiplier()
		if player.traits.has(&"winter_muster"):
			pair.ring_hit = _make_ring_hit()
			pair.ring_reach = _RING_REACH * player.stats.get_area_multiplier()
		pair.start(army, summon, foe)


func _make_blow(army: ArmySim, summon: Summon) -> HitInfo:
	var hit: HitInfo = army.make_hit(summon, value("damage", 60.0))
	hit.force = value("force", 6.0)
	hit.source = definition.id
	return hit


func _make_ring_hit() -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage", 60.0) * _RING_SHARE, 0.0)
	player.offense.add_status(hit, Status.Kind.FROZEN, _RING_FREEZE, 0.0)
	return hit


## The nearest enemy with a free side: one summon for a normal enemy, three
## for a tough one.
func _find_foe(army: ArmySim, summon: Summon, taken: Dictionary) -> Foe:
	var horde: HordeSim = army.horde
	var reach: float = value("range", 15.0)
	var best: Foe = null
	var best_distance: float = reach
	for enemy in Hits.get_big_enemies(self):
		var distance: float = enemy.get_flat_distance_to(summon.position) - enemy.radius
		if distance < best_distance and int(taken.get(-enemy.get_instance_id(), 0)) < _ON_TOUGH:
			best_distance = distance
			best = Foe.from_boss(enemy)
	var nearest: int = -1
	for index in horde.query_circle(summon.position, reach):
		var distance: float = horde.agents.positions[index].distance_to(summon.position)
		var most: int = _ON_TOUGH if horde.is_agent_heavy(index) else 1
		if distance < best_distance and int(taken.get(horde.agents.serials[index], 0)) < most:
			best_distance = distance
			nearest = index
	return Foe.from_swarm(horde, nearest) if nearest != -1 else best
