class_name StormLegionRule
extends TraitRule
## The rule of the Storm Legion Fusion (Lightning + Necromancy). Runs while
## the player has the "storm_legion" trait. See LightningRules.
##
## The player's lightning wakes an open grave within REACH of where it
## strikes, at most one every half second. The summon climbs out for free
## and is Galvanized. See Galvanized.
##
##   var rule: StormLegionRule = StormLegionRule.of(self)
##   rule.wake(grave)              wakes one now, whatever the limit says
##   rule.wake_near(place, 6.0)    every grave in a circle
##   rule.galvanized.charge(summon, 5.0)

const REACH: float = 2.0
const REST: float = 0.5
## A grave whose unit is all on its feet gives a passing body instead, for
## this many seconds.
const PASSING_TIME: float = 8.0
const SOURCE: StringName = &"storm_legion"
const _MOST_NOTED: int = 8

static var _current: StormLegionRule

var galvanized: Galvanized
## Counted for tests.
var woken_count: int = 0

var _army: ArmySim
var _places: Array[Vector3] = []
var _rest: float = 0.0


## Null without the Fusion.
static func of(_source: Node) -> StormLegionRule:
	return _current if is_instance_valid(_current) and _current.galvanized != null else null


func _on_horde_ready() -> void:
	_army = ArmySim.find(self)
	if _army == null:
		return
	_current = self
	galvanized = Galvanized.new()
	galvanized.army = _army
	_army.add_child(galvanized)
	horde.status.shock.struck.connect(_on_struck)
	horde.status.shock.landed.connect(_note)


func _end() -> void:
	if galvanized == null:
		return
	horde.status.shock.struck.disconnect(_on_struck)
	horde.status.shock.landed.disconnect(_note)
	if is_instance_valid(galvanized):
		galvanized.let_all_go()
		galvanized.queue_free()


func _on_struck(place: Vector3, _hit: HitInfo) -> void:
	_note(place)


func _note(place: Vector3) -> void:
	if _rest <= 0.0 and _places.size() < _MOST_NOTED:
		_places.append(place)


func _step(delta: float) -> void:
	_rest -= delta
	if _places.is_empty():
		return
	for place in _places:
		var grave: Grave = _army.graves.find_nearest(place, REACH)
		if grave != null and wake(grave) != null:
			_rest = REST
			break
	_places.clear()


func wake_near(place: Vector3, radius: float) -> int:
	var count: int = 0
	for grave in _army.graves.find_near(place, radius):
		count += int(wake(grave) != null)
	return count


## Whoever fell here climbs out, or whoever is missing. If nobody is, one of
## the passing dead does. Null when the army has no room.
func wake(grave: Grave) -> Summon:
	if _army.get_count() >= ArmySim.MAX_BODIES or not grave.is_open():
		return null
	var unit: int = grave.unit
	if unit < 0 or _army.recruiter.count_missing(unit) == 0:
		unit = _army.recruiter.pick_next()
	var summon: Summon = null
	if unit >= 0 and _army.count_standing() < ArmySim.MAX_STANDING:
		summon = _army.raise_next(unit, grave)
	else:
		summon = _army.raise_passing(grave.position, PASSING_TIME, SOURCE)
		if summon != null:
			_army.graves.use(grave)
	if summon == null:
		return null
	woken_count += 1
	galvanized.charge(summon, Galvanized.SECONDS + Summon.RISE_TIME)
	LightningFx.burst(_army, grave.position, 1.5)
	LightningBolts.draw(_army, grave.position, grave.position + Vector3(randf_range(-0.6, 0.6), 4.0, randf_range(-0.6, 0.6)), 0.5, 0.3, 0.8, LightningBolts.COLD)
	GraveFlash.spawn(Level.of(_army), grave.position, 1.8, 0.4)
	Sfx.play(&"bolt", -8.0)
	return summon
