extends Ability
## Horizontal Gravity (Gravity). Turns gravity sideways for the nearest enemy: it falls
## away from the player, faster and faster, into whoever is behind it.
##
##   horizontal_gravity.tres   its numbers, upgrades and forms
##   sideways_fall.gd          one enemy that falls
##
## Values read from the data file: damage, cooldown, count (enemies it turns), pierce
## (enemies each one falls into), distance, range, wall (how many times as hard one
## that meets a wall hurts those around. 0 is off), one_way (1: all fall the same way).
##
## Big enemies and bosses are too heavy. If nobody else is near, the strongest is
## pushed back where it stands.

const _MOST: int = 24
const _BIG_PUSH: float = 9.0
const _GROUP_RADIUS: float = 3.5


## Extra projectiles are further enemies.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return false
	var own: int = int(value("count", 1.0))
	var taken: Array[int] = _pick(horde, mini(own + get_extra_count(), _MOST))
	if taken.is_empty():
		return _push_big(horde)
	var shared: Vector3 = _get_way_to(_find_goal(horde, taken[0]))
	for n in taken.size():
		set_share(n, own)
		var way: Vector3 = shared
		if not is_on("one_way"):
			way = _get_way_to(horde.get_agent_position(horde.agents.find(taken[n])))
		var fall: SidewaysFall = SidewaysFall.new()
		fall.serial = taken[n]
		fall.way = way
		fall.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 5.0)
		fall.pierce = int(value("pierce", 1.0))
		fall.distance = value("distance", 10.0)
		fall.wall_scale = value("wall")
		Level.of(self).add_child(fall)
	shot_share = 1.0
	Sfx.play(&"grasp", -3.0)
	return true


func _pick(horde: HordeSim, count: int) -> Array[int]:
	var taken: Array[int] = []
	for serial in horde.bodies.force.pick_light(global_position, value("range", 9.0), horde.get_count()):
		if taken.size() >= count:
			break
		var flags: int = horde.agents.body_flags[horde.agents.find(serial)]
		if flags & (HordeBodies.Flag.FLYING | HordeBodies.Flag.HANGING | HordeBodies.Flag.STANDING) == 0:
			taken.append(serial)
	return taken


## With Tilted World everybody falls toward the thickest group.
func _find_goal(horde: HordeSim, first: int) -> Vector3:
	var goal: Vector3 = Targeting.NONE
	if is_on("one_way"):
		goal = Targeting.densest(self, global_position, value("range", 9.0) * 1.5, _GROUP_RADIUS)
	if not Targeting.found(goal):
		goal = horde.get_agent_position(horde.agents.find(first))
	return goal


func _get_way_to(place: Vector3) -> Vector3:
	var way: Vector3 = (place - global_position).slide(Vector3.UP)
	if way.length_squared() < 0.01:
		return player.get_facing_direction()
	return way.normalized()


func _push_big(horde: HordeSim) -> bool:
	var foes: Array[Foe] = Foe.toughest(self, global_position, value("range", 9.0), 1)
	if foes.is_empty() or (foes[0].get_boss() == null and not horde.is_agent_heavy(foes[0].get_index())):
		return false
	var way: Vector3 = _get_way_to(foes[0].get_position())
	foes[0].strike(make_hit(HitInfo.Kind.BLUNT, value("damage"), _BIG_PUSH), way)
	AirRings.open(self, foes[0].get_position() + Vector3.UP * 1.2, way, 0.5, 1.9, 0.34)
	Sfx.play(&"impact", -7.0)
	return true
