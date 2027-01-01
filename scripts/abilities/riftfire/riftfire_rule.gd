class_name RiftfireRule
extends TraitRule
## The rule of the Riftfire Fusion (Fire + Void). Runs while the player has
## the "riftfire" trait. See FireRules.
##
## One pair of rifts stays open: one near the player, one at the furthest
## crowd. Walk away from it and it opens again beside the player. Fire that
## enters one mouth leaves the other, burning floor and bursts included.
## Each flame crosses once. FireCrossing carries the fire.
##
##   var rule: RiftfireRule = RiftfireRule.find(self)    null without it
##   rule.pair                      the Portal, or null while none can open
##   rule.open_trapdoor(place, 5.0, 2.5)
##
## It is a portal like any other: it counts as one of the two pairs, and
## lets 20 enemies through every ten seconds.

## Sent when the Trapdoor shuts, with its portal.
signal trapdoor_shut(portal: Portal)

const GROUP: String = "riftfire_rule"
const _THINK_TICKS: int = 12
## The pair follows when the player is this far from the near mouth.
const _LEASH: float = 7.5
const _SHORTEST_STAY: float = 1.2
const _FAR_NEAREST: float = 17.0
const _FAR_FURTHEST: float = 24.0
const _MIDDLE: float = 10.0
const _EMPTY_FOR: float = 2.0
const _CROWD: float = 6.0
## The near mouth opens ahead of a player who runs, by this many seconds.
const _LEAD: float = 0.45
const _FALL_HEIGHT: float = 4.0

var pair: Portal
## The Trapdoor that lies open now, or null.
var trapdoor: Portal
var crossing: FireCrossing

var _portals: Portals
var _tick: int = 0
var _stay: float = 0.0
var _empty_time: float = 0.0
var _trapdoor_left: float = 0.0


static func find(node: Node) -> RiftfireRule:
	return node.get_tree().get_first_node_in_group(GROUP) as RiftfireRule


## A burst or ring of fire covers this place. Hits and FireRing call it.
static func touch(source: Node, center: Vector3, radius: float, hit: HitInfo) -> void:
	var rule: RiftfireRule = find(source)
	if rule != null and rule.crossing != null:
		rule.crossing.touch(center, radius, hit)
	FurnaceFlames.catch_burst(source, center, radius)


func _enter_tree() -> void:
	add_to_group(GROUP)


func _on_horde_ready() -> void:
	_portals = Portals.of(self)
	crossing = FireCrossing.new(self)


func _end() -> void:
	if is_instance_valid(_portals):
		for portal: Portal in [pair, trapdoor]:
			if portal != null:
				_portals.close(portal)


## True while a pair stands that fire can go through.
func is_open() -> bool:
	return get_open() != null


## The Trapdoor or the pair, or null.
func get_open() -> Portal:
	if trapdoor != null and not trapdoor.is_closed:
		return trapdoor
	return pair if pair != null and not pair.is_closed else null


## Drops the near rift flat onto the floor at `place`. The far one hangs in
## the air over its crowd. Returns null if it cannot open there.
func open_trapdoor(place: Vector3, width: float, seconds: float) -> Portal:
	if not is_instance_valid(_portals) or trapdoor != null:
		return null
	var far: Vector3 = _find_far(place)
	if not far.is_finite():
		return null
	var trips: Dictionary = {}
	if pair != null:
		trips = pair.trips
		_portals.close(pair)
		pair = null
	trapdoor = _portals.open(place, far, seconds)
	if trapdoor == null:
		return null
	trapdoor.is_permanent = true
	trapdoor.is_flat = true
	trapdoor.width = width
	trapdoor.height = _FALL_HEIGHT
	trapdoor.trips = trips
	_trapdoor_left = seconds
	return trapdoor


func _step(delta: float) -> void:
	_tick += 1
	_stay += delta
	if not is_instance_valid(_portals):
		_portals = Portals.of(self)
		pair = null
		trapdoor = null
	if trapdoor != null:
		_trapdoor_left -= delta
		if _trapdoor_left <= 0.0 or trapdoor.is_closed:
			_shut_trapdoor()
	elif _tick % _THINK_TICKS == 0:
		_think(_THINK_TICKS * delta)
	crossing.step()


func _shut_trapdoor() -> void:
	var shut: Portal = trapdoor
	_portals.close(shut)
	trapdoor = null
	trapdoor_shut.emit(shut)


## Opens the pair, and moves it when the player or the crowd has gone.
func _think(seconds: float) -> void:
	if pair == null or pair.is_closed:
		_open_pair(_find_far(), {}, 20)
		return
	var is_empty: bool = horde.query_circle(pair.far, _CROWD).is_empty()
	_empty_time = _empty_time + seconds if is_empty else 0.0
	if _stay < _SHORTEST_STAY:
		return
	var here: Vector3 = player.global_position
	var is_left: bool = RiftSpots.flat_distance(here, pair.near) > _LEASH
	var is_wrong: bool = RiftSpots.flat_distance(here, pair.far) > RiftSpots.MOST or RiftSpots.flat_distance(here, pair.far) < _LEASH
	if not is_left and not is_wrong and _empty_time < _EMPTY_FOR:
		return
	var far: Vector3 = pair.far
	if is_wrong or is_empty:
		far = _find_far()
	if not is_left and RiftSpots.flat_distance(far, pair.far) < 1.0:
		_empty_time = 0.0
		return
	_portals.close(pair)
	_open_pair(far, pair.trips, pair.enemies_left)


func _open_pair(far: Vector3, trips: Dictionary, enemies_left: int) -> void:
	pair = null
	var near: Vector3 = _find_near(far)
	if not near.is_finite() or not far.is_finite():
		return
	pair = _portals.open(near, far, Portal.LONGEST)
	if pair == null:
		return
	pair.is_permanent = true
	pair.width = 2.6
	pair.trips = trips
	pair.enemies_left = enemies_left
	pair.source = &"riftfire"
	_stay = 0.0
	_empty_time = 0.0


## On the side of the nearest crowd, or ahead if the player runs.
func _find_near(far: Vector3) -> Vector3:
	var here: Vector3 = player.global_position
	var crowd: Vector3 = horde.bodies.force.find_group(here, 0.0, 14.0)
	if not crowd.is_finite():
		crowd = far
	if not crowd.is_finite():
		return Vector3.INF
	var side: Vector3 = RiftSpots.flat(crowd - here).normalized() * 4.0 + RiftSpots.flat(player.velocity) * _LEAD
	if side.length() < 0.5:
		side = player.get_facing_direction()
	return _portals.find_near(side.normalized())


## The furthest crowd in reach. With nobody far off, the back of the crowd.
func _find_far(from: Vector3 = Vector3.INF) -> Vector3:
	var here: Vector3 = player.global_position
	var far: Vector3 = RiftSpots.find_group(horde, here, _FAR_NEAREST, _FAR_FURTHEST)
	if not far.is_finite():
		far = RiftSpots.find_group(horde, here, _MIDDLE, _FAR_NEAREST)
	if not far.is_finite():
		var side: Vector3 = from if from.is_finite() else here - player.get_facing_direction()
		far = RiftSpots.find_back(horde, side)
	return far
