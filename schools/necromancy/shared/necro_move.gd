class_name NecroMove
extends Ability
## What the Necromancy moves that throw or raise bones share. The three that raise
## the dead are built on RaiseSummons instead.


## Where a shot leaves the player: in front of the chest, `aside` meters to the right.
func get_hand(way: Vector3, aside: float = 0.25) -> Vector3:
	return player.global_position + Vector3.UP * 1.3 + way * 0.55 + way.cross(Vector3.UP) * aside


## The flat way to a place. The way the player faces when they stand on it.
func get_way_to(place: Vector3) -> Vector3:
	var way: Vector3 = (place - global_position).slide(Vector3.UP)
	if way.length_squared() < 0.001:
		return player.get_facing_direction()
	return way.normalized()


## The nearest enemies within `reach`, each once. Empty when nobody is there.
func pick_foes(count: int, reach: float) -> Array[Foe]:
	var found: Array[Foe] = []
	var skip: Dictionary = {}
	for n in count:
		var foe: Foe = LightningTargets.nearest(self, global_position, reach, skip)
		if foe == null:
			break
		skip[foe.get_key()] = true
		found.append(foe)
	return found


static func get_chest(foe: Foe) -> Vector3:
	return foe.get_position() + Vector3.UP * 1.05 * foe.get_body_scale()
