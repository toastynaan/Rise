class_name LightningBall
extends Node3D
## One ball of lightning. It glides slowly in a straight line, and arcs leap out of
## it at one enemy after another. At a wall it stays and goes on striking. With
## `seek` it turns toward the nearest enemy.
##
## With `can_be_hit` the player can run into it. Then it flies fast the way they ran,
## strikes what it passes and bounces off walls. Once it has slowed down it glides on.
##
## Made by lightning_ball.gd, which sets the values and adds it to the level. The Fusions can find all of them with get_all().

enum State { GLIDE, FLY, ORBIT }

const GROUP: String = "lightning_balls"
const _MOST_BOUNCES: int = 5
const _MOST_SIZE: int = 3
const _MOST_AGE: float = 20.0
const _HIT_GAP: float = 1.0
const _DRAG: float = 0.28
const _PASS_AGAIN: float = 0.7
const _ORBIT_TURN: float = 5.0
const _ORBIT_BEAT: float = 0.4
const _HEIGHT: float = 1.25
## With `seek` it goes no closer to an enemy than this, and looks this far for one.
const _STAND_OFF: float = 1.3
const _SEES: float = 14.0
const _GROWTH: float = 1.35
const _SMALL: float = 0.6

var player: PlayerController
var hit: HitInfo
var duration: float = 6.0
var time_left: float = 6.0
var reach: float = 4.0
var radius: float = 0.28
var speed: float = 12.0
var interval: float = 0.6
## Enemies struck each time.
var targets: int = 1
## The way it glides, and how fast, in m/s.
var heading: Vector3 = Vector3.FORWARD
var glide: float = 3.5
## How fast it turns toward the nearest enemy, in radians a second.
var seek: float = 0.0
## The player can send it flying.
var can_be_hit: bool = false
var bounce_gain: float = 0.0
var scatters: bool = false
var orbits: bool = false
var grows: bool = false
var heart_time: float = 0.0
## Rising Ball, with Skyhold: how many light enemies it carries. See
## BallCargo.
var lifts: int = 0
## Ghost Ball, with Spirit Storm: how many standing souls it carries. See
## GhostCargo.
var gathers: int = 0
## Pinball (Absolute Storm): how often in one flight it bounces off Frozen
## and Brittle enemies.
var ice_bounces: int = 0
## Rally, with Countercurrent: how often it bounces off the player's barrier.
var rally: int = 0
## One of the three that a scattered ball leaves.
var is_small: bool = false
## 1 to 3.
var size: int = 1
var state: State = State.GLIDE

var _velocity: Vector3 = Vector3.ZERO
var _bounces: int = 0
var _ice_bounces_left: int = 0
## The key of the statue it bounced off last.
var _last_statue: int = 0
## The keys of all it met in this flight.
var _met_statues: Dictionary = {}
var _age: float = 0.0
var _strike_wait: float = 0.2
var _hit_wait: float = 0.5
var _angle: float = 0.0
var _orbited: Foe
## It does not circle the same enemy again at once.
var _let_go_of: int = 0
var _passed: CutOnce = CutOnce.new()
var _last_struck: Dictionary = {}
var _look: BallLook
var _cargo: BallCargo
var _ghosts: GhostCargo
var _rally: RallyFlight
var _horde: HordeSim


static func get_all(source: Node) -> Array[LightningBall]:
	var balls: Array[LightningBall] = []
	for node in source.get_tree().get_nodes_in_group(GROUP):
		if not node.is_queued_for_deletion():
			balls.append(node as LightningBall)
	return balls


static func count(source: Node, small: bool) -> int:
	var total: int = 0
	for ball in get_all(source):
		total += int(ball.is_small == small)
	return total


func _ready() -> void:
	add_to_group(PortalShots.SHOTS)
	add_to_group(GROUP)
	_horde = HordeSim.find(self)
	_passed.again_after = _PASS_AGAIN
	if lifts > 0:
		_cargo = BallCargo.new(self, lifts)
	if gathers > 0:
		_ghosts = GhostCargo.new(self, gathers)
	if rally > 0:
		_rally = RallyFlight.new(rally)
	_look = BallLook.new()
	_look.position.y = _HEIGHT
	add_child(_look)
	LightningFx.sparks(self, global_position + Vector3.UP)


func _physics_process(delta: float) -> void:
	time_left -= delta
	_age += delta
	if _cargo != null:
		_cargo.carry(delta)
	if _ghosts != null:
		_ghosts.carry(radius + 1.6, delta)
	if time_left <= 0.0 or _age >= _MOST_AGE:
		LightningFx.burst(self, global_position, radius * 2.5)
		queue_free()
		return
	_hit_wait -= delta
	if _rally != null:
		_play_rally(delta)
	elif can_be_hit and _hit_wait <= 0.0 and _is_run_into():
		push(Vector3(player.velocity.x, 0.0, player.velocity.z).normalized())
		if is_queued_for_deletion():
			return
	if state == State.FLY:
		_fly(delta)
	elif state == State.ORBIT:
		_circle(delta)
	else:
		_glide(delta)
	_strike_wait -= delta
	if _strike_wait <= 0.0:
		_strike_wait = _ORBIT_BEAT if state == State.ORBIT else interval
		_strike_near()


func _exit_tree() -> void:
	if _cargo != null and is_instance_valid(_horde):
		_cargo.drop()
	if _ghosts != null and is_instance_valid(_horde):
		_ghosts.drop(true)


func _process(delta: float) -> void:
	_look.show_ball(radius, clampf(time_left / 1.5, 0.0, 1.0), delta)


## Sends it flying, as the player does by running into it.
func push(way: Vector3) -> void:
	_hit_wait = _HIT_GAP
	if grows:
		time_left = duration
		if size >= _MOST_SIZE and heart_time > 0.0:
			Thunderhead.rise(self, global_position, heart_time, hit)
			queue_free()
			return
		if size < _MOST_SIZE:
			size += 1
			radius *= _GROWTH
			reach *= 1.15
			hit.damage *= 1.25
	if scatters and not is_small:
		_scatter(way)
		return
	if state == State.ORBIT:
		_let_go_of = _orbited.get_key()
	_bounces = 0
	_send(way)


## Puts it somewhere else, flying another way. See PortalShots.
func pass_portal(place: Vector3, way: Vector3, _more_range: float) -> void:
	if state == State.ORBIT:
		return
	heading = way
	_velocity = way * _velocity.length()
	place.y = _horde.nav.height_at(place)
	global_position = place
	reset_physics_interpolation()


func fly(way: Vector3) -> void:
	_send(way)


func get_speed() -> float:
	return _velocity.length()


## Bends its flight toward `way`, at its full speed.
func turn_to(way: Vector3, weight: float) -> void:
	state = State.FLY
	var heading: Vector3 = _velocity.slide(Vector3.UP).normalized()
	if way == Vector3.ZERO:
		way = heading
	elif heading.dot(way) > -0.9 and heading != Vector3.ZERO:
		way = heading.lerp(way, clampf(weight, 0.0, 1.0)).normalized()
	_velocity = way * speed


## It lasts for as long as the rally goes on. Then it is a ball like any other.
func _play_rally(delta: float) -> void:
	time_left = maxf(time_left, 1.5)
	_rally.steer(self, delta)
	if _rally.is_over():
		_rally = null


func _send(way: Vector3) -> void:
	state = State.FLY
	_velocity = way * speed
	_ice_bounces_left = ice_bounces
	_last_statue = 0
	_met_statues.clear()
	_passed.forget()
	LightningFx.burst(self, global_position, 1.4)
	GameEvents.camera_shake_requested.emit(0.15)
	Sfx.play(&"impact", -5.0)


func _is_run_into() -> bool:
	if not PassedEnemies.is_running(player) and not player.skills.ignores_crowd():
		return false
	var offset: Vector3 = global_position - player.global_position
	return absf(offset.y) < 2.0 and Vector2(offset.x, offset.z).length() < radius + 0.75


func _glide(delta: float) -> void:
	var next: Vector3 = global_position
	if seek <= 0.0 or _turn_to_enemy(delta):
		next += heading * glide * delta
	if _is_wall(next + heading * radius * 0.6):
		next = global_position
	next.y = lerpf(global_position.y, _horde.nav.height_at(next), 0.2)
	global_position = next


## False if it is close enough to stay.
func _turn_to_enemy(delta: float) -> bool:
	var foe: Foe = LightningTargets.nearest(self, global_position, _SEES)
	if foe == null:
		return true
	var offset: Vector3 = (foe.get_position() - global_position).slide(Vector3.UP)
	if offset.length() <= _STAND_OFF:
		return false
	heading = heading.rotated(Vector3.UP, clampf(heading.signed_angle_to(offset, Vector3.UP), -seek * delta, seek * delta))
	return true


## Breaks into three small ones that fly apart.
func _scatter(way: Vector3) -> void:
	for n in 3:
		var part: LightningBall = LightningBall.new()
		for key: String in ["player", "duration", "reach", "speed", "interval", "targets", "glide", "seek", "can_be_hit", "bounce_gain", "orbits", "grows", "heart_time", "size", "lifts", "ice_bounces"]:
			part.set(key, get(key))
		part.is_small = true
		part.lifts = ceili(lifts / 3.0)
		part.gathers = ceili(gathers / 3.0)
		part.time_left = time_left
		part.radius = radius * _SMALL
		part.hit = _copy_hit(_SMALL)
		get_parent().add_child(part)
		part.global_position = global_position
		part._age = _age
		part._hit_wait = _HIT_GAP
		part._send(way.rotated(Vector3.UP, (n - 1) * 0.6))
	queue_free()


func _fly(delta: float) -> void:
	_velocity *= exp(-_DRAG * delta)
	if _velocity.length() < glide:
		heading = _velocity.slide(Vector3.UP).normalized()
		state = State.GLIDE
		return
	var from: Vector3 = global_position
	var step: Vector3 = _velocity * delta
	if _is_wall(from + step + _velocity.normalized() * radius * 0.6):
		_bounce(from, step)
		return
	if _ice_bounces_left > 0 and _bounce_off_statue(from + step):
		return
	global_position = from + step
	global_position.y = lerpf(from.y, _horde.nav.height_at(global_position), 0.3)
	if _cargo != null:
		_cargo.sweep(radius + 1.1)
		_cargo.spare_in(_passed)
	_passed.strip(self, from, global_position, radius + 0.7, hit, _velocity.normalized())
	if orbits:
		_look_for_a_big_one()


func _bounce(from: Vector3, step: Vector3) -> void:
	var skin: float = radius * 0.6 + 0.2
	if _is_wall(from + Vector3(step.x + signf(step.x) * skin, 0.0, 0.0)):
		_velocity.x = -_velocity.x
	elif _is_wall(from + Vector3(0.0, 0.0, step.z + signf(step.z) * skin)):
		_velocity.z = -_velocity.z
	else:
		_velocity = -_velocity
	if _cargo != null:
		_cargo.drop()
	if _ghosts != null:
		_ghosts.drop()
	_end_bounce(from + step)


func _end_bounce(place: Vector3) -> void:
	if _bounces < _MOST_BOUNCES and bounce_gain > 0.0:
		_bounces += 1
		_velocity *= 1.0 + bounce_gain
		hit.damage *= 1.0 + bounce_gain * 0.5
	LightningFx.burst(self, place, 1.1)
	Sfx.play(&"bolt", -10.0)


func _bounce_off_statue(place: Vector3) -> bool:
	var statue: Foe = Pinball.find_statue(self, place, radius, _velocity, _last_statue)
	if statue == null:
		return false
	_ice_bounces_left -= 1
	_last_statue = statue.get_key()
	_met_statues[_last_statue] = true
	_velocity = Pinball.bounce(self, statue, place, _velocity, _met_statues)
	AbsoluteStormRule.set_off(self, statue, hit, -_velocity.normalized())
	_last_struck[_last_statue] = true
	_end_bounce(place)
	return true


func _is_wall(place: Vector3) -> bool:
	return not _horde.nav.is_walkable_at(place)


func _look_for_a_big_one() -> void:
	for foe in LightningTargets.around(self, global_position, radius + 0.8):
		var index: int = foe.get_index()
		if foe.get_key() == _let_go_of or (index != -1 and not _horde.is_agent_heavy(index)):
			continue
		state = State.ORBIT
		_orbited = foe
		var offset: Vector3 = global_position - foe.get_position()
		_angle = atan2(offset.z, offset.x)
		return


func _circle(delta: float) -> void:
	if not _orbited.is_alive():
		state = State.GLIDE
		return
	_angle += _ORBIT_TURN * delta
	var out: float = 1.3 + radius
	if _orbited.get_boss() != null:
		out += _orbited.get_boss().radius
	var goal: Vector3 = _orbited.get_position() + Vector3(cos(_angle), 0.0, sin(_angle)) * out
	global_position = global_position.lerp(goal, minf(10.0 * delta, 1.0))


## Those near it, others each time if there are enough. One that it
## circles comes first.
func _strike_near() -> void:
	var skip: Dictionary = {}
	if _cargo != null:
		_cargo.add_keys(skip)
		_cargo.add_keys(_last_struck)
	for n in targets:
		var foe: Foe = _orbited if state == State.ORBIT and n == 0 else null
		if foe == null:
			foe = LightningTargets.nearest(self, global_position, reach, _last_struck)
		if foe == null:
			foe = LightningTargets.nearest(self, global_position, reach, skip)
		if foe == null:
			break
		skip[foe.get_key()] = true
		_last_struck[foe.get_key()] = true
		LiveLink.hold(self, _get_center, LightningMove.get_chest.bind(foe), 0.2, 0.09)
		ElectricGlows.add(self, LightningMove.get_chest(foe), 0.5, 0.14)
		Sfx.play(&"bolt", -14.0)
		foe.strike(hit, Vector3.ZERO)
	_last_struck = skip


func _get_center() -> Vector3:
	return global_position + Vector3.UP * _HEIGHT


func _copy_hit(share: float) -> HitInfo:
	var copy: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, 0.0, 0.0, hit.school)
	copy.damage = hit.damage * share
	copy.force = hit.force
	copy.keeps_whole = hit.keeps_whole
	copy.source = hit.source
	copy.status = hit.status
	copy.status_time = hit.status_time
	copy.stun_time = hit.stun_time
	copy.status_power = hit.status_power * share
	return copy
