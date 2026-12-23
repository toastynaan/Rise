class_name FarSide
extends ArmyOrder
## Keeps single summons where an ability has sent them, for a few seconds.
## They fight there and do not walk home. Used by Crossing Swords, whose
## warriors stay behind the crowd.
##
##   FarSide.of(army).post(summon, place, 3.0)

## By summon: the place, and the seconds left.
var _places: Dictionary = {}
var _times: Dictionary = {}


## The army's own FarSide. Only Command is more important.
static func of(owner_army: ArmySim) -> FarSide:
	for order in owner_army.orders:
		if order is FarSide:
			return order as FarSide
	var made: FarSide = FarSide.new(owner_army)
	owner_army.orders.insert(1, made)
	return made


func post(summon: Summon, place: Vector3, seconds: float) -> void:
	_places[summon] = place
	_times[summon] = seconds


func is_active() -> bool:
	return not _places.is_empty()


func step(delta: float) -> void:
	for summon: Summon in _places.keys():
		_times[summon] -= delta
		if _times[summon] <= 0.0 or not summon.is_alive():
			_places.erase(summon)
			_times.erase(summon)


func get_place(summon: Summon) -> Vector3:
	return _places.get(summon, Vector3.INF)
