class_name AbsoluteStormRule
extends TraitRule
## The rule of the Absolute Storm Fusion (Frost + Lightning). Runs while the
## player has the "absolute_storm" trait. See LightningRules.
##
## When a Frozen enemy is discharged, its arc freezes the enemy it reaches.
## One hit moves the ice one body further. The arc looks for somebody warm
## first. A heavy enemy or a boss turns Brittle. At most PER_SECOND enemies a
## second are iced this way.
##
## ShockArcs asks it about every arc, through `shock.arcs.cold`, which is null
## without the Fusion.
##
##   AbsoluteStormRule.set_off(self, foe, hit, way)   strikes an enemy and
##       discharges it, Shocked before or not. Works without the Fusion
##   rule.start_storm(6.0, 8.0)   The Absolute Storm: for this many seconds
##       every Frozen enemy is Shocked too, and the limit is higher

const PER_SECOND: int = 5
const FREEZE_TIME: float = 3.0
## Lightning that carries ice.
const TINT: Color = Color(0.72, 0.93, 1.0)
const _STORM_PER_SECOND: int = 15
const _STORM_BEAT: int = 12
const _STORM_CHARGE: float = 1.5
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)

## Counted for tests.
var iced_count: int = 0

## The ticks on which the last enemies were iced.
var _recent: Array[int] = []
var _storm_left: float = 0.0
var _storm_power: float = 0.0


static func of(source: Node) -> AbsoluteStormRule:
	var shock: ShockRules = ShockRules.find(source)
	return shock.arcs.cold if shock != null else null


## Strikes `foe` and sets its charge off, whether it had one or not. `hit`
## carries the status Shocked: that is the charge it gets.
static func set_off(source: Node, foe: Foe, hit: HitInfo, way: Vector3 = Vector3.ZERO) -> void:
	var shock: ShockRules = ShockRules.find(source)
	if not foe.is_alive():
		return
	if not shock.is_foe_shocked(foe):
		shock.shock_foe(foe, hit.status_time, hit.status_power)
	var status: Status.Kind = hit.status
	hit.status = Status.Kind.NONE
	foe.strike(hit, way)
	hit.status = status


func _on_horde_ready() -> void:
	horde.status.shock.arcs.cold = self


func _end() -> void:
	horde.status.shock.arcs.cold = null


## True if an arc from this enemy carries ice.
func is_statue(foe: Foe) -> bool:
	return foe.get_index() != -1 and horde.status.ice.is_frozen(foe.get_index())


## The nearest enemy that can be iced now, or null.
func find_warm(place: Vector3, reach: float, skip: Dictionary) -> Foe:
	if not _has_room():
		return null
	var best: Foe = null
	var best_distance: float = INF
	for foe in LightningTargets.around(horde, place, reach):
		var distance: float = foe.get_position().distance_squared_to(place)
		if distance < best_distance and not skip.has(foe.get_key()) and horde.status.ice.can_ice(foe):
			best = foe
			best_distance = distance
	return best


## An arc with ice in it has reached `foe`.
func pass_on(from: Vector3, foe: Foe) -> void:
	var to: Vector3 = foe.get_position()
	LightningBolts.draw(horde, from + _CHEST, to + _CHEST, 0.4, 0.3, 0.6, TINT)
	if not foe.is_alive() or not _has_room() or not ice_over(foe, FREEZE_TIME):
		return
	_recent.append(Engine.get_physics_frames())
	iced_count += 1


## Freezes an enemy, or makes a big one Brittle, and shows it.
func ice_over(foe: Foe, seconds: float, ignores_limit: bool = false) -> bool:
	var ice: IceRules = horde.status.ice
	var index: int = foe.get_index()
	var is_iced: bool = ice.freeze(index, seconds, ignores_limit) if index != -1 else ice.freeze_boss(foe.get_boss(), seconds)
	if is_iced:
		IceSpikes.ring(horde, foe.get_position(), 0.55, 0.7, 0.35)
		FrostFx.chips(horde, foe.get_position() + _CHEST)
	return is_iced


func start_storm(seconds: float, power: float) -> void:
	_storm_left = seconds
	_storm_power = power


func is_storming() -> bool:
	return _storm_left > 0.0


func _has_room() -> bool:
	return _recent.size() < (_STORM_PER_SECOND if is_storming() else PER_SECOND)


func _step(delta: float) -> void:
	var now: int = Engine.get_physics_frames()
	while not _recent.is_empty() and now - _recent[0] >= Engine.physics_ticks_per_second:
		_recent.pop_front()
	if _storm_left <= 0.0:
		return
	_storm_left -= delta
	if now % _STORM_BEAT != 0:
		return
	var shock: ShockRules = horde.status.shock
	for index in horde.status.ice.frozen:
		if index < horde.get_count() and horde.status.ice.is_frozen(index) and not shock.is_shocked(index):
			shock.shock(index, _STORM_CHARGE, _storm_power)
