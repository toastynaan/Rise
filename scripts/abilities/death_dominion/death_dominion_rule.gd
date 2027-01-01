class_name DeathDominionRule
extends TraitRule
## The rule of the Death Dominion Fusion (Soul + Necromancy). Runs while
## the player has the "death_dominion" trait. See SoulRules.
##
## Every fifth soul of a Marked enemy flies into a summon within 10 m and
## makes it a wraith for ten seconds. With no summon near, the dead enemy
## stands up as a wraith itself. In a Long Shadow it is every third soul.
## See Wraiths.
##
## Kills by enemies that got up and by shadows (QUIET) raise nothing.
##
##   var rule: DeathDominionRule = DeathDominionRule.of(self)
##   rule.wraiths.turn(summon, 10.0)
##   rule.raise_shadow(place, 8.0, &"last_order", 1.0)   a black shadow of
##                                    whoever died there. Null without room
##   rule.take_recent(place, 15.0, 14)   where enemies died just now
##
## Class steps handled here and in Wraiths:
##   fed_by_the_fallen   an execution keeps a wraith up for longer
##   unburied_court      eight wraiths at once turn the whole army

const SOURCE: StringName = &"death_dominion"
const QUIET: Dictionary = {&"death_dominion": true, &"stolen_shadow": true, &"chain_gang": true, &"last_order": true}
const EVERY: float = 5.0
const EVERY_IN_SHADOW: float = 3.0
const REACH: float = 10.0
const _RECENT_SECONDS: float = 5.0
const _MOST_RECENT: int = 60
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)

static var _current: DeathDominionRule

var wraiths: Wraiths
## The Long Shadows on the floor now.
var shadows: Array[ShadowStrip] = []
## Counted for tests.
var taken_count: int = 0

var _army: ArmySim
## How much of a wraith the souls so far have paid for.
var _filled: float = 0.0
var _places: Array[Vector3] = []
## Enemies that died lately: [place, tick].
var _recent: Array[Array] = []


## Null without the Fusion.
static func of(_source: Node) -> DeathDominionRule:
	return _current if is_instance_valid(_current) and _current.wraiths != null else null


func _on_horde_ready() -> void:
	_army = ArmySim.find(self)
	if _army == null:
		return
	_current = self
	wraiths = Wraiths.new()
	wraiths.army = _army
	_army.add_child(wraiths)
	player.souls.soul_takers.append(_take)
	horde.agent_killed.connect(_note_death)
	_army.climbed.connect(_on_climbed)


func _end() -> void:
	if wraiths == null:
		return
	player.souls.soul_takers.erase(_take)
	horde.agent_killed.disconnect(_note_death)
	if is_instance_valid(wraiths):
		_army.climbed.disconnect(_on_climbed)
		wraiths.let_all_go()
		wraiths.queue_free()


## Souls asks this about each Marked enemy that dies. The soul is only noted
## here. It flies in the next tick.
func _take(death: DeathInfo) -> bool:
	if QUIET.has(death.source) or wraiths.count() + _places.size() >= Wraiths.MOST:
		return false
	_filled += 1.0 / (EVERY_IN_SHADOW if _is_in_shadow(death.position) else EVERY)
	if _filled < 0.999:
		return false
	_filled = 0.0
	_places.append(death.position)
	return true


func _is_in_shadow(place: Vector3) -> bool:
	for strip in shadows:
		if strip.has_place(place):
			return true
	return false


func _note_death(death: DeathInfo) -> void:
	if QUIET.has(death.source):
		return
	_recent.append([death.position, Engine.get_physics_frames()])
	if _recent.size() > _MOST_RECENT:
		_recent.pop_front()


func _step(_delta: float) -> void:
	for place in _places:
		_send_soul(place)
	_places.clear()


func _send_soul(place: Vector3) -> void:
	var summon: Summon = _find_vessel(place)
	if summon == null:
		summon = raise_shadow(place, Wraiths.SECONDS, SOURCE, 1.0)
	else:
		SoulThreads.of(self).flash(place + _CHEST, summon.position + _CHEST, 0.12, 0.3)
	if summon != null and wraiths.turn(summon, Wraiths.SECONDS):
		taken_count += 1


## The nearest summon that may become a wraith.
func _find_vessel(place: Vector3) -> Summon:
	var best: Summon = null
	var best_gap: float = REACH
	for summon in _army.summons:
		var gap: float = summon.position.distance_to(place)
		if gap < best_gap and wraiths.can_turn(summon) and summon.is_up() and summon.foe == null and not QUIET.has(summon.source):
			best_gap = gap
			best = summon
	return best


func _on_climbed(summon: Summon, grave: Grave) -> void:
	if grave.is_haunted:
		wraiths.turn(summon, Wraiths.SECONDS + Summon.RISE_TIME)


## Stands a dead enemy up as a passing body, black as a shadow.
func raise_shadow(place: Vector3, seconds: float, source: StringName, strength: float, kind: int = ArmySim.Kind.WARRIOR) -> Summon:
	if _army.get_count() >= ArmySim.MAX_BODIES or not horde.nav.is_walkable_at(place):
		return null
	var summon: Summon = _army.raise_passing(place, seconds, source, kind)
	if summon == null:
		return null
	summon.look = SummonLooks.Look.CHAMPION
	summon.damage_scale = strength
	return summon


## Where enemies died within `radius` in the last five seconds, the latest
## first. They are not given out again.
func take_recent(place: Vector3, radius: float, most: int) -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	var oldest: int = Engine.get_physics_frames() - ceili(_RECENT_SECONDS * Engine.physics_ticks_per_second)
	for n in range(_recent.size() - 1, -1, -1):
		if found.size() >= most or int(_recent[n][1]) < oldest:
			break
		var stood: Vector3 = _recent[n][0]
		if RiftSpots.flat_distance(stood, place) <= radius and horde.nav.is_walkable_at(stood):
			found.append(stood)
			_recent.remove_at(n)
	return found
