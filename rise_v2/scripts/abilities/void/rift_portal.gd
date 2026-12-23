extends Ability
## Rift Portal (Void). Opens a pair of mouths: one before the player, one in
## a crowd far off. Portals does the rest.
##
## Values read from the data file: cooldown, duration, width, enemies (how
## many may pass), landing (damage of the fall), and
##   drops      1: the far mouth opens up in the air
##   copies     a shot comes out as this many, each with `share` of its
##              damage (Gunport)
##   flat       1: the near mouth lies on the floor. `enemy_scale` multiplies
##              how many pass (Pitfall)
##   snap       damage when the mouths shut like a blade. 0 is off
##   crossroads 1: two portals at once
##   storm_door arc damage of the charge the near mouth gives (Storm Door)
##   cannon     Cannon Mouth, with Terminal Velocity: enemies are shot out
##              of the far mouth. The number is the damage of their landing
##   fare       Return Fare, with Rift Legion: for every five enemies one
##              of the passing dead walks back, for so many seconds
##   worldgate  seconds between two great gates. 0 is off
##   cold       seconds that enemies are Frozen when they step out (Cold
##              Door, with Frozen Dimension)
##   rides      1: the near mouth goes along on the player's leading side
##              (Shield Door, with Misdirection)

const _HARD_SHARE: float = 3.0
## A portal that drops enemies shoots them harder as well.
const _CANNON_SHARE: float = 0.5
const _GATE_WIDTH: float = 8.0
const _GATE_TIME: float = 6.0
const _GATE_ENEMIES: int = 60
const _GATE_PACE: float = 30.0
const _GATE_HEIGHT: float = 5.0
const _GATE_AHEAD: float = 5.0
const _GATE_NEAREST: float = 13.0
const _GATE_FURTHEST: float = 24.0
const _PACE: float = 8.0
const _FACING: float = 3.6
const _RIDE_AHEAD: float = 1.3
const _RIDE_TURN: float = 10.0

var _gate_wait: float = 8.0
## Portals on the player's side, and 1 or -1: before them or behind.
var _riding: Array[Array] = []
var _lead: Vector3 = Vector3.ZERO


func _physics_process(delta: float) -> void:
	super(delta)
	if not _riding.is_empty():
		_ride(delta)
	if value("worldgate") <= 0.0:
		return
	_gate_wait -= delta * player.stats.get_school_rate(definition.school)
	if _gate_wait <= 0.0:
		_gate_wait = value("worldgate") if _open_gate() else 0.5


func _activate() -> bool:
	if Portals.gate != null:
		return false
	var portals: Portals = Portals.of(self)
	var place: PortalPlace = portals.find_place()
	if place == null:
		return false
	if is_on("crossroads"):
		return _open_crossroads(portals, place)
	return _open(portals, place.near, place.far) != null


func _open(portals: Portals, near: Vector3, far: Vector3) -> Portal:
	var portal: Portal = portals.open(near, far, value("duration", 5.0) * player.stats.get_duration_multiplier())
	if portal == null:
		return null
	portal.source = definition.id
	portal.width = value("width", 2.0)
	portal.pace = _PACE
	portal.enemies_left = roundi(value("enemies", 20.0) * value("enemy_scale", 1.0))
	portal.corrupt_time = value("status_time", 4.0) * player.stats.get_duration_multiplier()
	portal.corrupt_share = value("status_power", 0.15)
	portal.shot_copies = int(value("copies", 1.0))
	portal.shot_share = value("share", 1.0)
	if is_on("flat"):
		portal.is_flat = true
		portal.pace *= 2.0
	if is_on("drops"):
		portal.height = Portal.DROP_HEIGHT
		portal.landing = make_hit(HitInfo.Kind.BLUNT, value("landing", 10.0), 0.0).damage
	if value("cannon") > 0.0:
		portal.height = 0.0
		var impact: float = make_hit(HitInfo.Kind.BLUNT, value("cannon") + value("landing") * _CANNON_SHARE, 0.0).damage
		portal.on_enemy = CannonMouth.make(portals, portal, impact)
	if value("fare") > 0.0:
		portal.on_enemy = ReturnFare.make(portals, portal, value("fare"))
	if value("snap") > 0.0:
		portal.snap_hit = make_hit(HitInfo.Kind.CUT, value("snap") + value("landing") * _HARD_SHARE, 3.0)
	if value("storm_door") > 0.0:
		var charge: float = value("storm_door") * player.stats.get_damage_multiplier(Schools.School.LIGHTNING)
		StormDoor.put_on(self, portal, portal.corrupt_time, charge)
	if value("cold") > 0.0:
		portal.on_enemy = _freeze_out
	if is_on("rides"):
		portal.is_carried = true
		_riding.append([portal, 1.0])
		_ride(0.0)
	Sfx.play(&"spell", -4.0)
	return portal


## Shield Door: the mouth turns with the way the player runs.
func _ride(delta: float) -> void:
	var way: Vector3 = RiftSpots.flat(player.get_move_direction())
	way = way.normalized() if way.length() > 0.1 else player.get_facing_direction()
	_lead = way if _lead == Vector3.ZERO else _lead.slerp(way.rotated(Vector3.UP, 0.01), minf(_RIDE_TURN * delta, 1.0)).normalized()
	for n in range(_riding.size() - 1, -1, -1):
		var portal: Portal = _riding[n][0]
		if portal.is_closed:
			_riding.remove_at(n)
			continue
		portal.near_way = _lead * float(_riding[n][1])
		portal.near = RiftSpots.on_floor(HordeSim.find(self), player.global_position + portal.near_way * _RIDE_AHEAD)


## Two at once, on two sides of the player. Both lead to one crowd, from two
## sides, and face each other across it.
func _open_crossroads(portals: Portals, place: PortalPlace) -> bool:
	var horde: HordeSim = HordeSim.find(self)
	portals.close_all()
	var out: Vector3 = RiftSpots.flat(place.near - player.global_position).normalized()
	var second_near: Vector3 = portals.find_near(-out)
	var side: Vector3 = RiftSpots.flat(place.far - player.global_position).normalized().cross(Vector3.UP)
	var first_far: Vector3 = RiftSpots.find_open(horde, place.far + side * _FACING, 2.0)
	var second_far: Vector3 = RiftSpots.find_open(horde, place.far - side * _FACING, 2.0)
	if not first_far.is_finite():
		first_far = place.far
	if not second_far.is_finite():
		second_far = place.far
	var first: Portal = _open(portals, place.near, first_far)
	if first == null:
		return false
	_face(first, place.far, -side)
	var second: Portal = _open(portals, second_near, second_far)
	if second != null:
		_face(second, place.far, side)
		if second.is_carried:
			# The second door covers the player's back.
			_riding[-1][1] = -1.0
	return true


func _face(portal: Portal, crowd: Vector3, otherwise: Vector3) -> void:
	var way: Vector3 = RiftSpots.flat(crowd - portal.far)
	portal.far_way = way.normalized() if way.length_squared() > 0.25 else otherwise


## The Worldgate: 8 m wide, right in front of the player.
func _open_gate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	var portals: Portals = Portals.of(self)
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	var near: Vector3 = portals.find_near(ahead, _GATE_AHEAD)
	var far: Vector3 = RiftSpots.find_group(horde, player.global_position, _GATE_NEAREST, _GATE_FURTHEST)
	if not near.is_finite() or not far.is_finite():
		return false
	portals.close_all()
	var portal: Portal = _open(portals, near, far)
	if portal == null:
		return false
	portal.width = _GATE_WIDTH
	portal.time_left = _GATE_TIME
	portal.enemies_left = _GATE_ENEMIES
	portal.pace = _GATE_PACE
	portal.is_flat = false
	if portal.is_carried:
		portal.is_carried = false
		portal.near = near
		portal.near_way = ahead
		_riding.pop_back()
	portal.height = _GATE_HEIGHT
	portal.passes_all = true
	portal.landing = make_hit(HitInfo.Kind.BLUNT, value("landing", 10.0), 0.0).damage
	Portals.gate = portal
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"well")
	return true


## Cold Door. Called for everyone who comes out. One that falls out of the
## air freezes when it has landed.
func _freeze_out(index: int) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var rule: FrozenDimensionRule = FrozenDimensionRule.find(self)
	if horde.agents.body_flags[index] & HordeSteering.IN_AIR and rule != null and rule.gone != null:
		rule.gone.freeze_when_down(horde.agents.serials[index], value("cold"))
	else:
		horde.status.ice.freeze(index, value("cold"), true)
	FrostFx.chips(self, horde.agents.positions[index] + Vector3.UP)
