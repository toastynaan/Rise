extends "res://scripts/abilities/common/shot_ability.gd"
## Fireball. The bolts of common/shot_ability.gd, which burst into flame.
##
## More values read from the data file: embers (how many the burst throws
## around it), split (small fireballs a burst breaks into), ground (seconds
## the burst leaves burning ground), sun_every (every so many fireballs one
## is a Little Sun), nova (1: the sun ends as a Solar Event), orbit (how many
## fireballs circle the player before they launch together. Needs Kinetic
## Inferno, see OrbitingSuns).
## Hellfire sets spokes (Hellfire Fireball: the burst splashes this many
## lines of blood outward). Searing Edge sets sun_splits (Split Sun: how often
## a fireball and its halves can be cut by hanging lines). Plasma sets tether
## (1: Tethered Sun: a slow fireball drags a beam from the player's hand).
## Riftfire sets round_trip (1: the fireball goes through the near rift, and
## its flame runs back to the player from the far crowd. See ReturnFlame).

const _EMBER_SHARE: float = 0.25
const _EMBER_REACH: float = 0.9
const _SPLIT_SHARE: float = 0.5
const _SPLIT_SIZE: float = 0.75
const _SPLIT_RANGE: float = 2.6
const _GROUND_SHARE: float = 0.3
const _SUN_BOLT_HEIGHT: float = 0.9
const _MOST_ORBITING: int = 12
const _TOUCH_SHARE: float = 0.45
## The fireballs of one launch land this far around the aim, in meters.
const _LAUNCH_SPREAD: float = 1.3
const _SPOKE_LENGTH: float = 4.0
const _HALF_ANGLE: float = 0.2
## Damage of each half of a fireball that a line cut in two.
const _HALF_SHARE: float = 0.7
## Tethered Sun: how much of its speed is left, and how long a Little Sun
## can be held.
const _TETHER_SPEED: float = 0.5
const _SUN_TETHER_TIME: float = 8.0
const _RETURN_SHARE: float = 0.75
## Round Trip fireballs go into the mouth this far from its middle at most.
const _MOUTH_SPREAD: float = 0.7

var _fired: int = 0
var _ring: OrbitingSuns


func _activate() -> bool:
	if value("orbit", 0.0) > 0.0:
		return _gather()
	if is_on("round_trip") and _send_round():
		return true
	return super()


## Round Trip. Every fireball goes into the near rift. False without one.
func _send_round() -> bool:
	var rule: RiftfireRule = RiftfireRule.find(self)
	var portal: Portal = rule.get_open() if rule != null else null
	if portal == null or portal.is_flat or RiftSpots.flat_distance(portal.near, global_position) > value("range", 14.0):
		return false
	if HordeSim.find(self).query_circle(portal.far, 8.0).is_empty():
		return false
	var bolts: int = maxi(int(value("bolts", 1.0)), 1)
	var side: Vector3 = portal.near_way.cross(Vector3.UP)
	for n in bolts:
		var share: float = (n - (bolts - 1) * 0.5) / maxf(bolts * 0.5, 1.0)
		_launch(_flat_direction_to(portal.near + side * share * _MOUTH_SPREAD))
	Sfx.play(&"bolt", -5.0)
	return true


## Orbiting Suns. New fireballs join the ring. A full ring launches.
func _gather() -> bool:
	if _ring == null:
		_ring = OrbitingSuns.new()
		add_child(_ring)
	_ring.ball_size = value("size", 0.34) * 1.15
	_ring.touch_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _TOUCH_SHARE, 5.0)
	var target: Vector3 = Targeting.densest(self, global_position, value("range", 14.0), _GROUP_RADIUS)
	var bolts: int = maxi(int(value("bolts", 1.0)), 1)
	if _ring.get_count() >= mini(int(value("orbit")) + bolts - 1, _MOST_ORBITING):
		if not Targeting.found(target):
			return false
		_launch_ring(target)
		return true
	var sun_every: int = int(value("sun_every", 0.0))
	for n in bolts:
		_fired += 1
		if sun_every > 0 and _fired % sun_every == 0 and Targeting.found(target):
			_roll_sun(_flat_direction_to(target))
		else:
			_ring.add_ball()
	return true


func _launch_ring(target: Vector3) -> void:
	for place in _ring.take_places():
		var spot: Vector3 = target + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf() * _LAUNCH_SPREAD
		var way: Vector3 = spot - place
		way.y = 0.0
		if way.length_squared() > 0.01:
			_shoot(place, way.normalized())
	FireFx.ring(self, global_position, 3.2)
	GameEvents.camera_shake_requested.emit(0.12)
	Sfx.play(&"bolt")


func _launch(direction: Vector3) -> void:
	_fired += 1
	var sun_every: int = int(value("sun_every", 0.0))
	if sun_every > 0 and _fired % sun_every == 0:
		_roll_sun(direction)
		return
	_shoot(global_position + Vector3.UP * _BOLT_HEIGHT, direction)


func _shoot(from: Vector3, direction: Vector3) -> void:
	_fire(from, direction, 1.0, value("size", 0.34), int(value("sun_splits")), [])


func _fire(from: Vector3, direction: Vector3, strength: float, size: float, splits: int, crossed: Array[HangingLine]) -> void:
	var shot: FireShot = FireShot.new()
	shot.speed = value("speed", shot.speed)
	shot.max_distance = value("range", 14.0) + 4.0
	shot.burst_radius = scaled_area(value("burst", 1.4))
	shot.visual_radius = size
	shot.on_burst = _on_burst
	shot.splits = splits
	shot.on_split = _split_sun.bind(strength)
	shot.crossed = crossed
	Level.of(self).add_child(shot)
	if is_on("tether"):
		_tether_shot(shot, from)
	if is_on("round_trip"):
		shot.on_burst = _on_round_burst.bind(shot)
		_fly_to_rift(shot, from, direction)
	shot.launch(from, direction, make_hit(HitInfo.Kind.BLUNT, value("damage") * strength, value("force", 7.0)))


## Tethered Sun. It flies slowly, over the first of them, to the group it was
## aimed at, so there is time to sweep the beam.
func _tether_shot(shot: FireShot, from: Vector3) -> void:
	shot.speed *= _TETHER_SPEED
	var target: Vector3 = Targeting.densest(self, from, value("range", 14.0), _GROUP_RADIUS)
	if Targeting.found(target):
		shot.fly_over(maxf(from.distance_to(target) - 1.5, 0.0))
	_tether(shot, shot.max_distance / shot.speed + 0.5)


## Joins it to the player's hand until it bursts.
func _tether(ball: Node3D, seconds: float) -> void:
	var plasma: PlasmaRule = PlasmaRule.find(self)
	if plasma == null:
		return
	var beam: PlasmaBeam = plasma.join(plasma.find_hand, Callable(ball, "get_global_position"), seconds)
	if beam != null:
		beam.keeps = 0


## Round Trip. It bursts on nobody before it has reached the near rift.
func _fly_to_rift(shot: FireShot, from: Vector3, direction: Vector3) -> void:
	var rule: RiftfireRule = RiftfireRule.find(self)
	var portal: Portal = rule.get_open() if rule != null else null
	if portal == null or portal.is_flat:
		return
	var way: Vector3 = RiftSpots.flat(portal.near - from)
	if way.length() > 0.1 and way.normalized().dot(direction) > 0.9:
		shot.fly_over(way.length() + 0.4)


## Then its flame runs home.
func _on_round_burst(place: Vector3, shot: FireShot) -> void:
	_on_burst(place)
	if not shot.has_crossed or not ReturnFlame.has_room(self):
		return
	var flame: ReturnFlame = ReturnFlame.new()
	flame.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _RETURN_SHARE, 3.0)
	flame.half_width = scaled_area(1.1)
	flame.start(self, place - Vector3.UP * _BOLT_HEIGHT)


## Split Sun. Both halves fly on, a little apart. They cannot be cut by the
## same line again.
func _split_sun(shot: FireShot, strength: float) -> void:
	var place: Vector3 = shot.global_position
	SlashFlash.along(Level.of(self), place, shot.get_direction().cross(Vector3.UP) + Vector3.UP * 0.5, 2.4, 0.08)
	FireFx.embers(self, place)
	for side: float in [-1.0, 1.0]:
		var way: Vector3 = shot.get_direction().rotated(Vector3.UP, side * _HALF_ANGLE)
		_fire(place, way, strength * _HALF_SHARE, shot.visual_radius * 0.85, shot.splits - 1, shot.crossed.duplicate())
	Sfx.play(&"slash", -6.0)


## What a burst sets off besides its own damage.
func _on_burst(place: Vector3) -> void:
	var radius: float = scaled_area(value("burst", 1.4))
	var floor_place: Vector3 = place - Vector3.UP * _BOLT_HEIGHT
	_throw_embers(place, floor_place, radius)
	if is_on("split"):
		_split(place, floor_place, radius)
	if value("spokes") > 0.0:
		_splash_spokes(floor_place, radius)
	if value("ground", 0.0) > 0.0:
		var ground_hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _GROUND_SHARE, 0.0)
		FirePatches.light(self, floor_place, radius * 0.9, value("ground") * player.stats.get_duration_multiplier(), ground_hit)


## Embers land just outside the burst.
func _throw_embers(place: Vector3, floor_place: Vector3, radius: float) -> void:
	var count: int = int(value("embers", 0.0))
	var hit: HitInfo = null
	var turn: float = randf() * TAU
	for n in count:
		if hit == null:
			hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _EMBER_SHARE, 0.0)
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * n / count)
		FlyingEmbers.toss(self, place, floor_place + way * (radius + randf_range(0.6, 1.5)), randf_range(0.35, 0.5), hit, _EMBER_REACH)


## Cluster Bomb. Three small fireballs hop out of the burst.
func _split(place: Vector3, floor_place: Vector3, radius: float) -> void:
	var count: int = int(value("split"))
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _SPLIT_SHARE, value("force", 7.0) * 0.7)
	var turn: float = randf() * TAU
	for n in count:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * n / count)
		FlyingEmbers.toss(self, place, floor_place + way * (radius * 0.5 + _SPLIT_RANGE), 0.5 + 0.06 * n, hit, radius * _SPLIT_SIZE, 0.36)


## Hellfire Fireball. A wheel of blood, ready to be lit.
func _splash_spokes(floor_place: Vector3, radius: float) -> void:
	var spokes: BloodSpokes = BloodSpokes.new()
	spokes.count = int(value("spokes"))
	spokes.inner = radius * 0.5
	spokes.length = radius + scaled_area(_SPOKE_LENGTH)
	spokes.wound_damage = value("damage")
	Level.of(self).add_child(spokes)
	spokes.splash(floor_place)


func _roll_sun(direction: Vector3) -> void:
	var sun: LittleSun = LittleSun.new()
	var damage: float = value("damage")
	sun.touch_hit = make_hit(HitInfo.Kind.BLUNT, damage * 0.8, 4.0)
	sun.burst_hit = make_hit(HitInfo.Kind.BLUNT, damage * 2.5, 12.0)
	sun.burst_radius = scaled_area(value("burst", 1.4)) * 1.7
	if value("ground", 0.0) > 0.0:
		sun.ground_hit = make_hit(HitInfo.Kind.BLUNT, damage * _GROUND_SHARE, 0.0)
		sun.ground_time = value("ground") * player.stats.get_duration_multiplier()
	if is_on("nova"):
		sun.nova_hit = make_hit(HitInfo.Kind.BLUNT, damage * 6.0, 15.0)
		sun.nova_hit.throws = true
		sun.nova_hit.impact_damage = sun.nova_hit.damage * 0.2
		sun.nova_radius = 4.5 + scaled_area(value("burst", 1.4))
	Level.of(self).add_child(sun)
	sun.global_position = global_position + direction * 1.2 + Vector3.UP * _SUN_BOLT_HEIGHT
	sun.roll(direction)
	if is_on("tether"):
		_tether(sun, _SUN_TETHER_TIME)
	Sfx.play(&"spell", -6.0)
