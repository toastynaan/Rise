class_name Fireball
extends "res://scripts/abilities/common/shot_ability.gd"
## Fireball: what it does. It is shot at the nearest enemy and explodes on
## whatever it touches. The bolts of common/shot_ability.gd, which burst into
## flame.
##
##   fireball.tres      its numbers, upgrades and forms
##   fireball_shot.gd   how it flies and what it bursts on
##   forms/             what its Legendary and Fusion forms add
##   look/              what it looks like
##
## More values read from the data file: embers (how many the burst throws
## around it), split (small fireballs a burst breaks into), ground (seconds
## the burst leaves burning ground), sun_every (every so many fireballs one
## is a Little Sun), sun_breaks (small suns it breaks into at its end),
## sun_ground (seconds it leaves its way burning), nova (1: the sun ends as a
## Solar Event), orbit (how many fireballs circle the player before they
## launch together, see OrbitingSuns), pierces (1: it flies through everything
## in its line, see PiercingFlame).
## Hellfire sets spokes (Hellfire Fireball: the burst splashes this many
## lines of blood outward). Searing Edge sets sun_splits (Split Sun: how often
## a fireball and its halves can be cut by hanging lines). Plasma sets tether
## (1: Tethered Sun: a slow fireball drags a beam from the player's hand).
## Riftfire sets round_trip (1: the fireball goes through the near rift, and
## its flame runs back to the player from the far crowd. See ReturnFlame).

## Where the throwing hand is, seen from the player's feet: up, ahead and to
## the side, in meters.
const _HAND: Vector3 = Vector3(1.3, 0.5, 0.3)
## It aims at the chest.
const _CHEST: float = 0.9
## An enemy pushed about faster than this is not led, in m/s.
const _FASTEST_LED: float = 9.0
## It flies on this far beyond the range at which it finds its targets. A
## beam or one for a rift stops sooner.
const _FLIES_PAST: float = 16.0
const _BEAM_FLIES_PAST: float = 4.0
## They weave as they run, so only this much of their way sideways counts.
const _SIDEWAYS_LED: float = 0.5
const _EMBER_SHARE: float = 0.25
const _EMBER_REACH: float = 0.9
const _SPLIT_SHARE: float = 0.5
const _SPLIT_SIZE: float = 0.75
const _SPLIT_RANGE: float = 2.6
const _GROUND_SHARE: float = 0.3
const _MOST_ORBITING: int = 12
const _TOUCH_SHARE: float = 0.45
## The fireballs of one launch land this far around the aim, in meters.
const _LAUNCH_SPREAD: float = 1.3
## Piercing Flame: how much faster and further it flies, and how far beside
## its line it burns.
const _PIERCE_SPEED: float = 1.2
const _PIERCE_RANGE: float = 6.0
const _PIERCE_REACH: float = 0.4
## Round Trip fireballs go into the mouth this far from its middle at most.
const _MOUTH_SPREAD: float = 0.7

var _fired: int = 0
var _ring: OrbitingSuns

var suns: FireballSuns = FireballSuns.new(self)
var fusions: FireballFusions = FireballFusions.new(self)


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
	var own: int = _count_bolts()
	var bolts: int = own + get_extra_count()
	var side: Vector3 = portal.near_way.cross(Vector3.UP)
	_target = portal.near
	for n in bolts:
		var aside: float = get_fan_place(n, own) / maxf(bolts * 0.5, 1.0)
		set_share(n, own)
		_launch(_flat_direction_to(portal.near + side * aside * _MOUTH_SPREAD))
	shot_share = 1.0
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
	var bolts: int = _count_bolts() + get_extra_count()
	if _ring.get_count() >= mini(int(value("orbit")) + bolts - 1, _MOST_ORBITING):
		if not Targeting.found(target):
			return false
		_target = target
		_launch_ring(target)
		return true
	var sun_every: int = int(value("sun_every", 0.0))
	for n in bolts:
		_fired += 1
		if sun_every > 0 and _fired % sun_every == 0 and Targeting.found(target):
			suns.roll(_flat_direction_to(target))
		else:
			_ring.add_ball()
	return true


func _launch_ring(target: Vector3) -> void:
	var places: Array[Vector3] = _ring.take_places()
	for n in places.size():
		var place: Vector3 = places[n]
		set_share(n, int(value("orbit")) + _count_bolts() - 1)
		var spot: Vector3 = target + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf() * _LAUNCH_SPREAD
		var way: Vector3 = spot - place
		way.y = 0.0
		if way.length_squared() > 0.01:
			_shoot(place, way.normalized(), _get_chest(spot))
	shot_share = 1.0
	FireFx.ring(self, global_position, 3.2)
	GameEvents.camera_shake_requested.emit(0.12)
	Sfx.play(&"bolt")


func _launch(direction: Vector3) -> void:
	_fired += 1
	var sun_every: int = int(value("sun_every", 0.0))
	if sun_every > 0 and _fired % sun_every == 0:
		suns.roll(direction)
		return
	if _is_beam() or not Targeting.found(_target):
		_aim_bolt(_shoot(global_position + Vector3.UP * _BOLT_HEIGHT, direction), direction)
		return
	_shoot(_get_hand(direction), direction, _get_chest(_get_landing(direction)))


## These forms are spears and beams, or go through a rift. They start at the
## middle of the body and do not lead their target.
func _is_beam() -> bool:
	return is_on("pierces") or is_on("tether") or is_on("round_trip")


func _get_hand(direction: Vector3) -> Vector3:
	return global_position + Vector3.UP * _HAND.x + direction * _HAND.y + direction.cross(Vector3.UP) * _HAND.z


func _get_chest(place: Vector3) -> Vector3:
	return _get_over_floor(place, _CHEST)


## It is shot at where the enemy will be when it arrives.
func _aim_ahead(target: Vector3) -> Vector3:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or _is_beam():
		return target
	var index: int = horde.find_nearest(target, 0.5)
	if index == -1:
		return target
	var step: Vector3 = horde.agents.positions[index] - horde.agents.previous_positions[index]
	var pace: Vector3 = (step * Engine.physics_ticks_per_second).slide(Vector3.UP)
	if pace.length() > _FASTEST_LED:
		return target
	var way: Vector3 = (target - global_position).slide(Vector3.UP)
	var along: Vector3 = pace.project(way.normalized())
	var closing: float = -along.dot(way.normalized())
	var seconds: float = way.length() / maxf(value("speed", 45.0) + closing, 1.0)
	return target + (along + (pace - along) * _SIDEWAYS_LED) * seconds


## From a hand beside the body it flies to the place itself, not past it.
func _shoot(from: Vector3, direction: Vector3, landing: Vector3 = Targeting.NONE) -> FireShot:
	if Targeting.found(landing):
		var way: Vector3 = (landing - from).slide(Vector3.UP)
		if way.dot(direction) > 0.3:
			direction = way.normalized()
	return throw(from, direction, 1.0, scaled_area(value("size", 0.34)), int(value("sun_splits")), [], landing)


## One fireball. `strength` is its share of the damage. With a `landing` it
## flies up or down to that place, without one it stays level.
func throw(from: Vector3, direction: Vector3, strength: float, size: float, splits: int, crossed: Array[HangingLine], landing: Vector3 = Targeting.NONE) -> FireShot:
	var shot: FireShot = _make_shot(size)
	shot.burst_radius = scaled_area(value("burst", 1.4))
	shot.visual_radius = size
	shot.on_burst = burst.bind(shot_share)
	shot.splits = splits
	shot.on_split = fusions.split.bind(strength, shot_share)
	shot.crossed = crossed
	Level.of(self).add_child(shot)
	if is_on("tether"):
		fusions.tether_shot(shot, from, _target)
	if is_on("round_trip"):
		shot.on_burst = fusions.on_round_burst.bind(shot, shot_share)
		fusions.fly_to_rift(shot, from, direction)
	shot.launch(from, direction, make_hit(HitInfo.Kind.BLUNT, value("damage") * strength, value("force", 7.0)))
	if Targeting.found(landing):
		shot.aim_at(landing)
	return shot


func _make_shot(size: float) -> FireShot:
	var speed: float = value("speed", 45.0)
	var reach: float = value("range", 14.0) + (_BEAM_FLIES_PAST if _is_beam() else _FLIES_PAST)
	if not is_on("pierces"):
		var shot: FireShot = FireShot.new()
		shot.speed = speed
		shot.max_distance = reach
		return shot
	var flame: PiercingFlame = PiercingFlame.new()
	flame.speed = speed * _PIERCE_SPEED
	flame.max_distance = reach + _PIERCE_RANGE
	flame.half_width = size + scaled_area(_PIERCE_REACH)
	return flame


## What a burst sets off besides its own damage. `share` is how strong the
## fireball was. See Ability.set_share().
func burst(place: Vector3, share: float) -> void:
	shot_share = share
	var radius: float = scaled_area(value("burst", 1.4))
	var floor_place: Vector3 = _get_chest(place) - Vector3.UP * _CHEST
	_throw_embers(place, floor_place, radius)
	if is_on("split"):
		_split(place, floor_place, radius)
	if value("spokes") > 0.0:
		fusions.splash_spokes(floor_place, radius)
	if value("ground", 0.0) > 0.0:
		var ground_hit: HitInfo = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * _GROUND_SHARE, 0.0)
		var patch: FirePatch = FirePatches.light(self, floor_place, radius * 0.9, value("ground") * player.stats.get_duration_multiplier(), ground_hit)
		if patch != null:
			patch.is_extra = share < 1.0
	shot_share = 1.0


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
