class_name WaterMove
extends Ability
## What all Water moves share: what water does to a body, and what ice does.
##
##   water   pushes. It throws whom it kills, but the body stays in one piece
##   ice     chills or freezes. Whom it kills can break apart: the Frozen always do,
##           the Chilled about half of the time
##
## A move is water until one of its forms turns it to ice. That form sets these in
## the data file, and every hit of the move follows:
##   iced           1: its hits chill. 2: its hits freeze. The numbers of Status.Kind
##   status_time    seconds that lasts
##   status_power   the share of speed that a chill takes

const _LIFT: float = 0.5
const _THROW_IMPACT: float = 0.3


func make_hit(kind: HitInfo.Kind, damage: float, force: float) -> HitInfo:
	return _wet_or_cold(super(kind, damage, force))


func make_lasting_hit(kind: HitInfo.Kind, damage: float, force: float) -> HitInfo:
	return _wet_or_cold(super(kind, damage, force))


## A hit that throws light enemies through the air. `lift` is how much goes up.
func make_throw(damage: float, force: float, lift: float) -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, damage, force)
	hit.throws = true
	hit.lift = lift
	hit.impact_damage = hit.damage * _THROW_IMPACT
	return hit


func is_ice() -> bool:
	return is_on("iced")


## Where the hand is, a little in front of the chest.
func get_hand(way: Vector3) -> Vector3:
	return player.global_position + Vector3.UP * 1.2 + way * 0.5


## The flat way to a place. The way the player faces when they stand on it.
func get_way_to(place: Vector3) -> Vector3:
	var way: Vector3 = (place - global_position).slide(Vector3.UP)
	if way.length_squared() < 0.001:
		return player.get_facing_direction()
	return way.normalized()


func _wet_or_cold(hit: HitInfo) -> HitInfo:
	if is_ice():
		hit.is_ice = true
		add_status(hit, int(value("iced")) as Status.Kind, value("status_time", 2.0), value("status_power", 0.35))
	else:
		hit.keeps_whole = true
		hit.lift = _LIFT
	return hit
