extends ManualSkill
## Hurl the Host, the skill of the Grave Tide class. Every summon close by
## rises and turns above the player for a second as a wheel of bones. Then
## all of them land where the camera looks, as one impact, and get up
## there. A Colossus lands last, with an impact of its own. With no army,
## five of the passing dead are torn from the floor and thrown.
##
## Values read from the data file: cooldown, range (of the throw), gather
## (how far summons are taken from), damage (of the impact), body (what
## each summon adds, as a share), radius, force, giant (damage of a
## Colossus), dead (how many of the passing dead), life (their seconds).
##
## Traits handled here:
##   bone_rain        the bones of every open grave fly along. See BoneRain
##   the_grave_tide   afterwards the army rolls back as a wave. See TideWave

const _TURN_TIME: float = 1.0
const _FLIGHT_TIME: float = 0.6
## A Colossus lands this much later.
const _GIANT_DELAY: float = 0.35
const _GIANT_RADIUS: float = 3.0
## The wheel: its middle, seen from the player, its rings and how many
## bodies each holds.
const _WHEEL_HEIGHT: float = 4.3
const _WHEEL_AHEAD: float = 2.5
const _RINGS: Array[float] = [1.1, 2.1, 3.1]
const _RING_SIZES: Array[int] = [6, 14, 40]
const _GIANT_RING: float = 2.4
const _SPIN: float = 5.0
const _LAND_SPREAD: float = 0.8
## Seconds between the landing and the wave, so that all are on their feet.
const _TIDE_DELAY: float = 1.0

enum Phase { READY, TURNING, FLYING, WAITING }

var _phase: Phase = Phase.READY
var _time_left: float = 0.0
var _host: Array[Summon] = []
## Where each of them was picked up.
var _starts: Array[Vector3] = []
var _graves: Array[Grave] = []
var _target: Vector3 = Vector3.ZERO
var _light: OmniLight3D


func _exit_tree() -> void:
	if is_instance_valid(_light):
		_light.queue_free()


func _physics_process(delta: float) -> void:
	super(delta)
	if _phase == Phase.READY:
		return
	_time_left -= delta
	var army: ArmySim = ArmySim.find(self)
	match _phase:
		Phase.TURNING:
			_turn(army)
			if _time_left <= 0.0:
				_hurl(army)
		Phase.FLYING:
			if _time_left <= 0.0:
				_land(army)
		Phase.WAITING:
			if _time_left <= 0.0:
				_phase = Phase.READY
				TideWave.roll(army, _host, _target, make_hit(HitInfo.Kind.BLUNT, value("damage") * 0.6, 8.0))


func _on_pressed() -> void:
	var army: ArmySim = ArmySim.find(self)
	if army == null or _phase != Phase.READY:
		return
	_gather(army)
	if _host.is_empty():
		return
	_graves.clear()
	if player.traits.has(&"bone_rain"):
		_graves = BoneRain.lift(army, _get_wheel())
	_phase = Phase.TURNING
	_time_left = _TURN_TIME
	_add_light()
	GraveFlash.spawn(Level.of(self), player.global_position, 4.0, 1.0)
	DustClouds.puff(self, player.global_position + Vector3.UP * 0.3, 1.6)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"boss_roar", -8.0)
	Sfx.play(&"well", -4.0)
	start_cooldown()


func _gather(army: ArmySim) -> void:
	_host.clear()
	_starts.clear()
	for summon in army.summons:
		if summon.is_up() and summon.position.distance_to(player.global_position) <= value("gather", 15.0):
			if army.throws.seize(summon, true):
				_host.append(summon)
	if _host.is_empty():
		var amount: int = int(value("dead", 5.0))
		for n in amount:
			var angle: float = TAU * n / amount
			var place: Vector3 = player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * 2.0
			var dead: Summon = army.raise_passing(place, value("life", 10.0), definition.id)
			if dead != null and army.throws.seize(dead, true):
				_host.append(dead)
	# The giants ride on the rim, behind all others.
	_host.sort_custom(func(a: Summon, b: Summon) -> bool: return _is_giant(b) and not _is_giant(a))
	for summon in _host:
		_starts.append(summon.position)


## The middle of the wheel. It stands across the way the camera looks.
func _get_wheel() -> Vector3:
	return player.global_position + Vector3.UP * _WHEEL_HEIGHT + SkillAim.get_flat_direction(player) * _WHEEL_AHEAD


func _turn(army: ArmySim) -> void:
	var share: float = 1.0 - maxf(_time_left, 0.0) / _TURN_TIME
	var rise: float = smoothstep(0.0, 0.45, share)
	var middle: Vector3 = _get_wheel()
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	var side: Vector3 = ahead.cross(Vector3.UP)
	var angle: float = _SPIN * share * (0.6 + share)
	var ring: int = 0
	var place: int = 0
	var left: int = _host.size()
	for n in _host.size():
		var in_ring: int = mini(_RING_SIZES[ring], left)
		var radius: float = _RINGS[ring] if not _is_giant(_host[n]) else _GIANT_RING
		var turn: float = angle * (1.0 if ring % 2 == 0 else -1.0) + TAU * place / in_ring
		var out: Vector3 = side * cos(turn) + Vector3.UP * sin(turn)
		var body: Basis = Basis(out.cross(-ahead), out, -ahead)
		# carry() turns the body from the way it faces already.
		body = Basis(Vector3.UP, _host[n].yaw).inverse() * body
		var spot: Vector3 = middle + out * radius + Vector3.DOWN * _host[n].size
		army.throws.carry(_host[n], _starts[n].lerp(spot, rise), Basis.IDENTITY.slerp(body.orthonormalized(), rise))
		place += 1
		if place >= in_ring:
			place = 0
			left -= in_ring
			ring = mini(ring + 1, _RINGS.size() - 1)
	if is_instance_valid(_light):
		_light.global_position = middle
		_light.light_energy = 2.4 * rise


func _hurl(army: ArmySim) -> void:
	_phase = Phase.FLYING
	_time_left = _FLIGHT_TIME
	_target = SkillAim.get_ground_point(player, value("range", 22.0))
	var radius: float = value("radius", 3.5) * player.stats.get_area_multiplier()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 14.0))
	hit.damage *= 1.0 + value("body", 0.1) * (_host.size() - 1)
	player.impacts.schedule(_target, _FLIGHT_TIME, hit, radius)
	for n in _host.size():
		var spread: float = radius * _LAND_SPREAD * sqrt(float(n) / _host.size())
		var place: Vector3 = _target + Vector3(cos(n * 2.4), 0.0, sin(n * 2.4)) * spread
		if _is_giant(_host[n]):
			var slam: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("giant", 45.0), value("force", 14.0) * 1.3)
			army.throws.throw_to(_host[n], place, slam, _GIANT_RADIUS, SummonThrows.Landing.BURST, _FLIGHT_TIME + _GIANT_DELAY, true)
		else:
			army.throws.throw_to(_host[n], place, null, 0.0, SummonThrows.Landing.BURST, _FLIGHT_TIME, true)
	if not _graves.is_empty():
		BoneRain.fall(army, _graves, _target, radius, _FLIGHT_TIME, make_hit(HitInfo.Kind.BLUNT, value("damage") * 0.5, 7.0))
	Telegraph.circle(Level.of(self), _target, radius, _FLIGHT_TIME, SummonLooks.GLOW)
	ForceFx.beam(self, _get_wheel(), _target + Vector3.UP, 0.35)
	if is_instance_valid(_light):
		var tween: Tween = _light.create_tween()
		tween.tween_property(_light, "global_position", _target + Vector3.UP * 1.5, _FLIGHT_TIME)
		tween.tween_property(_light, "light_energy", 0.0, 0.4)
		tween.tween_callback(_light.queue_free)
	Sfx.play(&"grasp")


## The impact itself is booked with the throw. This is what else happens.
func _land(army: ArmySim) -> void:
	var radius: float = value("radius", 3.5) * player.stats.get_area_multiplier()
	# The army gets up among enemies that are on their backs.
	for index in army.horde.query_circle(_target, radius):
		if not army.horde.is_agent_heavy(index):
			army.horde.bodies.put_down(index)
	GraveFlash.spawn(Level.of(self), _target, radius * 1.4, 1.3)
	army.sprouts.spears(_target, radius * 0.9, 16, 1.2, 0.3)
	army.bones.dirt(_target, 24, 7.0, radius * 0.7)
	GameEvents.camera_shake_requested.emit(0.7)
	Sfx.play(&"blast")
	_phase = Phase.READY
	if player.traits.has(&"the_grave_tide"):
		_phase = Phase.WAITING
		_time_left = _TIDE_DELAY


func _add_light() -> void:
	if is_instance_valid(_light):
		_light.queue_free()
	_light = OmniLight3D.new()
	_light.light_color = SummonLooks.GLOW
	_light.light_energy = 0.0
	_light.omni_range = 9.0
	Level.of(self).add_child(_light)
	_light.global_position = _get_wheel()


func _is_giant(summon: Summon) -> bool:
	return summon.kind == ArmySim.Kind.COLOSSUS
