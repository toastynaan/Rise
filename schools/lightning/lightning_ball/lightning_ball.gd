extends LightningMove
## Lightning Ball: a ball of trapped lightning glides slowly in a straight line, to
## where the nearest enemy was. Every moment an arc leaps out of it at one enemy.
##
##   lightning_ball.tres    its numbers, upgrades and forms
##   ball_flight.gd         one ball: how it glides, flies and strikes
##   look/                  what it looks like
##
## Values read from the data file, besides those in LightningMove: cooldown,
## duration, reach (how far it strikes), size, interval (seconds between strikes),
## targets (enemies struck each time), glide (how fast it moves by itself), seek
## (radians a second that it turns toward the nearest enemy), and
##   kicks     1: a player who runs into it sends it flying
##   speed     how fast it then flies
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
## How far in front of the player it starts.
const _AHEAD: float = 1.0
## What one pass of the Speed Bag is worth, and how strong the charge is.
const _BAG_SHARE: float = 0.2
## How much faster damage grows than the ball, and the most the ball grows.
const _GROWS: float = 0.35
const _MOST_GROWN: float = 1.8

var _bag: SpeedBag


## The ball starts small, and grows as its damage does.
func _get_size() -> float:
	var stronger: float = value("damage") / float(definition.base_values["damage"])
	return value("size", 0.28) * clampf(pow(stronger, _GROWS), 1.0, _MOST_GROWN)


## The Speed Bag stays with the player, so there is never a second ball.
func _hang_bag() -> bool:
	if player.offense.double_share > 0.0:
		return false
	if not is_instance_valid(_bag):
		_bag = SpeedBag.new()
		_bag.player = player
		add_child(_bag)
	_bag.distance = value("bag")
	_bag.size = _get_size()
	_bag.hit = make_strike(_BAG_SHARE)
	_bag.hit.is_secondary = true
	return false


func _activate() -> bool:
	if value("bag") > 0.0:
		return _hang_bag()
	if LightningBall.count(self, false) >= _MOST_LARGE or LightningBall.count(self, true) > 3:
		return false
	var goal: Vector3 = Targeting.nearest(self, global_position, value("range", 14.0))
	if not Targeting.found(goal):
		return false
	var way: Vector3 = (goal - global_position).slide(Vector3.UP).normalized()
	if way == Vector3.ZERO:
		way = player.get_facing_direction()
	var nav: NavGrid = HordeSim.find(self).nav
	var place: Vector3 = global_position + way * _AHEAD
	if not nav.is_walkable_at(place):
		place = global_position
	place.y = nav.height_at(place)
	var ball: LightningBall = LightningBall.new()
	ball.player = player
	ball.duration = value("duration", 6.0) * player.stats.get_duration_multiplier()
	ball.time_left = ball.duration
	ball.reach = scaled_area(value("reach", 4.0))
	ball.radius = _get_size()
	ball.speed = value("speed", 12.0)
	ball.interval = value("interval", 0.6)
	ball.targets = int(value("targets", 1.0))
	ball.can_be_hit = is_on("kicks")
	ball.heading = way
	ball.glide = value("glide", 3.5)
	ball.seek = value("seek")
	ball.bounce_gain = value("bounce")
	ball.scatters = is_on("scatter")
	ball.orbits = is_on("orbits")
	ball.ice_bounces = int(value("pinball"))
	ball.grows = is_on("grows")
	ball.heart_time = value("heart")
	ball.lifts = int(value("lifts"))
	ball.rally = int(value("rally"))
	ball.gathers = int(value("gathers"))
	ball.hit = make_strike()
	Level.of(self).add_child(ball)
	ball.global_position = place
	Sfx.play(&"spell", -5.0)
	return true
