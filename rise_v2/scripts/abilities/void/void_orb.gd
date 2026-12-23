extends Ability
## Void Orb (Void). Sends slow orbs through the crowd, each at another
## enemy. See VoidOrbShot for what an orb does.
##
## Values read from the data file: damage (each tick), cooldown, radius,
## distance, burst (the implosion), pull (how fast enemies are dragged
## along), orbs, range, and
##   blink   the orb ends in the thickest group within this many meters
##   seam    strength of the seam it leaves, as a share of the implosion
##   veins   how often the orb goes into one Bleeding enemy and out of
##           another (Vein Runner). It then stays out of Open Vein's rule
##   tooth   1: a small hole stays where the orb implodes (Devouring Abyss).
##           See LooseTooth
##   moons   1: a Black Moon circles the player. 2: Eclipse. See BlackMoons

const _GROUP_RADIUS: float = 3.5
## The middle orb hits in full. They all meet in the same group.
const _EXTRA_SHARE: float = 0.5
const _SPREAD: float = 0.5
const _MOON_HARM: float = 1.6
## A moon's hit follows the ability's ranks this often.
const _MOON_TICKS: int = 60

var _moons: BlackMoons


func _activate() -> bool:
	var target: Vector3 = Targeting.densest(self, global_position, value("range", 14.0), _GROUP_RADIUS)
	target = Portals.aim(self, target)
	if not Targeting.found(target):
		return false
	var direction: Vector3 = RiftSpots.flat(target - global_position)
	if direction.length_squared() < 0.0001:
		direction = player.get_facing_direction()
	direction = direction.normalized()
	var orbs: int = maxi(int(value("orbs", 1.0)), 1)
	for n in orbs:
		var share: float = 1.0 if n == orbs / 2 else _EXTRA_SHARE
		_launch(direction.rotated(Vector3.UP, (n - (orbs - 1) * 0.5) * _SPREAD), share, n == orbs / 2)
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if value("moons") >= 1.0 and (_moons == null or Engine.get_physics_frames() % _MOON_TICKS == 0):
		_refresh_moons()


func _launch(direction: Vector3, share: float, is_middle: bool) -> void:
	var orb: VoidOrbShot = VoidOrbShot.new()
	orb.radius = scaled_area(value("radius", 1.6))
	orb.max_distance = value("distance", 11.0)
	orb.pull_speed = value("pull", 5.0)
	orb.blink_reach = value("blink")
	orb.tick_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * share, 0.0)
	orb.end_hit = make_hit(HitInfo.Kind.BLUNT, value("burst") * share, 6.0)
	if value("seam") > 0.0:
		orb.seam_hit = make_hit(HitInfo.Kind.BLUNT, value("burst") * value("seam") * share, 0.0)
	orb.leaves_hole = is_middle and is_on("tooth") and player.offense.double_share <= 0.0
	if is_on("veins"):
		orb.runner = VeinRunner.new(int(value("veins")))
		orb.tick_hit.passed_wound = true
		orb.end_hit.passed_wound = true
	Level.of(self).add_child(orb)
	orb.launch(global_position + direction, direction)


func _refresh_moons() -> void:
	if _moons == null:
		_moons = BlackMoons.new()
		_moons.player = player
		add_child(_moons)
	_moons.has_eclipse = value("moons") >= 2.0
	_moons.hit = make_hit(HitInfo.Kind.BLUNT, value("burst") * _MOON_HARM, 6.0)
