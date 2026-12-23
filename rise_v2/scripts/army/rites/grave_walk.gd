class_name GraveWalk
extends ArmyRite
## Grave Walk, a passive. Running over a grave raises its summon on the
## spot for half the Souls, at most once every three seconds. A grave
## nobody fell in raises whoever is missing.

const _REACH: float = 1.3
const _EVERY: float = 3.0
const _PRICE: float = 0.5

var _wait: float = 0.0


func step(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	if _wait > 0.0 or not army.has_trait(&"grave_walk"):
		return
	var grave: Grave = army.graves.find_nearest(army.player.global_position, _REACH)
	if grave == null:
		return
	var unit: int = grave.unit
	if unit < 0 or army.recruiter.count_missing(unit) == 0:
		unit = army.recruiter.pick_next()
	if unit < 0 or army.count_standing() >= ArmySim.MAX_STANDING:
		return
	if not army.recruiter.pay(army.recruiter.get_cost(unit, _PRICE)):
		return
	_wait = _EVERY
	army.recruiter.show_price(army.raise_next(unit, grave))
	GraveFlash.spawn(Level.of(army), grave.position, 1.8, 0.8)
