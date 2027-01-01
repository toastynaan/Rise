class_name ColdSteelRule
extends TraitRule
## The rule of the Cold Steel Fusion (Frost + Blade). Runs while the player
## has the "cold_steel" trait. See FrostRules.
##
## A cut on a Chilled normal enemy lets the cold in. White veins spread from
## the wound, and two seconds later the enemy is Frozen and white. The next
## cut on a white enemy kills it at any health.
##
## A cut on the open side of a Brittle enemy counts twice in its ice. The
## limit on one break still holds.
##
## HordeDamage and BigEnemy ask it about every cut, through `ice.steel`,
## which is null without the Fusion. Secondary hits do not count as cuts.
##
##   steel.whiten(index)        a Frozen enemy is white from now on
##   steel.is_white(index)      steel.is_veined(index)

const VEIN_TIME: float = 2.0
const FREEZE_TIME: float = 3.0
## Executions in one second, and in one blow, at most.
const KILLS_PER_SECOND: float = 8.0
const _MOST_VEINED: int = 150
## An enemy that thawed lately cannot freeze yet. The cold waits this long
## for it, and then is gone.
const _PATIENCE: float = 5.0
const _CHILL: float = 0.3
const _FULL_CRACKS: int = 7
const _MOST_GLINTS: int = 3

## Counted for tests.
var kill_count: int = 0

## Seconds since the cold got in, by serial. INF once the enemy is white.
var _veins: Dictionary = {}
var _allowance: float = KILLS_PER_SECOND
var _glints_left: int = 0


func _on_horde_ready() -> void:
	horde.status.ice.steel = self


func _end() -> void:
	horde.status.ice.steel = null


func is_veined(index: int) -> bool:
	return _veins.has(horde.agents.serials[index])


func is_white(index: int) -> bool:
	return _veins.get(horde.agents.serials[index], 0.0) == INF


func whiten(index: int) -> void:
	_veins[horde.agents.serials[index]] = INF


## Asked about every cut on the swarm once its status is on the enemy. True
## if the cut kills it whatever its health.
func note_cut(index: int, hit: HitInfo, direction: Vector3, damage: float) -> bool:
	if hit.is_secondary:
		return false
	var ice: IceRules = horde.status.ice
	if horde.is_agent_heavy(index):
		var coat: BrittleIce = ice.get_ice(index)
		if coat != null and horde.bodies.get_opening_scale(index, hit, direction) > 1.0:
			coat.stored += damage * coat.share
		return false
	if is_white(index):
		if _allowance < 1.0 or not ice.is_frozen(index):
			return false
		_allowance -= 1.0
		kill_count += 1
		_show_kill(horde.agents.positions[index], direction)
		return true
	if (ice.is_chilled(index) or ice.is_frozen(index)) and not is_veined(index) and _veins.size() < _MOST_VEINED:
		_veins[horde.agents.serials[index]] = 0.0
	return false


## A cut landed on the open side of a boss.
func note_boss_cut(enemy: BigEnemy, hit: HitInfo, damage: float) -> void:
	if not hit.is_secondary:
		horde.status.ice.note_boss_damage(enemy, damage)


func _step(delta: float) -> void:
	_allowance = minf(_allowance + KILLS_PER_SECOND * delta, KILLS_PER_SECOND)
	_glints_left = _MOST_GLINTS
	var ice: IceRules = horde.status.ice
	for serial: int in _veins.keys():
		var index: int = horde.agents.find(serial)
		if index == -1:
			_veins.erase(serial)
			continue
		var age: float = _veins[serial]
		if age == INF:
			if not ice.is_frozen(index):
				_veins.erase(serial)
			continue
		age += delta
		_veins[serial] = age
		if age < VEIN_TIME:
			# The cold inside keeps it slow until then.
			if not ice.is_chilled(index) and not ice.is_frozen(index):
				ice.chill(index, VEIN_TIME, _CHILL)
		elif ice.is_frozen(index) or (ice.can_freeze(index) and ice.freeze(index, FREEZE_TIME)):
			_veins[serial] = INF
			_show_white(horde.agents.positions[index])
		elif age > _PATIENCE:
			_veins.erase(serial)


## Draws the veins on the bodies. Called by IceRules each tick, once it has
## written down how much ice covers each body.
func paint() -> void:
	var agents: HordeAgents = horde.agents
	for serial: int in _veins:
		var index: int = agents.find(serial)
		if index == -1 or agents.frosts[index] <= 0.0:
			continue
		var grown: float = clampf(float(_veins[serial]) / VEIN_TIME, 0.0, 1.0)
		agents.ice_looks[index] |= clampi(ceili(grown * _FULL_CRACKS), 1, _FULL_CRACKS) << IceRules.CRACK_SHIFT


func _show_white(place: Vector3) -> void:
	if _glints_left > 0:
		_glints_left -= 1
		FrostFx.chips(self, place + Vector3.UP)


func _show_kill(place: Vector3, direction: Vector3) -> void:
	var side: Vector3 = direction.cross(Vector3.UP) + Vector3.UP * randf_range(-0.4, 0.4)
	SlashFlash.along(Level.of(self), place + Vector3.UP * 1.1, side, 3.0, 0.08, Schools.School.FROST)
