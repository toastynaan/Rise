class_name ReboundRule
extends TraitRule
## The rule of the Rebound Fusion (Force + Ki). Runs while the player has the
## "rebound" trait. See KiRules and ReboundBall.
##
## A heavy blow turns a light enemy it hits into a ball. The ball flies off
## and bounces off the first wall or heavy enemy, or turns back in the air
## after 12 m. It returns to where the player stood. Within 3 m of it the
## player strikes it again by themselves, faster and harder. A missed ball
## drops and its enemy lies Staggered. Three balls, five returns each. A
## return is never a heavy blow. A ball whose enemy dies stays in play.
## A Ruptured one bursts once, when the rally ends.
##
##   var rally: ReboundRule = ReboundRule.find(self)   null without it
##   rally.set_post(foe, 5.0)      Sparring Post: all balls fly at this one
##   rally.smash = func(ball)      told of the next ball that comes back
##   rally.drive(ball, hit, 2.0)   sends a ball straight through everything
##   rally.launch(index, way)      makes a ball without a heavy blow
##
## The panes of Backboard are in BackboardPane.GROUP. HordeStatus calls
## on_death() by way of `horde.bodies.force.rally`.
##
## Class steps handled here:
##   it_comes_to_you       balls come to where the player is now, and are
##                         struck from up to 6 m
##   moves_mountains       heavy enemies become balls too, one at a time

signal struck_back(ball: ReboundBall)
signal ended(ball: ReboundBall)

const SOURCE: StringName = &"rebound"
## The hit of the Rebound Fighter's skill makes a ball of its own.
const HOME_RUN: StringName = &"home_run"
const MOST_BALLS: int = 3
const MOST_RETURNS: int = 5
const TURN_AFTER: float = 12.0
const CATCH: float = 3.0
const _LONG_CATCH: float = 6.0
const _SPEED: float = 15.0
const _FASTER: float = 0.16
const _HARDER: float = 0.3
const _HEAVY_PACE: float = 0.65
## What a pass through the crowd deals, in punches of the player's.
const _WORTH: float = 1.6
const _FORCE: float = 7.0
const _WALL_FORCE: float = 14.0
const _POST_REACH: float = 24.0
const _AIM_REACH: float = 12.0
const _IMAGE_REACH: float = 2.0
const _STAGGER: float = 1.4
const _DRIVE_SPEED: float = 34.0
const _DRIVE_TIME: float = 1.4
const _FALL_SPEED: float = 4.0

var smash: Callable = Callable()
## Counted for tests.
var ball_count: int = 0
var return_count: int = 0
var image_count: int = 0

var _balls: Array[ReboundBall] = []
var _post: Foe
var _post_left: float = 0.0
var _post_ring: MeshInstance3D
var _ki: KiRules
## The tick in which a heavy blow last made a ball. One blow makes one.
var _made_tick: int = -1


static func find(source: Node) -> ReboundRule:
	return source.get_tree().get_first_node_in_group(SOURCE) as ReboundRule


func _enter_tree() -> void:
	add_to_group(SOURCE)


func _on_horde_ready() -> void:
	horde.bodies.force.rally = self
	horde.status.ruptures.keeper = _keep_burst
	_ki = KiRules.find(self)
	_ki.heavy_landed.connect(_on_heavy)


func _end() -> void:
	horde.bodies.force.rally = null
	horde.status.ruptures.keeper = Callable()
	_ki.heavy_landed.disconnect(_on_heavy)
	for ball in _balls:
		ball.free_pictures()
		_put_down(ball)
	_balls.clear()
	_end_post()


func get_ball_count() -> int:
	return _balls.size()


func get_balls() -> Array[ReboundBall]:
	return _balls


func set_post(foe: Foe, seconds: float) -> void:
	if foe.get_index() != -1 and not horde.is_agent_heavy(foe.get_index()):
		return
	if not foe.is_alive():
		return
	_post = foe
	_post_left = seconds
	if not is_instance_valid(_post_ring):
		var ring: TorusMesh = TorusMesh.new()
		ring.inner_radius = 1.25
		ring.outer_radius = 1.4
		_post_ring = ForceLook.make_visual(ring, ForceLook.glow(0.8))
		_post_ring.top_level = true
		add_child(_post_ring)


func get_post() -> Foe:
	return _post if _post_left > 0.0 and _post != null and _post.is_alive() else null


## Makes a ball of an enemy. Null if it cannot be one.
func launch(index: int, way: Vector3) -> ReboundBall:
	if horde.agents.throw_marks[index] & ForceThrows.Mark.CARRIED:
		return null
	# Nothing holds it any more.
	horde.bodies.set_on_floor(index)
	var ball: ReboundBall = ReboundBall.new()
	ball.serial = horde.agents.serials[index]
	ball.is_heavy = horde.is_agent_heavy(index)
	ball.place = RiftSpots.on_floor(horde, horde.agents.positions[index])
	_balls.append(ball)
	ball_count += 1
	_send(ball, way)
	return ball


## Sends a ball straight on through everything. `bounces` off walls at most.
func drive(ball: ReboundBall, hit: HitInfo, half_width: float, bounces: int = 0) -> void:
	ball.hit = hit
	hit.is_secondary = true
	ball.half_width = half_width
	ball.bounces_left = bounces
	ball.time_left = _DRIVE_TIME * (bounces * 0.6 + 1.0)
	ball.speed = _DRIVE_SPEED
	ball.turn_to(ReboundBall.Leg.DRIVEN, _aim(ball, true))
	_show_strike(ball, 1.6)
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"blast", -3.0)


## Called by HordeStatus when an enemy dies, before its body is shown.
func on_death(index: int, death: DeathInfo) -> void:
	var serial: int = horde.agents.serials[index]
	var ball: ReboundBall = _find_ball(serial)
	if ball == null and death.is_heavy_blow and death.source != HOME_RUN and _may_start(index):
		ball = launch(index, RiftSpots.flat(death.velocity).normalized())
	if ball == null:
		return
	ball.death = death
	death.vanishes = true


func _keep_burst(serial: int, burst: RuptureRules.Burst) -> bool:
	for ball in _balls:
		if ball.serial == serial:
			ball.burst = burst
			return true
	return false


func _find_ball(serial: int) -> ReboundBall:
	for ball in _balls:
		if ball.serial == serial and not ball.is_dead():
			return ball
	return null


func _may_start(index: int) -> bool:
	if _made_tick >= Engine.get_physics_frames() - 1 or _balls.size() >= MOST_BALLS:
		return false
	if horde.is_agent_heavy(index):
		if not player.traits.has(&"moves_mountains"):
			return false
		for ball in _balls:
			if ball.is_heavy:
				return false
	_made_tick = Engine.get_physics_frames()
	return true


## The one the blow killed is a ball already. Else the first that lives.
func _on_heavy(blow: HeavyBlow) -> void:
	if blow.hit.source == HOME_RUN:
		return
	for foe in blow.foes:
		var index: int = foe.get_index()
		if index != -1 and _find_ball(foe.get_key()) == null and _may_start(index):
			launch(index, blow.way)
			return


func _step(delta: float) -> void:
	_step_post(delta)
	for n in range(_balls.size() - 1, -1, -1):
		var ball: ReboundBall = _balls[n]
		if ball.is_dead() or horde.agents.find(ball.serial) != -1:
			_fly(ball, delta)
		else:
			ball.is_over = true
		if ball.is_over:
			_drop(ball)
			_balls.remove_at(n)
		else:
			ball.show(self, horde, delta)


func _step_post(delta: float) -> void:
	_post_left -= delta
	if get_post() == null:
		_end_post()
	elif is_instance_valid(_post_ring):
		_post_ring.global_position = _post.get_position() + Vector3.UP * 0.12


func _end_post() -> void:
	_post = null
	if is_instance_valid(_post_ring):
		_post_ring.queue_free()
	_post_ring = null


func _fly(ball: ReboundBall, delta: float) -> void:
	ball.time_left -= delta
	if ball.leg == ReboundBall.Leg.BACK:
		if player.traits.has(&"it_comes_to_you"):
			ball.goal = player.global_position
		var home: Vector3 = RiftSpots.flat(ball.goal - ball.place)
		if home.length() > 0.05:
			ball.way = home.normalized()
	var before: Vector3 = ball.place
	var step: float = ball.speed * delta
	if ball.leg == ReboundBall.Leg.BACK:
		step = minf(step, RiftSpots.flat_distance(before, ball.goal))
	var next: Vector3 = before + ball.way * step
	if ball.leg != ReboundBall.Leg.BACK and not horde.nav.is_walkable_at(next + ball.way * 0.5):
		_meet_wall(ball)
		return
	ball.place = Vector3(next.x, before.y, next.z)
	if horde.nav.is_walkable_at(next):
		ball.place.y = lerpf(before.y, horde.nav.height_at(next), 0.4)
	ball.travelled += step
	_pass_through(ball, before)
	_pass_images(ball, before)
	match ball.leg:
		ReboundBall.Leg.OUT:
			if BackboardPane.is_crossed(self, before, ball.place, ball.panes):
				_bounce(ball)
			elif ball.travelled >= TURN_AFTER and get_post() == null or ball.travelled >= _POST_REACH:
				_bounce(ball)
		ReboundBall.Leg.BACK:
			_come_back(ball)
		ReboundBall.Leg.DRIVEN:
			if ball.time_left <= 0.0:
				ball.is_over = true


## Strikes everybody on its way once a leg. A heavy enemy turns it back.
func _pass_through(ball: ReboundBall, before: Vector3) -> void:
	var hit: HitInfo = ball.hit
	if hit == null:
		hit = _make_hit(ball)
	for foe in LightningTargets.along(self, before, ball.place, ball.half_width, ball.struck):
		var index: int = foe.get_index()
		var is_wall: bool = index == -1 or horde.is_agent_heavy(index)
		var side: Vector3 = ball.way.cross(Vector3.UP)
		side *= signf(side.dot(foe.get_position() - ball.place) + 0.001)
		foe.strike(hit, (ball.way + side * 0.7).normalized())
		if index != -1 and ball.is_heavy and foe.is_alive():
			KiFloor.knock_down(horde, foe.get_index(), 0.9)
		if is_wall and ball.leg == ReboundBall.Leg.OUT:
			_bounce(ball)
			return


func _make_hit(ball: ReboundBall) -> HitInfo:
	var damage: float = _ki.get_punch_damage() * _WORTH * (1.0 + _HARDER * ball.returns)
	if ball.is_heavy:
		damage *= 2.0
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, damage, _FORCE, Schools.School.FORCE)
	hit.source = SOURCE
	hit.is_secondary = true
	return hit


func _meet_wall(ball: ReboundBall) -> void:
	Destruction.blast(get_tree(), ball.get_chest() + ball.way, 1.2, _WALL_FORCE + ball.returns * 3.0)
	if ball.leg == ReboundBall.Leg.OUT:
		_bounce(ball)
		return
	if ball.bounces_left <= 0:
		ball.is_over = true
		return
	ball.bounces_left -= 1
	ball.turn_to(ReboundBall.Leg.DRIVEN, _reflect(ball))
	_show_strike(ball, 1.3)
	GameEvents.camera_shake_requested.emit(0.2)


## Off the wall, whichever way it runs. In a corner straight back.
func _reflect(ball: ReboundBall) -> Vector3:
	var way: Vector3 = ball.way
	var over_x: bool = not horde.nav.is_walkable_at(ball.place + Vector3(signf(way.x) * 1.2, 0.0, 0.0))
	var over_z: bool = not horde.nav.is_walkable_at(ball.place + Vector3(0.0, 0.0, signf(way.z) * 1.2))
	if over_x and not over_z:
		return Vector3(-way.x, 0.0, way.z)
	if over_z and not over_x:
		return Vector3(way.x, 0.0, -way.z)
	return -way


func _bounce(ball: ReboundBall) -> void:
	_show_strike(ball, 1.0)
	_hurt(ball)
	ball.turn_to(ReboundBall.Leg.BACK, -ball.way)
	Sfx.play(&"impact", -7.0)


## What the bounce does to the enemy that is the ball.
func _hurt(ball: ReboundBall) -> void:
	var index: int = horde.agents.find(ball.serial)
	if index != -1 and not ball.is_dead():
		horde.damage_agent(index, _make_hit(ball), Vector3.ZERO)


func _come_back(ball: ReboundBall) -> void:
	var reach: float = CATCH
	if player.traits.has(&"it_comes_to_you"):
		reach = _LONG_CATCH
	if RiftSpots.flat_distance(ball.place, player.global_position) <= reach:
		_take(ball)
	elif RiftSpots.flat_distance(ball.place, ball.goal) < 0.2:
		ball.is_over = true


## It is back at the player.
func _take(ball: ReboundBall) -> void:
	if smash.is_valid():
		var call: Callable = smash
		smash = Callable()
		call.call(ball)
		return
	if ball.returns >= MOST_RETURNS:
		ball.is_over = true
		return
	ball.returns += 1
	return_count += 1
	var from: Vector3 = player.global_position + Vector3.UP * 1.3
	KiFx.punch(self, from, ball.get_chest(), 1.2 + ball.returns * 0.15, false)
	_hurt(ball)
	_send(ball, _aim(ball))
	_show_strike(ball, 1.0 + ball.returns * 0.15)
	struck_back.emit(ball)
	Sfx.play(&"impact", -4.0)


## A new leg away from the player.
func _send(ball: ReboundBall, way: Vector3) -> void:
	if way.length_squared() < 0.01:
		way = player.get_facing_direction()
	if get_post() != null:
		way = _aim(ball)
	ball.goal = player.global_position
	ball.speed = _SPEED * (1.0 + _FASTER * ball.returns)
	if ball.is_heavy:
		ball.speed *= _HEAVY_PACE
	ball.time_left = 99.0
	ball.panes.clear()
	ball.turn_to(ReboundBall.Leg.OUT, RiftSpots.flat(way).normalized())


## At the post, at a heavy enemy or boss near, or at the thickest group.
func _aim(ball: ReboundBall, only_crowd: bool = false) -> Vector3:
	var target: Vector3 = Vector3.INF
	if not only_crowd:
		if get_post() != null and _post.get_key() != ball.serial:
			target = _post.get_position()
		else:
			target = _find_wall(ball)
	if not target.is_finite():
		target = Targeting.densest(self, player.global_position, _AIM_REACH + 4.0, 3.0)
	var way: Vector3 = Vector3.ZERO
	if Targeting.found(target):
		way = RiftSpots.flat(target - ball.place)
	return way.normalized() if way.length() > 0.5 else player.get_facing_direction()


func _find_wall(ball: ReboundBall) -> Vector3:
	var foe: Foe = LightningTargets.toughest(self, player.global_position, _AIM_REACH, {ball.serial: true})
	if foe == null or (foe.get_index() != -1 and not horde.is_agent_heavy(foe.get_index())):
		return Vector3.INF
	return foe.get_position()


## Doubles Partner. An image plays any ball that passes it on to the player.
func _pass_images(ball: ReboundBall, before: Vector3) -> void:
	if ball.leg == ReboundBall.Leg.DRIVEN or ball.returns >= MOST_RETURNS:
		return
	var source: AbilityDefinition = _find_partner()
	if source == null:
		return
	for image in KiImages.of(self).get_images():
		if image.source != source or ball.images.has(image):
			continue
		if Hits.distance_to_line(image.place, before, ball.place) > _IMAGE_REACH:
			continue
		ball.returns += 1
		image_count += 1
		ball.goal = player.global_position
		ball.speed = _SPEED * (1.0 + _FASTER * ball.returns)
		ball.turn_to(ReboundBall.Leg.BACK, ball.way)
		ball.images[image] = true
		image.way = RiftSpots.flat(ball.place - image.place).normalized()
		KiFx.punch(self, image.place + Vector3.UP * 1.2, ball.get_chest(), 1.2, false)
		_show_strike(ball, 1.2)
		Sfx.play(&"impact", -5.0)
		return


func _find_partner() -> AbilityDefinition:
	for ability in player.loadout.get_abilities():
		if ability.is_on("partner"):
			return ability.definition
	return null


## The rally is over: the enemy lies Staggered, or the body falls at last.
func _drop(ball: ReboundBall) -> void:
	ball.free_pictures()
	if ball.is_dead():
		ball.death.vanishes = false
		ball.death.position = ball.place
		ball.death.velocity = ball.way * _FALL_SPEED + Vector3.UP * 2.0
		var director: DeathDirector = DeathDirector.find(self)
		if director != null:
			director.show_death(ball.death)
	else:
		_put_down(ball)
	if ball.burst != null:
		horde.status.ruptures.release(ball.burst, ball.place)
	DustClouds.puff(self, ball.place + Vector3.UP * 0.2, 0.7)
	ended.emit(ball)


func _put_down(ball: ReboundBall) -> void:
	var index: int = horde.agents.find(ball.serial)
	if index != -1 and not ball.is_dead():
		horde.bodies.set_on_floor(index)
		horde.agents.down_guards[index] = 0.0
		horde.bodies.put_down(index, _STAGGER)


func _show_strike(ball: ReboundBall, size: float) -> void:
	ForceFx.ring(self, ball.get_chest(), 0.9 * size)
	KiFx.ring(self, ball.place, 1.3 * size)
