extends Ability
## The Open Armory (World Cut: Void + Blade). Twelve small tears open in an
## arch behind the player and a sword slides out of each. They fly at twelve
## different enemies, pin the normal ones for a second and are pulled
## straight back to the player. See ArmoryVolley.
##
## With fewer enemies than swords, the tough ones take up to four each. The
## swords left over stay in their tears.
##
## Values read from the data file: damage, cooldown, range, swords, pin
## (seconds), back (share of the damage on the way back), status_time,
## status_power.

const _FORCE: float = 1.5
const _MOST_IN_ONE: int = 4


func _activate() -> bool:
	var targets: Array[Foe] = _find_targets(int(value("swords", 12.0)))
	if targets.is_empty():
		return false
	var volley: ArmoryVolley = ArmoryVolley.new()
	volley.player = player
	volley.targets = targets
	volley.swords = int(value("swords", 12.0))
	volley.pin_time = value("pin", 1.0)
	volley.cutter = self
	volley.make_cut = _make_cut
	Level.of(self).add_child(volley)
	return true


func _make_cut(is_way_back: bool) -> HitInfo:
	var share: float = value("back", 0.6) if is_way_back else 1.0
	return make_hit(HitInfo.Kind.CUT, value("damage") * share, _FORCE)


## Tough ones first, then the nearest.
func _find_targets(most: int) -> Array[Foe]:
	var horde: HordeSim = HordeSim.find(self)
	var tough: Array[Foe] = []
	var others: Array[Foe] = []
	for foe in LightningTargets.around(self, global_position, value("range", 16.0)):
		if foe.get_index() == -1 or horde.is_agent_heavy(foe.get_index()):
			tough.append(foe)
		else:
			others.append(foe)
	var here: Vector3 = global_position
	var is_nearer: Callable = func(a: Foe, b: Foe) -> bool:
		return a.get_position().distance_squared_to(here) < b.get_position().distance_squared_to(here)
	tough.sort_custom(is_nearer)
	others.sort_custom(is_nearer)
	var found: Array[Foe] = tough + others
	found.resize(mini(found.size(), most))
	for again in _MOST_IN_ONE - 1:
		for foe in tough:
			if found.size() < most:
				found.append(foe)
	return found
