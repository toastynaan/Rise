extends Ability
## Zero Gravity (Gravity). Lifts the nearest enemy off the ground, lets it float for a
## moment and slams it down.
##
##   zero_gravity.tres   its numbers, upgrades and forms
##   float_grab.gd       one enemy on its way up and down
##
## Values read from the data file: damage (of the slam), cooldown, count (enemies
## lifted), radius (how far around the slam it hurts others. 0 is only the enemy
## itself), range, float (seconds in the air), height, slams (how often each one is
## slammed).
##
## Big enemies and bosses are too heavy to lift. If nobody else is near, the strongest
## is pressed into the ground where it stands.

const _MOST: int = 24


## Extra projectiles are further enemies.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return false
	var own: int = int(value("count", 1.0))
	var taken: Array[int] = _pick(horde, mini(own + get_extra_count(), _MOST))
	for n in taken.size():
		set_share(n, own)
		var grab: FloatGrab = FloatGrab.new()
		grab.serial = taken[n]
		grab.seconds = value("float", 0.9)
		grab.height = value("height", 2.4)
		grab.damage = _make_slam().damage
		grab.radius = scaled_area(value("radius"))
		grab.slams = int(value("slams", 1.0))
		grab.source = definition.id
		Level.of(self).add_child(grab)
	shot_share = 1.0
	if taken.is_empty():
		return _press()
	Sfx.play(&"grasp", -4.0)
	return true


## The nearest light enemies that stand on the ground.
func _pick(horde: HordeSim, count: int) -> Array[int]:
	var taken: Array[int] = []
	for serial in horde.bodies.force.pick_light(global_position, value("range", 9.0), horde.get_count()):
		if taken.size() >= count:
			break
		var flags: int = horde.agents.body_flags[horde.agents.find(serial)]
		if flags & (HordeBodies.Flag.FLYING | HordeBodies.Flag.HANGING | HordeBodies.Flag.STANDING) == 0:
			taken.append(serial)
	return taken


func _press() -> bool:
	var foes: Array[Foe] = Foe.toughest(self, global_position, value("range", 9.0), 1)
	if foes.is_empty():
		return false
	var index: int = foes[0].get_index()
	var horde: HordeSim = HordeSim.find(self)
	if index != -1 and not horde.is_agent_heavy(index):
		return false
	foes[0].strike(_make_slam(), Vector3.ZERO)
	FloatGrab.show_slam(self, foes[0].get_position(), 1.2 * foes[0].get_body_scale())
	return true


func _make_slam() -> HitInfo:
	return make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
