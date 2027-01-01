class_name BossAttacks
extends RefCounted
## The attacks that the bosses' moves are made of. Owned by a BossBrain, as
## `attacks`. Each one marks the ground first and then strikes there.
##
## Those that end in a wait are awaited: arc(), circle(), charge(), leap(),
## breath(). The others are let loose and go on by themselves.
##
## All damage goes through EnemyAttacks, which adds the floor's own strength.

## A blow with this reach upward can be jumped over.
const LOW: float = 1.1
const HIGH: float = 3.0
const _BREATH_BEAT: float = 0.22
const _BLINK_TRIES: int = 12
const _WALL_REACH: float = 2.2

var _brain: BossBrain
var _enemy: BigEnemy


func _init(brain: BossBrain) -> void:
	_brain = brain
	_enemy = brain.enemy


# ------------------------------------------------------------------- Awaited


## A swing in front of the boss. `half_degrees` to each side, `side` turns it.
func arc(reach: float, half_degrees: float, damage: float, seconds: float, height: float = LOW, side: float = 0.0) -> void:
	var place: Vector3 = _enemy.global_position
	var way: Vector3 = _brain.facing().rotated(Vector3.UP, -deg_to_rad(side))
	var half: float = deg_to_rad(half_degrees)
	Telegraph.arc(_level(), place, way, reach, half, seconds)
	await _brain.wait(seconds)
	Sfx.play(&"heavy_swing")
	EnemyAttacks.hit_arc(_brain, place, way, reach, half, damage, height)
	Destruction.blast(_enemy.get_tree(), place + way * reach * 0.6 + Vector3.UP, reach * 0.4, 24.0)


## A blow on one place.
func circle(center: Vector3, radius: float, damage: float, seconds: float, height: float = HIGH) -> void:
	Telegraph.circle(_level(), center, radius, seconds)
	await _brain.wait(seconds)
	EnemyAttacks.hit_circle(_brain, center, radius, damage, height)
	thud(center, radius)


## A straight rush. `seconds` is the warning, and BossCharge adds what the
## player's powers add to it. Returns true if it ran into something, which leaves the
## boss open for a moment.
func charge(length: float, speed: float, width: float, damage: float, seconds: float) -> bool:
	var rush: BossCharge = BossCharge.new(_enemy)
	rush.speed = speed
	rush.duration = length / speed
	rush.windup = seconds
	rush.width = width
	rush.damage = damage
	rush.wall_force = 34.0
	_brain.moves_itself = true
	rush.begin(_brain.player.global_position)
	var result: BossCharge.Result = BossCharge.Result.RUNNING
	while result == BossCharge.Result.RUNNING:
		result = rush.tick(_brain.player, await _brain.tick())
	_brain.moves_itself = false
	return result != BossCharge.Result.FINISHED


## Jumps onto a place and strikes the ground around it.
func leap(target: Vector3, radius: float, damage: float, seconds: float) -> void:
	var from: Vector3 = _enemy.global_position
	target = _find_room(target, from)
	Telegraph.circle(_level(), target, radius, seconds)
	_enemy.face(target - from)
	_brain.moves_itself = true
	var pace: Vector3 = (target - from).slide(Vector3.UP) / seconds
	pace.y = _enemy.gravity * seconds * 0.5 + (target.y - from.y) / seconds
	var left: float = seconds
	while left > 0.0:
		var delta: float = await _brain.tick()
		left -= delta
		pace.y -= _enemy.gravity * delta
		# In slowed time the clock runs slower, so the body must too.
		_enemy.velocity = pace * EnemyAttacks.tempo
		_enemy.move_and_slide()
	_brain.moves_itself = false
	EnemyAttacks.hit_circle(_brain, _enemy.global_position, radius, damage, HIGH)
	thud(_enemy.global_position, radius)


## A cone of fire out of `joint` that follows the player slowly.
func breath(joint: StringName, reach: float, half_degrees: float, damage: float, seconds: float, color: Color, burns: bool) -> void:
	var fire: BossBreath = BossBreath.start(_enemy, _brain.rig.joints[joint], reach, half_degrees, color)
	var half: float = deg_to_rad(half_degrees)
	var left: float = seconds
	var beat: float = 0.0
	Sfx.play(&"fire_breath")
	while left > 0.0:
		var delta: float = await _brain.tick()
		left -= delta
		beat -= delta
		if beat > 0.0:
			continue
		beat = _BREATH_BEAT
		EnemyAttacks.hit_arc(_brain, _enemy.global_position, _brain.facing(), reach, half, damage, HIGH)
		if burns and randf() < 0.5:
			var place: Vector3 = _brain.ahead(randf_range(5.0, reach), randf_range(-2.0, 2.0))
			HazardPool.spawn(_level(), _ground(place), 1.7, 4.5, damage * 0.7)
	fire.stop()


# --------------------------------------------------------------- Let loose


## A wall of force that spreads over the floor. Jump.
func ring(origin: Vector3, reach: float, speed: float, damage: float) -> void:
	ShockwaveRing.spawn(_level(), origin, reach, speed, damage, _enemy)


## Something breaks out of the ground at one place.
func burst(place: Vector3, radius: float, seconds: float, damage: float, look: StringName, burns: float = 0.0, stays: float = 0.45) -> void:
	var nav: NavGrid = HordeSim.find(_enemy).nav
	if not nav.is_walkable_at(place):
		return
	var level: Node = _level()
	var hazard: HazardCircle = HazardCircle.spawn(level, _ground(place), radius, seconds, damage)
	hazard.striker = _enemy
	hazard.on_burst = func(at: Vector3) -> void:
		GroundSpikes.spawn(level, at, radius, look, stays)
		if burns > 0.0:
			HazardPool.spawn(level, at, radius, burns, damage * 0.4, GroundSpikes.LOOKS[look][0])


## A row of them that runs away from `from`.
func row(from: Vector3, way: Vector3, count: int, step: float, radius: float, damage: float, look: StringName, first: float = 0.7, gap: float = 0.09) -> void:
	for n in count:
		burst(from + way * step * (n + 1), radius, first + gap * n, damage, look)


## Thrown high. The first lands on the player, the others around them.
func lobs(joint: StringName, count: int, spread: float, radius: float, damage: float, look: StringName, seconds: float = 1.2, burns: float = 0.0) -> void:
	var from: Vector3 = _brain.rig.get_place(joint)
	for n in count:
		var place: Vector3 = _brain.player.global_position
		if n > 0:
			place += Vector3.RIGHT.rotated(Vector3.UP, TAU * n / count + randf()) * randf_range(0.35, 1.0) * spread
		var time: float = seconds + n * 0.07
		EnemyLob.throw(_level(), from, _ground(place), time, look, radius * 0.24)
		burst(place, radius, time, damage, look, burns)
	Sfx.play(&"spell")


## Others of the floor come to help, out of the ground around the boss.
func call_help(type_id: int, count: int, look: StringName, nearest: float = 4.0, furthest: float = 9.0) -> void:
	var horde: HordeSim = HordeSim.find(_enemy)
	for n in count:
		var spot: Vector3 = _enemy.global_position + Vector3.RIGHT.rotated(Vector3.UP, TAU * n / count + randf() * 0.5) * randf_range(nearest, furthest)
		if not horde.nav.is_walkable_at(spot):
			continue
		spot = _ground(spot)
		GroundSpikes.spawn(_level(), spot, 0.7, look)
		horde.spawn(type_id, spot + Vector3.DOWN * 1.8)
	Sfx.play(&"raise")


## Draws the player in. Whatever the boss does next had better be dodged.
func pull(radius: float, seconds: float, strength: float, color: Color) -> void:
	var star: StarPull = StarPull.spawn(_level(), _enemy.global_position, radius, seconds, color)
	star.strength = strength


## Vanishes and stands somewhere else, facing the player. If something is in the
## way there, it looks for another place around the player, as far away.
func blink(place: Vector3) -> void:
	puff()
	var player: Vector3 = _brain.player.global_position
	for n in _BLINK_TRIES:
		var turned: float = TAU * n / _BLINK_TRIES
		var spot: Vector3 = player + (place - player).rotated(Vector3.UP, turned)
		if HordeSim.find(_enemy).is_reachable(spot) and has_room(spot):
			_enemy.global_position = _ground(spot)
			_enemy.reset_physics_interpolation()
			break
	_enemy.face(_brain.to_player())
	puff()


func puff() -> void:
	var gore: DeathDirector = DeathDirector.find(_enemy)
	if gore == null:
		return
	for n in 3:
		gore.bursts.fire(_enemy.global_position + Vector3.UP * _enemy.body_scale * (0.4 + n * 0.5), Vector3.UP, _enemy.body_scale, _brain.rig.look.blood)
	Sfx.play(&"wraith_whisper", 4.0)


## The weight of a blow: dust, noise, and whatever stands there breaks.
func thud(place: Vector3, radius: float) -> void:
	BlastRing.spawn(_level(), place, radius)
	GroundSpikes.spawn(_level(), place, radius * 0.7, &"rubble", 0.25, 0.5)
	Destruction.blast(_enemy.get_tree(), place + Vector3.UP, radius, 34.0)
	GameEvents.camera_shake_requested.emit(clampf(radius * 0.16, 0.3, 0.9))
	Sfx.play(&"heavy_blow")


## True if the whole body fits on a place, and the player can be seen from it.
func has_room(place: Vector3) -> bool:
	var nav: NavGrid = HordeSim.find(_enemy).nav
	for n in 8:
		var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 8.0) * (_enemy.radius + 0.8)
		if not nav.is_walkable_at(place + side):
			return false
	# Not all the way: a player who stands at a wall is in a cell with the wall.
	return nav.has_clear_line(place, _brain.player.global_position.move_toward(place, _WALL_REACH))


## `target`, or the nearest place with room on the way back to `from`.
func _find_room(target: Vector3, from: Vector3) -> Vector3:
	for n in 5:
		var place: Vector3 = target.lerp(from, n / 5.0)
		if has_room(place):
			return _ground(place)
	return from


func _ground(place: Vector3) -> Vector3:
	var nav: NavGrid = HordeSim.find(_enemy).nav
	if nav.is_walkable_at(place):
		place.y = nav.height_at(place)
	return place


func _level() -> Node:
	return Level.of(_enemy)
