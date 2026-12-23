class_name ArmyRecruiter
extends RefCounted
## Decides which fallen summon is raised next, what it costs and where it
## climbs out of the floor.
##
## Owned by ArmySim. Each raise ability reports how many summons it keeps
## (set_need) and asks try_raise(). With fewer than five summons standing,
## the cheapest missing one is raised first. After that the most expensive
## is, and the others wait while the Souls for it add up.
##
## Traits handled here:
##   master_of_the_dead   raising the fallen costs half
##   bloodbound           what the Souls do not cover is paid with health, at
##                        most once every two seconds

const MAX_KNIGHTS: int = 3
const _SMALL_ARMY: int = 5
## Graves further than this from the player are not used.
const _GRAVE_RANGE: float = 15.0
## Bloodbound: the share of full health that stands in for one Soul, and the
## ticks between two such payments.
const _HEALTH_PER_SOUL: float = 0.0075
const _BLOOD_TICKS: int = 120

## Summons that cost nothing, per Unit. New ones from upgrades come this
## way.
var free_raises: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])

## How many of each Unit the player should have, and the Souls for one.
var _caps: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
var _costs: PackedInt32Array = PackedInt32Array([3, 4, 20, 6])
var _army: ArmySim
var _next_blood_tick: int = 0
var _is_paid_in_blood: bool = false


func _init(army: ArmySim) -> void:
	_army = army


func set_need(unit: int, cap: int, cost: int) -> void:
	_caps[unit] = cap
	_costs[unit] = cost


## How many of a unit have fallen and are not back yet.
func count_missing(unit: int) -> int:
	return maxi(_caps[unit] - _army.count_of(unit), 0)


## The Souls one costs now. `share` below 1 is a discount.
func get_cost(unit: int, share: float = 1.0) -> int:
	if _army.has_trait(&"master_of_the_dead"):
		share *= 0.5
	return ceili(_costs[unit] * share)


## Raises one missing summon, if it is this unit's turn and the player can
## pay. Returns the summon or null.
func try_raise(unit: ArmySim.Unit) -> Summon:
	if count_missing(unit) == 0 or _army.count_standing() >= ArmySim.MAX_STANDING:
		return null
	if free_raises[unit] > 0:
		free_raises[unit] -= 1
		return _army.raise_next(unit)
	if unit != pick_next() or not pay(get_cost(unit)):
		return null
	var summon: Summon = _army.raise_next(unit)
	show_price(summon)
	return summon


## Pays for one of the fallen, with Souls or, for a Bloodbound player who
## has run out, with health. Returns false if neither will do.
func pay(cost: int) -> bool:
	_is_paid_in_blood = false
	var souls: Souls = _army.player.souls
	if souls.spend_on_dead(cost):
		return true
	var tick: int = Engine.get_physics_frames()
	if not _army.has_trait(&"bloodbound") or tick < _next_blood_tick:
		return false
	var held: int = souls.get_for_dead()
	var price: float = (cost - held) * _HEALTH_PER_SOUL * _army.player.health.max_health
	if _army.player.blood.pay(price) < 1.0:
		return false
	souls.spend(held)
	_next_blood_tick = tick + _BLOOD_TICKS
	_is_paid_in_blood = true
	return true


## The player's blood runs to a summon that was just paid for with it.
func show_price(summon: Summon) -> void:
	if not _is_paid_in_blood or summon == null:
		return
	_is_paid_in_blood = false
	var from: Vector3 = _army.player.global_position + Vector3.UP * 1.1
	BloodFx.tendril(_army, from, summon.position + Vector3.UP * 0.15, 0.14)
	BloodFx.ring(_army, summon.position, 1.1 * summon.size)
	SpilledBlood.of(_army).spill(summon.position, 0.6)


## The unit whose turn it is, or -1 when nobody is missing.
func pick_next() -> int:
	var wants_cheap: bool = _army.count_standing() < _SMALL_ARMY
	var best: int = -1
	for unit in ArmySim.UNIT_COUNT:
		if count_missing(unit) == 0:
			continue
		if best == -1 or (_costs[unit] < _costs[best]) == wants_cheap:
			best = unit
	return best


## Raises a summon at `place` from a grave whose bones were carried there.
## It costs the usual Souls. Returns null if nobody is missing or there are
## too few Souls.
func raise_from_bones(grave: Grave, place: Vector3) -> Summon:
	var unit: int = grave.unit
	if unit < 0 or count_missing(unit) == 0:
		unit = pick_next()
	if unit < 0 or _army.count_standing() >= ArmySim.MAX_STANDING:
		return null
	if free_raises[unit] > 0:
		free_raises[unit] -= 1
	elif not pay(get_cost(unit)):
		return null
	var summon: Summon = _army.raise(unit, place, pick_kind(unit, grave))
	show_price(summon)
	return summon


## The body that climbs out of a grave: an Undead Knight from a great one.
func pick_kind(unit: int, grave: Grave) -> int:
	if unit == ArmySim.Unit.WARRIOR and grave.is_great and _army.count_kind(ArmySim.Kind.KNIGHT) < MAX_KNIGHTS:
		return ArmySim.Kind.KNIGHT
	return unit


## The open grave closest to the thickest group, or null. Great graves
## are kept for warriors, who come out of them as knights.
func pick_grave(unit: int) -> Grave:
	var best: Grave = null
	var best_score: float = INF
	var heart: Vector3 = _army.crowd if _army.crowd.is_finite() else _army.player.global_position
	for grave in _army.graves.find_near(_army.player.global_position, _GRAVE_RANGE):
		var score: float = grave.position.distance_to(heart)
		if grave.is_great:
			score += -100.0 if unit == ArmySim.Unit.WARRIOR else 100.0
		if score < best_score:
			best_score = score
			best = grave
	return best


## Open ground a few steps from the player.
func pick_spot() -> Vector3:
	var origin: Vector3 = _army.player.global_position
	var nav: NavGrid = _army.horde.nav
	for attempt in 6:
		var angle: float = randf() * TAU
		var spot: Vector3 = origin + Vector3(cos(angle), 0.0, sin(angle)) * randf_range(2.0, 4.0)
		if nav.is_walkable_at(spot):
			spot.y = nav.height_at(spot)
			return spot
	return origin
