extends Ability
## Shield Throw (Aegis). A shield flies at the nearest enemy, bounces on to two
## more and comes back to the player. See ThrownShield.
##
## Values read from the data file: damage, cooldown, bounces, shields, size,
## range, force.
##
## Switches set by tiers:
##   sweeps       it strikes everything on its way back
##   ricochet     times as many bounces, and off walls too
##   great        one wide shield that flies straight and pushes a row along
##   remembers    each blow taken since the last throw makes the next bigger
##   skyfall      every so many throws one lands on the toughest from above
##   sunwheel     Divine Flame: it carries the barrier's heat, and spills this
##                share of it at every enemy it strikes

const _GROWTH: float = 0.25
const _MOST_SIZE: float = 3.0
const _SKY_WORTH: float = 5.0
const _SKY_RADIUS: float = 5.0
const _SKY_DELAY: float = 0.7
const _SKY_SIZE: float = 5.0

var _throws: int = 0
var _seen_blows: int = 0


func _on_upgraded() -> void:
	_seen_blows = player.barrier.blow_count


func _activate() -> bool:
	var here: Vector3 = player.global_position
	var first: Foe = LightningTargets.nearest(self, here, value("range", 15.0))
	if first == null:
		return false
	_throws += 1
	var size: float = value("size", 1.0) * player.stats.get_area_multiplier()
	var grown: float = 1.0
	if is_on("remembers"):
		grown = minf(1.0 + _GROWTH * (player.barrier.blow_count - _seen_blows), _MOST_SIZE)
	_seen_blows = player.barrier.blow_count
	if is_on("skyfall") and _throws % int(value("skyfall")) == 0:
		_fall(grown)
		return true
	var skip: Dictionary = {}
	for n in maxi(int(value("shields", 1.0)), 1):
		var foe: Foe = first if n == 0 else LightningTargets.nearest(self, here, value("range", 15.0), skip)
		if foe == null:
			foe = first
		skip[foe.get_key()] = true
		_throw(foe, size * grown, grown)
	Sfx.play(&"dash", -10.0)
	return true


func _throw(foe: Foe, size: float, grown: float) -> void:
	var here: Vector3 = player.global_position
	var way: Vector3 = RiftSpots.flat(foe.get_position() - here).normalized()
	var shield: ThrownShield = ThrownShield.new()
	shield.player = player
	shield.first = foe
	shield.size = size
	shield.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _get_growth_worth(grown), value("force", 5.0))
	if is_on("sweeps"):
		shield.back_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _get_growth_worth(grown), 3.0)
	shield.bounces = int(value("bounces", 2.0) * maxf(value("ricochet"), 1.0))
	shield.uses_walls = is_on("ricochet")
	shield.is_great = is_on("great")
	if value("sunwheel") > 0.0:
		shield.wheel = SunWheel.load_up(self, value("sunwheel"), maxi(int(value("shields", 1.0)), 1))
	Level.of(self).add_child(shield)
	shield.fly(here + way * 0.6, way if way != Vector3.ZERO else player.get_facing_direction())


## A bigger shield also hits a little harder: twice as hard at three times
## the size.
func _get_growth_worth(grown: float) -> float:
	return 1.0 + (grown - 1.0) * 0.5


func _fall(grown: float) -> void:
	var foe: Foe = LightningTargets.toughest(self, player.global_position, value("range", 15.0))
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _SKY_WORTH * _get_growth_worth(grown), 12.0)
	hit.throws = true
	var radius: float = scaled_area(_SKY_RADIUS)
	var one: AegisHammers.Drop = AegisHammers.of(self).drop(foe, hit, radius * 0.6)
	one.shape = AegisLook.kite()
	one.is_plate = true
	one.delay = _SKY_DELAY
	one.brands = radius
	one.size = _SKY_SIZE
	one.height = 14.0
	one.breaks_walls = radius
	Sfx.play(&"spell", -8.0)
