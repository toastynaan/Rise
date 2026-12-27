extends Ability
## Opens a pool of blood under the thickest group. See CrimsonPoolZone.
##
## Values read from the data file: damage (each second), cooldown, radius,
## duration, slow (the share of speed it takes), range, feeds (the share of
## full health it gives each second), tide (damage of the Red Tide).
## Switches: drinks, sinks, has_hands, red_tide, red_grave, twitches (Live Blood),
## font (Martyr: health it takes each second from the player who stands in it).
##
## Red Grave, with Bloodbound: every ten enemies that die in the pools give
## the army a warrior. The count runs on from pool to pool.

const _MOST_SLOW: float = 0.9
const _TIDE_FORCE: float = 14.0
const _TIDE_WOUNDS: int = 2
const _DEAD_PER_WARRIOR: int = 10
const _MOST_SMALL: int = 4
const _SMALL_SIZE: float = 0.6

var _drowned: int = 0


## Extra projectiles are small pools under others.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var radius: float = scaled_area(value("radius", 2.4))
	var target: Vector3 = Targeting.densest(self, global_position, value("range", 12.0), radius)
	if not Targeting.found(target):
		return false
	_open(target, radius)
	var near: PackedInt32Array = HordeSim.find(self).query_circle(global_position, value("range", 12.0))
	for n in get_extra_count(_MOST_SMALL):
		if not near.is_empty():
			set_share(n, 0, _MOST_SMALL)
			_open(HordeSim.find(self).get_agent_position(near[randi() % near.size()]), radius * _SMALL_SIZE)
	shot_share = 1.0
	return true


func _open(target: Vector3, radius: float) -> void:
	var zone: CrimsonPoolZone = CrimsonPoolZone.new()
	zone.player = player
	zone.hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	zone.radius = radius
	zone.duration = value("duration", 4.0) * player.stats.get_duration_multiplier()
	zone.pace = 1.0 - minf(value("slow", 0.35), _MOST_SLOW)
	zone.drinks = is_on("drinks")
	zone.sinks = is_on("sinks")
	zone.feeds = value("feeds")
	zone.has_hands = is_on("has_hands")
	zone.twitches = is_on("twitches")
	zone.font = value("font")
	if is_on("red_grave"):
		zone.on_drowned = _on_drowned
	if is_on("red_tide"):
		zone.tide_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * value("tide", 5.0), _TIDE_FORCE)
		zone.tide_hit.wounds = _TIDE_WOUNDS
	var horde: HordeSim = HordeSim.find(self)
	target.y = horde.nav.height_at(target)
	zone.position = target
	Level.of(self).add_child(zone)


## Called by a pool for each enemy that dies in it. Returns true when a
## warrior should climb out.
func _on_drowned() -> bool:
	_drowned += 1
	if _drowned < _DEAD_PER_WARRIOR:
		return false
	_drowned -= _DEAD_PER_WARRIOR
	return true
