extends Ability
## The Long March (Rift Legion: Void + Necromancy). A rift opens in one wall.
## Eight of the passing dead walk out in single file, cross the room through
## the thickest group and leave through the opposite wall. Whoever they take
## hold of leaves with them. See DeadFile.
##
## It waits until the army has room for all eight.
##
## Values read from the data file: damage (on those they trample), cooldown,
## range, dead (how many), force.

const _GROUP_RADIUS: float = 3.5
const _WAYS: int = 8
const _FURTHEST: float = 16.0
const _LEAST_LENGTH: float = 7.0
const _STEP: float = 0.5
const _HALF_WIDTH: float = 1.6
## A line close to the player is worth this many enemies less.
const _TOO_CLOSE: float = 2.0
const _CLOSE_COST: int = 6


func _activate() -> bool:
	var army: ArmySim = ArmySim.find(self)
	var horde: HordeSim = HordeSim.find(self)
	var dead: int = int(value("dead", 8.0))
	if army == null or horde == null or army.get_count() + dead > ArmySim.MAX_BODIES:
		return false
	var crowd: Vector3 = Targeting.densest(self, global_position, value("range", 16.0), _GROUP_RADIUS)
	if not Targeting.found(crowd):
		return false
	var line: PackedVector3Array = _find_line(horde, crowd)
	if line.is_empty():
		return false
	var file: DeadFile = DeadFile.new()
	file.army = army
	file.from = line[0]
	file.to = line[1]
	file.count = dead
	file.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 4.0))
	Level.of(self).add_child(file)
	return true


## From wall to wall through the group, where most enemies stand in the way.
func _find_line(horde: HordeSim, crowd: Vector3) -> PackedVector3Array:
	var best: PackedVector3Array = PackedVector3Array()
	var most: int = -1000
	for n in _WAYS:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, PI * n / _WAYS)
		var from: Vector3 = _find_wall(horde, crowd, -way)
		var to: Vector3 = _find_wall(horde, crowd, way)
		if from.distance_to(to) < _LEAST_LENGTH:
			continue
		var count: int = 0
		for index in horde.query_circle((from + to) * 0.5, from.distance_to(to) * 0.5):
			count += int(Hits.distance_to_line(horde.agents.positions[index], from, to) <= _HALF_WIDTH)
		if Hits.distance_to_line(player.global_position, from, to) < _TOO_CLOSE:
			count -= _CLOSE_COST
		if count > most:
			most = count
			best = PackedVector3Array([from, to])
	return best


## The last open floor that way.
func _find_wall(horde: HordeSim, from: Vector3, way: Vector3) -> Vector3:
	var last: Vector3 = from
	for n in range(1, int(_FURTHEST / _STEP) + 1):
		var next: Vector3 = from + way * _STEP * n
		if not horde.nav.is_walkable_at(next) or absf(horde.nav.height_at(next) - horde.nav.height_at(last)) > 1.0:
			break
		last = next
	return RiftSpots.on_floor(horde, last)
