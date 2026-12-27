extends Ability
## Ice Prison (Frost). Bars of ice close around the toughest enemy nearby.
## The prison itself is IcePrison.
##
## Values read from the data file: damage, cooldown, range, reach, hold,
## store (share of damage the ice stores), cells (how many prisons), and
##   bars      1 if the bars fly outward when they break
##   icicles   how many each prison may fire
##   coffin    1 if the stored damage strikes everyone near
##   oubliette how many around it sink and fall on the prisoner (Oubliette,
##             with Frozen Dimension)
##   perch     seconds the player can stand on it (The Perch, with White
##             Crane). See Perch
##   sentence  1 if the ice stores the barrier's answers (Shared Sentence,
##             with Hollow Ice)

const _BAR_SHARE: float = 0.6
const _ICICLE_SHARE: float = 0.6
const _ICICLE_FREEZE: float = 2.0
## How big a prison is that is not alone.
const _SMALL_CELL: float = 0.7
## Tough enemies looked through for one that can turn Brittle now.
const _LOOKED_AT: int = 6


## Extra projectiles are further prisons.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var own: int = maxi(int(value("cells", 1.0)), 1)
	var chosen: Array[Foe] = _choose(own + get_extra_count())
	if chosen.is_empty():
		return false
	for n in chosen.size():
		set_share(n, own)
		if n == 0 and own == 1:
			_close_on(chosen[n], 1.0)
		else:
			_close_on(chosen[n], _SMALL_CELL)
	shot_share = 1.0
	return true


## The toughest first, but those whose ice broke a moment ago last.
func _choose(count: int) -> Array[Foe]:
	var ice: IceRules = IceRules.find(self)
	var ready: Array[Foe] = []
	var others: Array[Foe] = []
	for foe in Foe.toughest(self, global_position, value("range", 13.0), count + _LOOKED_AT):
		if ice != null and ice.can_ice(foe):
			ready.append(foe)
		else:
			others.append(foe)
	ready.append_array(others)
	return ready.slice(0, count)


func _close_on(foe: Foe, size: float) -> void:
	var prison: IcePrison = IcePrison.new()
	prison.foe = foe
	prison.size = size
	prison.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	prison.hit.status = Status.Kind.CHILLED
	prison.hit.status_power = 0.4
	prison.hold_time = value("hold", 3.0) * get_hold_scale()
	prison.reach = scaled_area(value("reach", 1.5))
	prison.store_share = value("store", 0.3)
	prison.is_coffin = is_on("coffin")
	if is_on("bars"):
		prison.bar_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _BAR_SHARE, 4.0)
		prison.bar_hit.status = Status.Kind.CHILLED
		prison.bar_hit.status_power = 0.5
	prison.icicles = int(value("icicles"))
	if prison.icicles > 0:
		prison.icicle_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _ICICLE_SHARE, 2.0)
		prison.icicle_hit.status = Status.Kind.FROZEN
		prison.icicle_hit.status_time = _ICICLE_FREEZE * get_hold_scale()
	prison.release(self)
	if is_on("perch") and get_parent() == player.loadout and Perch.find(self) == null:
		var perch: Perch = Perch.new()
		perch.prison = prison
		perch.stand_time = value("perch")
		prison.add_child(perch)
	if is_on("sentence"):
		var sentence: SharedSentence = SharedSentence.new()
		sentence.prison = prison
		prison.add_child(sentence)
	if is_on("oubliette"):
		Oubliette.sink(self, foe, int(value("oubliette")))
