extends ManualSkill
## Tower of the Damned, the class skill of the Infernal Legion line. Every
## burning skeleton runs to the player and climbs onto the others. The
## tower topples where the camera looks and explodes along its whole
## length. See DamnedTower. With no burning dead, three climb out of the
## floor first.
##
## Values read from the data file: cooldown, damage (of the explosions),
## body (what each skeleton adds, as a share), force, least (how many climb
## out of the floor when none are there).
##
## Traits handled here:
##   ranks_of_ash     enemies that the tower kills get up burning. See
##                    InfernalLegionRule
##   emperor_of_ash   the tower first sweeps once around the player, lying
##                    low, and throws everyone out of its way

const _AHEAD: float = 1.7
const _RISE_WAIT: float = 0.55
const _GROUND_SHARE: float = 0.1
const _SWEEP_SHARE: float = 0.5
const _SWEEP_FORCE: float = 14.0

## Above 0 while the dead climb out of the floor.
var _wait: float = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_build()


func _on_pressed() -> void:
	var army: ArmySim = ArmySim.find(self)
	if army == null or army.player == null or _wait > 0.0:
		return
	var burning: BurningDead = BurningDead.of(army)
	if burning.get_count() == 0:
		var least: int = int(value("least", 3.0))
		for n in least:
			var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / least)
			burning.raise(player.global_position + way * 1.8)
		if burning.get_count() == 0:
			return
		_wait = _RISE_WAIT
	start_cooldown()
	if _wait <= 0.0:
		_build()


func _build() -> void:
	var army: ArmySim = ArmySim.find(self)
	var burning: BurningDead = BurningDead.of(army)
	var tower: DamnedTower = DamnedTower.new()
	for summon in burning.get_all():
		if army.throws.seize(summon, true):
			burning.release(summon)
			tower.bodies.append(summon)
	if tower.bodies.is_empty():
		tower.free()
		return
	# Those close by make the foot of the tower.
	var here: Vector3 = player.global_position
	tower.bodies.sort_custom(func(a: Summon, b: Summon) -> bool:
		return here.distance_squared_to(a.position) < here.distance_squared_to(b.position))
	var strength: float = 1.0 + value("body", 0.08) * tower.bodies.size()
	tower.find_way = func() -> Vector3: return SkillAim.get_flat_direction(player)
	tower.hit = _make_part(strength, value("force", 14.0))
	tower.ground_hit = _make_part(_GROUND_SHARE, 0.0)
	if player.traits.has(&"emperor_of_ash"):
		tower.sweep_hit = _make_part(strength * _SWEEP_SHARE, _SWEEP_FORCE)
	var foot: Vector3 = here + SkillAim.get_flat_direction(player) * _AHEAD
	tower.build(army, foot if army.horde.nav.is_walkable_at(foot) else here)


func _make_part(share: float, force: float) -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * share, force)
	hit.damage *= player.stats.get_summon_damage_multiplier()
	hit.throws = force > 0.0
	hit.lift = 0.7
	hit.impact_damage = hit.damage * 0.2 if force > 0.0 else 0.0
	return hit
