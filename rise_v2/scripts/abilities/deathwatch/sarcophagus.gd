extends Ability
## Sarcophagus (Necromancy, with the Deathwatch Fusion). A stone coffin slams
## shut around the toughest enemy nearby, or around five normal ones. Each blow
## the player takes is dealt inside it as well. Then the lid flies off into the
## crowd. A boss is not shut in and is struck by the lid. See StoneCoffin.
##
## Values read from the data file: cooldown, damage (of one blow inside), lid
## (damage of the lid), time, heavy_time, reach, most (normal enemies inside).

const _GROUP_REACH: float = 2.6
const _LID_FORCE: float = 14.0


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	var here: Vector3 = player.global_position
	var reach: float = value("reach", 10.0)
	var target: Foe = LightningTargets.toughest(self, here, reach)
	if target == null:
		return false
	var coffin: StoneCoffin = StoneCoffin.new()
	coffin.player = player
	coffin.make_blow = _make_blow
	coffin.make_lid = _make_lid
	coffin.left = value("time", 3.0)
	var place: Vector3 = target.get_position()
	if target.get_boss() != null:
		coffin.boss = target
		place = here + SkillAim.get_flat_direction(player).cross(Vector3.UP) * 1.6
	elif horde.is_agent_heavy(target.get_index()):
		coffin.inside = [target]
		coffin.left = value("heavy_time", 1.5)
		coffin.size = horde.enemy_types[horde.agents.type_ids[target.get_index()]].body_scale
	else:
		var group: Vector3 = RiftSpots.find_group(horde, here, 0.0, reach)
		place = group if group.is_finite() else place
		for serial in horde.bodies.force.pick_light(place, scaled_area(_GROUP_REACH), int(value("most", 5.0))):
			coffin.inside.append(Foe.from_swarm(horde, horde.agents.find(serial)))
		if coffin.inside.is_empty():
			coffin.free()
			return false
	Level.of(self).add_child(coffin)
	coffin.global_position = RiftSpots.on_floor(horde, place)
	return true


func _make_blow(is_heavy: bool) -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * (2.0 if is_heavy else 1.0), 0.0)
	hit.is_secondary = true
	return hit


func _make_lid() -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("lid", 40.0), _LID_FORCE)
	hit.throws = true
	hit.lift = 0.35
	hit.impact_damage = hit.damage * 0.3
	return hit
