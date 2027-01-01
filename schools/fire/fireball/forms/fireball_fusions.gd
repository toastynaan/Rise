class_name FireballFusions
extends RefCounted
## What a Fusion adds to the Fireball:
##
##   Tethered Sun   Plasma         it drags a beam from the player's hand
##   Round Trip     Riftfire       it goes through the rift, its flame comes back
##   Split Sun      Searing Edge   a hanging line cuts it in two
##   Spokes         Hellfire       its burst splashes lines of blood
##
## fireball.gd calls these when the form is on. Piercing Flame and Orbiting
## Suns have scripts of their own next to this one.

const _BOLT_HEIGHT: float = 1.1
const _SPOKE_LENGTH: float = 4.0
const _HALF_ANGLE: float = 0.2
## Damage of each half of a fireball that a line cut in two.
const _HALF_SHARE: float = 0.7
## Tethered Sun: how much of its speed is left.
const _TETHER_SPEED: float = 0.2
const _RETURN_SHARE: float = 0.75

var ball: Fireball


func _init(fireball: Fireball) -> void:
	ball = fireball


## Tethered Sun. It flies slowly, over the first of them, to the group it was
## aimed at, so there is time to sweep the beam.
func tether_shot(shot: FireShot, from: Vector3, target: Vector3) -> void:
	shot.speed *= _TETHER_SPEED
	if Targeting.found(target):
		shot.fly_over(maxf(from.distance_to(target) - 1.5, 0.0))
	tether(shot, shot.max_distance / shot.speed + 0.5)


## Joins it to the player's hand until it bursts.
func tether(held: Node3D, seconds: float) -> void:
	var plasma: PlasmaRule = PlasmaRule.find(ball)
	if plasma == null:
		return
	var beam: PlasmaBeam = plasma.join(plasma.find_hand, Callable(held, "get_global_position"), seconds)
	if beam != null:
		beam.keeps = 0


## Round Trip. It bursts on nobody before it has reached the near rift.
func fly_to_rift(shot: FireShot, from: Vector3, direction: Vector3) -> void:
	var rule: RiftfireRule = RiftfireRule.find(ball)
	var portal: Portal = rule.get_open() if rule != null else null
	if portal == null or portal.is_flat:
		return
	var way: Vector3 = RiftSpots.flat(portal.near - from)
	if way.length() > 0.1 and way.normalized().dot(direction) > 0.9:
		shot.fly_over(way.length() + 0.4)


## Then its flame runs home.
func on_round_burst(place: Vector3, shot: FireShot, share: float) -> void:
	ball.burst(place, share)
	if not shot.has_crossed or not ReturnFlame.has_room(ball):
		return
	var flame: ReturnFlame = ReturnFlame.new()
	flame.hit = ball.make_hit(HitInfo.Kind.BLUNT, ball.value("damage") * _RETURN_SHARE, 3.0)
	flame.half_width = ball.scaled_area(1.1)
	flame.start(ball, place - Vector3.UP * _BOLT_HEIGHT)


## Split Sun. Both halves fly on, a little apart. They cannot be cut by the
## same line again.
func split(shot: FireShot, strength: float, share: float) -> void:
	ball.shot_share = share
	var place: Vector3 = shot.global_position
	SlashFlash.along(Level.of(ball), place, shot.get_direction().cross(Vector3.UP) + Vector3.UP * 0.5, 2.4, 0.08, Schools.School.FIRE)
	FireFx.embers(ball, place)
	for side: float in [-1.0, 1.0]:
		var way: Vector3 = shot.get_direction().rotated(Vector3.UP, side * _HALF_ANGLE)
		var half: FireShot = ball.throw(place, way, strength * _HALF_SHARE, shot.visual_radius * 0.85, shot.splits - 1, shot.crossed.duplicate())
		half.follow(shot)
	ball.shot_share = 1.0
	Sfx.play(&"slash", -6.0)


## Hellfire Fireball. A wheel of blood, ready to be lit.
func splash_spokes(floor_place: Vector3, radius: float) -> void:
	var spokes: BloodSpokes = BloodSpokes.new()
	spokes.count = int(ball.value("spokes"))
	spokes.inner = radius * 0.5
	spokes.length = radius + ball.scaled_area(_SPOKE_LENGTH)
	spokes.wound_damage = ball.value("damage")
	Level.of(ball).add_child(spokes)
	spokes.splash(floor_place)
