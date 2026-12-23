class_name Portals
extends Node3D
## Every portal in the level. It makes them, closes them and moves what goes
## through. There are at most two pairs. A third closes the oldest.
##
##   var portals: Portals = Portals.of(self)
##   var place: PortalPlace = portals.find_place()     where one is useful
##   var portal: Portal = portals.open(near, far, 5.0)  null if none may open
##   portal.landing = 20.0                      then set what is special
##   portals.close(portal)
##
## Who passes: player shots, thrown bodies, normal enemies, summons and
## experience orbs. PortalTraffic moves bodies, PortalShots moves shots.
## Corpses, enemy shots and the player do not pass. Rift Step takes the
## player through by itself, with find_step().
##
## An ability that fires shots asks Portals.aim() for its target: near an
## open portal every second volley goes into it. Lightning asks
## strike_through(). Neither costs anything while no portal is open.
##
## Everything that comes out stands on open floor with a way to the player,
## because a far mouth can only open there. See RiftSpots.

signal opened(portal: Portal)
signal closed(portal: Portal)
signal enemy_passed(portal: Portal, index: int)

const GROUP: String = "portals"
const MOST_PAIRS: int = 2
## The player aims into a mouth no further away than this.
const AIM_RANGE: float = 5.0
const _NEAR_DISTANCE: float = 4.0
const _FAR_NEAREST: float = 10.0
const _FAR_FURTHEST: float = 24.0
const _CROWD_RANGE: float = 14.0
const _REFILL_TIME: float = 10.0
const _REFILL: int = 20
const _LIGHTNING_REACH: float = 6.0

## The Worldgate that stands now. It lets every attack through.
static var gate: Portal
static var _is_echoing: bool = false

var all: Array[Portal] = []

var _horde: HordeSim
var _player: PlayerController
var _traffic: PortalTraffic
var _shots: PortalShots
var _looks: Dictionary = {}
## Volleys fired by each ability while the player stands near a mouth.
var _volleys: Dictionary = {}
var _refill_wait: float = _REFILL_TIME
var _next_echo: Dictionary = {}


static func of(source: Node) -> Portals:
	var portals: Portals = find(source)
	if portals == null:
		portals = Portals.new()
		Level.of(source).add_child(portals)
	return portals


## Null while no portal has opened in this level.
static func find(source: Node) -> Portals:
	return source.get_tree().get_first_node_in_group(GROUP) as Portals


func _enter_tree() -> void:
	add_to_group(GROUP)
	# Shots are caught before they fly on and hit a wall.
	process_physics_priority = -10


func _ready() -> void:
	_horde = HordeSim.find(self)
	_player = PlayerController.find(self)
	_traffic = PortalTraffic.new(_horde, self)
	_shots = PortalShots.new(_horde, self)


func _exit_tree() -> void:
	_traffic.leave()
	if gate in all:
		gate = null


# --- Opening and closing ----------------------------------------------------

## Where a portal would help now: near mouth between the player and the
## nearest crowd, far mouth at the thickest group far off. Null without
## enemies. `turn` swings the near mouth around the player, in radians.
func find_place(turn: float = 0.0) -> PortalPlace:
	var origin: Vector3 = _player.global_position
	var crowd: Vector3 = _horde.bodies.force.find_group(origin, 0.0, _CROWD_RANGE)
	var far: Vector3 = RiftSpots.find_group(_horde, origin, _FAR_NEAREST, _FAR_FURTHEST)
	if not crowd.is_finite() and not far.is_finite():
		return null
	var side: Vector3 = RiftSpots.flat((crowd if crowd.is_finite() else far) - origin)
	side = side.normalized() if side.length_squared() > 0.01 else _player.get_facing_direction()
	var place: PortalPlace = PortalPlace.new()
	place.near = find_near(side.rotated(Vector3.UP, turn))
	# Nobody is far off. Then those who pass are at least sent away.
	place.far = far if far.is_finite() else RiftSpots.find_back(_horde, origin - side * 6.0)
	return place if place.near.is_finite() and place.far.is_finite() else null


## Open floor about 4 m from the player on the side of `way`, in sight.
func find_near(way: Vector3, distance: float = _NEAR_DISTANCE) -> Vector3:
	var origin: Vector3 = _player.global_position
	for n in 8:
		var turn: float = ceilf(n * 0.5) * 0.5 * (1.0 if n % 2 == 0 else -1.0)
		var spot: Vector3 = origin + way.rotated(Vector3.UP, turn) * distance
		if RiftSpots.is_open(_horde, spot) and _horde.nav.has_clear_line(origin, spot):
			return RiftSpots.on_floor(_horde, spot)
	return Vector3.INF


## Opens a pair for `seconds`. Null if the places will not do, or while a
## Worldgate stands. Change the portal's values right after this.
func open(near: Vector3, far: Vector3, seconds: float) -> Portal:
	if gate != null and gate in all:
		return null
	if not near.is_finite() or not far.is_finite():
		return null
	var far_spot: Vector3 = RiftSpots.find_open(_horde, far)
	if not far_spot.is_finite():
		return null
	while all.size() >= MOST_PAIRS:
		var oldest: Portal = _find_oldest()
		if oldest == null:
			return null
		close(oldest)
	var portal: Portal = Portal.new()
	portal.near = near
	portal.far = far_spot
	portal.time_left = minf(seconds, Portal.LONGEST)
	var out: Vector3 = RiftSpots.flat(near - _player.global_position)
	portal.near_way = out.normalized() if out.length_squared() > 0.01 else _player.get_facing_direction()
	var home: Vector3 = RiftSpots.flat(_player.global_position - far_spot)
	portal.far_way = home.normalized() if home.length_squared() > 0.01 else Vector3.FORWARD
	all.append(portal)
	# The look waits for the values that the caller sets now.
	_show.call_deferred(portal)
	return portal


func close(portal: Portal) -> void:
	if portal.is_closed:
		return
	portal.is_closed = true
	all.erase(portal)
	if gate == portal:
		gate = null
	if portal.snap_hit != null:
		_traffic.snap(portal)
	if _looks.has(portal):
		(_looks[portal] as PortalLook).shut()
		_looks.erase(portal)
	closed.emit(portal)


func close_all(keep_permanent: bool = true) -> void:
	for portal: Portal in all.duplicate():
		if not (keep_permanent and portal.is_permanent):
			close(portal)


## The portal whose near mouth the player would step into, or null.
func find_step(from: Vector3, way: Vector3, distance: float) -> Portal:
	for portal in all:
		var gap: float = Hits.distance_to_line(portal.near, from, from + way * distance)
		if gap <= portal.width * 0.5 and RiftSpots.flat(portal.near - from).dot(way) > -0.5:
			return portal
	return null


## The open portal whose near mouth is within `reach` of `place`, or null.
func find_near_mouth(place: Vector3, reach: float) -> Portal:
	var best: Portal = null
	for portal in all:
		var distance: float = RiftSpots.flat_distance(portal.near, place)
		if distance <= reach:
			best = portal
			reach = distance
	return best


# --- Aiming -----------------------------------------------------------------

## What an ability that fires shots should aim at: `target`, or on every
## second call near an open portal the near mouth. `source` is the ability.
static func aim(source: Node3D, target: Vector3) -> Vector3:
	var portals: Portals = find(source)
	if portals == null:
		return target
	var portal: Portal = portals._claim_volley(source, Targeting.found(target))
	return portal.near if portal != null else target


## For lightning, which does not fly. Every second call near an open portal
## it goes in: this returns the enemy nearest to the far mouth and draws the
## bolt to the near one. Null for the rest. `struck` is left out.
static func strike_through(source: Node3D, struck: Dictionary = {}) -> Foe:
	var portals: Portals = find(source)
	if portals == null:
		return null
	var portal: Portal = portals._claim_volley(source, true)
	if portal == null:
		return null
	var foe: Foe = LightningTargets.nearest(source, portal.far, _LIGHTNING_REACH, struck)
	if foe != null:
		var chest: Vector3 = Vector3.UP * 1.1
		LightningBolts.draw(source, source.global_position + chest, portal.near + chest, 0.3, 0.2, 0.4)
	return foe


## Worldgate: a ring, aura or burning floor that reaches into the near mouth
## hits the far crowd as well. Hits calls this.
static func echo_circle(source: Node, center: Vector3, radius: float, hit: HitInfo) -> void:
	if gate == null or _is_echoing:
		return
	var portals: Portals = find(source)
	if portals == null or not gate in portals.all:
		return
	var half: Vector3 = gate.near_way.cross(Vector3.UP) * gate.width * 0.5
	if Hits.distance_to_line(center, gate.near - half, gate.near + half) > radius:
		return
	portals._echo(source, radius, hit)


# --- Inside -----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _horde == null or _player == null or not _horde.is_running():
		return
	_shots.step()
	if all.is_empty():
		_volleys.clear()
		return
	_refill_wait -= delta
	var refills: bool = _refill_wait <= 0.0
	if refills:
		_refill_wait = _REFILL_TIME
	for portal: Portal in all.duplicate():
		portal.age += delta
		if portal.is_permanent:
			if refills:
				portal.enemies_left = maxi(portal.enemies_left, _REFILL)
		else:
			portal.time_left -= delta
			if portal.time_left <= 0.0:
				close(portal)
				continue
		_traffic.step(portal, delta)
	_traffic.step_summons()


## Both shots and lightning are counted here, each ability for itself.
func _claim_volley(source: Node, has_target: bool) -> Portal:
	var portal: Portal = find_near_mouth(_player.global_position, AIM_RANGE)
	if portal == null or _horde.query_circle(portal.far, 9.0).is_empty():
		return null
	var key: int = source.get_instance_id()
	_volleys[key] = int(_volleys.get(key, 0)) + 1
	return portal if not has_target or _volleys[key] % 2 == 0 else null


func _find_oldest() -> Portal:
	for portal in all:
		if not portal.is_permanent:
			return portal
	return null


func _echo(source: Node, radius: float, hit: HitInfo) -> void:
	# A field that hurts on every tick comes through a few times a second.
	var now: int = Engine.get_physics_frames()
	if now < int(_next_echo.get(hit.source, 0)):
		return
	_next_echo[hit.source] = now + 6
	_is_echoing = true
	Hits.circle(source, gate.far, minf(maxf(radius, 1.5), 6.0), hit)
	_is_echoing = false
	VoidFx.ring(self, gate.far, minf(maxf(radius, 1.5), 6.0))


func _show(portal: Portal) -> void:
	if portal.is_closed or not is_inside_tree():
		return
	var look: PortalLook = PortalLook.new()
	look.portal = portal
	add_child(look)
	_looks[portal] = look
	opened.emit(portal)
