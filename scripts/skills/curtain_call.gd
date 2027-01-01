extends ManualSkill
## Curtain Call, the class skill of the Bloodgrip line. Bleeding enemies in
## view are lifted on strings, left half and right half, and clapped
## together on the line the player aims at. See Curtain.
##
## With nothing Bleeding it takes the nearest few in view instead, and
## wounds them first.
##
## Values read from the data file: cooldown, damage, range, bodies (the most
## it lifts), weak_bodies (how many when nothing Bleeds), splash.
##
## With the "encore" trait it claps twice. With the "tyrant_of_flesh" trait
## it also makes puppets of the three toughest heavy enemies in view.

const _CLAP_FORCE: float = 5.0
const _MOST_TOUGHS: int = 5
const _PUPPETS: int = 3
const _PUPPET_TIME: float = 5.0
const _PUPPET_FORCE: float = 13.0
const _PUPPET_SHARE: float = 0.6
const _PUPPET_REACH: float = 2.0


func _on_pressed() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	var in_view: Array[int] = _find_in_view(horde)
	var bodies: Array[int] = _pick_bleeding(horde, in_view)
	if bodies.size() < 2:
		bodies = _wound_nearest(horde, in_view)
	var has_puppets: bool = player.traits.has(&"tyrant_of_flesh") and _seize(horde, in_view)
	if bodies.is_empty() and not has_puppets:
		return
	start_cooldown()
	Sfx.play(&"grasp", 0.0)
	if bodies.is_empty():
		return
	var curtain: Curtain = Curtain.new()
	curtain.origin = player.global_position
	curtain.way = SkillAim.get_flat_direction(player)
	curtain.length = value("range", 24.0)
	curtain.bodies = bodies
	curtain.toughs = _find_toughs(horde, in_view)
	curtain.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), _CLAP_FORCE)
	curtain.splash = value("splash", 1.6)
	curtain.encores = int(player.traits.has(&"encore"))
	Level.of(self).add_child(curtain)


## The swarm enemies on the screen and in range, nearest first.
func _find_in_view(horde: HordeSim) -> Array[int]:
	var camera: Camera3D = player.get_viewport().get_camera_3d()
	var found: Array[int] = []
	for index in horde.query_circle(player.global_position, value("range", 24.0)):
		if camera == null or camera.is_position_in_frustum(horde.get_agent_position(index) + Vector3.UP):
			found.append(index)
	var here: Vector3 = player.global_position
	found.sort_custom(func(a: int, b: int) -> bool: return here.distance_squared_to(horde.get_agent_position(a)) < here.distance_squared_to(horde.get_agent_position(b)))
	return found


func _pick_bleeding(horde: HordeSim, in_view: Array[int]) -> Array[int]:
	var bodies: Array[int] = []
	for index in in_view:
		if bodies.size() >= int(value("bodies", 40.0)):
			break
		if horde.agents.wounds[index] > 0 and _can_lift(horde, index):
			bodies.append(horde.agents.serials[index])
	return bodies


func _wound_nearest(horde: HordeSim, in_view: Array[int]) -> Array[int]:
	var bodies: Array[int] = []
	for index in in_view:
		if bodies.size() >= int(value("weak_bodies", 12.0)):
			break
		if _can_lift(horde, index):
			horde.wounds.open(index, 1, value("damage") * 0.5)
			bodies.append(horde.agents.serials[index])
	return bodies


func _can_lift(horde: HordeSim, index: int) -> bool:
	return not horde.is_agent_heavy(index) and horde.agents.throw_marks[index] & ForceThrows.Mark.CARRIED == 0 and not horde.bodies.has(index, HordeBodies.Flag.STANDING)


## The Bleeding enemies that are too heavy to lift, bosses first.
func _find_toughs(horde: HordeSim, in_view: Array[int]) -> Array[Prey]:
	var toughs: Array[Prey] = []
	for enemy in Hits.get_big_enemies(self):
		if enemy.status.wounds > 0 and enemy.get_flat_distance_to(player.global_position) < value("range", 24.0):
			toughs.append(Prey.of_boss(self, enemy))
	for index in in_view:
		if toughs.size() >= _MOST_TOUGHS:
			break
		if horde.is_agent_heavy(index) and horde.agents.wounds[index] > 0 and not Puppet.is_puppet(horde.agents.serials[index]):
			toughs.append(Prey.of_index(horde, index))
	return toughs


## Puts strings on the toughest heavy enemies in view.
func _seize(horde: HordeSim, in_view: Array[int]) -> bool:
	var heavy: Array[int] = in_view.filter(func(index: int) -> bool: return horde.is_agent_heavy(index) and horde.agents.throw_marks[index] == 0 and not Puppet.is_puppet(horde.agents.serials[index]))
	heavy.sort_custom(func(a: int, b: int) -> bool: return horde.get_agent_health(a) > horde.get_agent_health(b))
	for index in heavy.slice(0, _PUPPETS):
		var puppet: Puppet = Puppet.new()
		puppet.serial = horde.agents.serials[index]
		puppet.time_left = _PUPPET_TIME
		puppet.reach = _PUPPET_REACH
		puppet.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _PUPPET_SHARE, _PUPPET_FORCE)
		Level.of(self).add_child(puppet)
	return not heavy.is_empty()
