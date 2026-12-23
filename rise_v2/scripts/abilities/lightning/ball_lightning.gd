extends Ability
## Ball Lightning (Lightning). Hangs a ball of lightning a few steps ahead.
## It strikes the enemies near it. A player who runs into it sends it
## flying. The ball itself is a LightningBall.
##
## Values read from the data file: damage, cooldown, duration, reach (how
## far it strikes), speed, size, interval (seconds between strikes), and
##   bounce    share of speed and damage that each bounce adds
##   scatter   1: the first hit breaks it into three small ones
##   great     1: slow and heavy
##   orbits    1: circles a heavy enemy or boss that it meets
##   pinball   bounces off Frozen and Brittle enemies (Absolute Storm)
##   grows     1: each hit starts its time anew and makes it bigger
##   heart     seconds that its thunderhead strikes from the sky. 0 is off
##   lifts     Rising Ball, with Skyhold: how many light enemies it sweeps
##             up and carries over the crowd
##   gathers   Ghost Ball, with Spirit Storm: how many standing souls it takes
##             along to the next wall
##   rally     Rally, with Countercurrent: how often it bounces off the barrier.
##             See RallyFlight
##   bag       Speed Bag, with Galvanic Fist: meters that a punch knocks the
##             ball away from the player. See SpeedBag

const _MOST_LARGE: int = 2
const _AHEAD: float = 3.5
## What one pass of the Speed Bag is worth, and how strong the charge is.
const _BAG_SHARE: float = 0.2

var _bag: SpeedBag


## The Speed Bag stays with the player, so there is never a second ball.
func _hang_bag() -> bool:
	if player.offense.double_share > 0.0:
		return false
	if not is_instance_valid(_bag):
		_bag = SpeedBag.new()
		_bag.player = player
		add_child(_bag)
	_bag.distance = value("bag")
	_bag.size = value("size", 0.5)
	_bag.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _BAG_SHARE, 1.0)
	_bag.hit.is_secondary = true
	return false


func _activate() -> bool:
	if value("bag") > 0.0:
		return _hang_bag()
	if LightningBall.count(self, false) >= _MOST_LARGE or LightningBall.count(self, true) > 3:
		return false
	if not Targeting.found(Targeting.nearest(self, global_position, value("range", 14.0))):
		return false
	var way: Vector3 = player.get_facing_direction()
	var place: Vector3 = global_position
	var nav: NavGrid = HordeSim.find(self).nav
	for n in 4:
		var next: Vector3 = place + way * _AHEAD * 0.25
		if not nav.is_walkable_at(next):
			break
		place = next
	var ball: LightningBall = LightningBall.new()
	ball.player = player
	ball.duration = value("duration", 6.0) * player.stats.get_duration_multiplier()
	ball.time_left = ball.duration
	ball.reach = scaled_area(value("reach", 4.0))
	ball.radius = value("size", 0.5)
	ball.speed = value("speed", 12.0)
	ball.interval = value("interval", 0.6)
	ball.bounce_gain = value("bounce")
	ball.scatters = is_on("scatter")
	ball.orbits = is_on("orbits")
	ball.ice_bounces = int(value("pinball"))
	ball.grows = is_on("grows")
	ball.heart_time = value("heart")
	ball.lifts = int(value("lifts"))
	ball.rally = int(value("rally"))
	ball.gathers = int(value("gathers"))
	ball.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 2.0)
	Level.of(self).add_child(ball)
	ball.global_position = place
	Sfx.play(&"spell", -5.0)
	return true
