class_name FrozenLegionRule
extends TraitRule
## The rule of the Frozen Legion Fusion (Frost + Necromancy). Runs while
## the player has the "frozen_legion" trait. See FrostRules.
##
##   The dead wear ice   when a Frozen enemy dies near a summon, its ice
##                       flies onto that summon as a plate. See IcePlates
##   The Iron Winter     for some seconds after Cold Embrace, an enemy that
##                       dies Frozen gets up as a soldier in a plate

const _REACH: float = 6.0
const _SOLDIER_SECONDS: float = 8.0
## At most this many soldiers of the Iron Winter fight at once.
const _MOST_SOLDIERS: int = 20
const _SNOW_RADIUS: float = 13.0

## Seconds the Iron Winter still lasts.
var winter_left: float = 0.0

var _army: ArmySim
var _plates: IcePlates
var _snow: BlizzardLook


func _on_horde_ready() -> void:
	_army = ArmySim.find(self)
	if _army == null:
		return
	_plates = IcePlates.new()
	_plates.army = _army
	_plates.legion = self
	_army.add_child(_plates)
	horde.agent_killed.connect(_on_killed)


func _end() -> void:
	if _army == null:
		return
	horde.agent_killed.disconnect(_on_killed)
	if is_instance_valid(_plates):
		_plates.queue_free()
	if is_instance_valid(_snow):
		_snow.queue_free()


func start_winter(seconds: float) -> void:
	winter_left = seconds
	if not is_instance_valid(_snow):
		_snow = BlizzardLook.new()
		Level.of(player).add_child(_snow)


func _step(delta: float) -> void:
	if winter_left <= 0.0:
		return
	winter_left -= delta
	if not is_instance_valid(_snow):
		return
	_snow.global_position = player.global_position
	_snow.blow(_SNOW_RADIUS, Vector3.FORWARD, minf(winter_left, 1.0), true)
	if winter_left <= 0.0:
		_snow.leave_behind()
		_snow = null


func _on_killed(death: DeathInfo) -> void:
	if not death.iced:
		return
	if winter_left > 0.0 and death.source != IceOpens.SOURCE and _plates.count_soldiers(IcePlates.SOURCE) < _MOST_SOLDIERS:
		_plates.step_out(death.position, _SOLDIER_SECONDS, IcePlates.SOURCE)
		return
	var bearer: Summon = _find_bearer(death.position)
	if bearer != null:
		_plates.wear(bearer, death.position + Vector3.UP * death.body_scale)


## The nearest summon that has no plate yet.
func _find_bearer(place: Vector3) -> Summon:
	var best: Summon = null
	var best_distance: float = _REACH
	for summon in _army.summons:
		var distance: float = summon.position.distance_to(place)
		if distance <= best_distance and summon.is_up() and not _plates.has(summon):
			best_distance = distance
			best = summon
	return best
