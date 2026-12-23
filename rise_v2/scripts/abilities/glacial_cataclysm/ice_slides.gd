class_name IceSlides
extends RefCounted
## Frozen bodies that slide over the floor like balls on a pool table.
## Owned by GlacialCataclysmRule.
##
##   var slides: IceSlides = IceSlides.of(self)     null without the Fusion
##   slides.take(index, velocity, source)           Force has pushed it
##   var push: IceSlides.Push = slides.make_push(&"sheer_ice", 30)
##   slides.start(index, way, push)                 slides it by itself
##   slides.find_shot(from, reach)                  the best enemy to strike,
##                                                  and the way to send it
##
## A slider keeps its speed. Each Frozen enemy it strikes slides as well,
## away from the blow. Others are knocked down. At a wall, or at a heavy
## enemy or boss, a slider under half health shatters. Any other thaws there,
## hurt and Staggered.
##
## The limits: one push sets 20 bodies sliding, a body slides once for each
## freeze, and no slide lasts longer than two seconds. The freeze of a slider
## lasts as long as its slide.
##
## An IceSheet laid with the source RINK is so smooth that enemies on it
## slide without being Frozen.

const SOURCE: StringName = &"glacial_cataclysm"
const RINK: StringName = &"the_rink"
const MOST: int = 20
const _MAX_TIME: float = 2.0
const _SLOWEST: float = 13.0
const _FASTEST: float = 19.0
## One ability's pushes within this many ticks count as one.
const _PUSH_TICKS: int = 30
## An enemy that slid without being Frozen can do so again after this.
const _AGAIN_TICKS: int = 180
const _DAMAGE: float = 11.0
const _WALL_DAMAGE: float = 17.0
const _SHATTER_BELOW: float = 0.5
const _REACH: float = 0.75
const _WALL_REACH: float = 0.35
const _DOWN_TIME: float = 2.0
const _MOST_STRIKES: int = 40
const _RINK_TICKS: int = 8
const _STRUCK_FREEZE: float = 2.5
const _SHOT_SAMPLES: int = 10
const _SHOT_WAYS: int = 10
const _SHOT_LENGTH: float = 9.0
const _SHOT_WIDTH: float = 1.1


## What one push may still do. Every body it sets off shares it.
class Push:
	var source: StringName
	var left: int = MOST
	## Walls each body bounces off before it stops.
	var bounces: int = 0
	## True if whoever it strikes is Frozen first, and so slides as well.
	var freezes: bool = false
	var tick: int = 0


## One body on its way.
class Slide:
	var id: int
	var way: Vector3
	var speed: float
	var push: Push
	var bounces_left: int = 0
	var time_left: float = _MAX_TIME
	var age: float = 0.0
	## Where it was a tick ago, and where its trail starts.
	var last: Vector3
	var start: Vector3
	var struck: Dictionary = {}


## Everyone who slides now.
var all: Array[Slide] = []
## Bodies set sliding, shattered at a wall and bounced, since the level
## began.
var slide_count: int = 0
var shatter_count: int = 0
var bounce_count: int = 0
## Called with the start and the end of a finished stretch. For the trails.
var on_stretch: Callable

var _horde: HordeSim
var _player: PlayerController
## The last push of each ability.
var _pushes: Dictionary = {}
## The tick at which each enemy slid, by serial. It waits for its thaw.
var _slid: Dictionary = {}
var _rinks: Array[IceSheet] = []
var _rink_tick: int = -100
var _strikes: int = 0
var _sound_tick: int = 0


static func of(node: Node) -> IceSlides:
	var horde: HordeSim = HordeSim.find(node)
	return horde.bodies.force.slides if horde != null and horde.bodies != null else null


func _init(horde: HordeSim, player: PlayerController) -> void:
	_horde = horde
	_player = player


## Force pushes an enemy at `velocity`. Returns true if the ice has it, and
## it must not be thrown.
func take(index: int, velocity: Vector3, source: StringName) -> bool:
	if _horde.is_agent_heavy(index) or _is_lifted(index):
		return false
	if not can_slide(index):
		# One that has slid, or slides now, still does not fly.
		return _horde.status.ice.is_frozen(index)
	velocity.y = 0.0
	if velocity.length_squared() < 0.01:
		return true
	start(index, velocity.normalized(), _get_push(source), velocity.length())
	return true


func make_push(source: StringName, most: int = MOST) -> Push:
	var push: Push = Push.new()
	push.source = source
	push.left = most
	push.tick = Engine.get_physics_frames()
	push.bounces = _get_bounces(source)
	return push


## Sets an enemy sliding. Returns false if it cannot, or the push is spent.
func start(index: int, way: Vector3, push: Push, speed: float = 16.0) -> bool:
	if push.left <= 0 or not can_slide(index):
		return false
	push.left -= 1
	var agents: HordeAgents = _horde.agents
	var slide: Slide = Slide.new()
	slide.id = agents.serials[index]
	slide.way = way
	slide.speed = clampf(speed, _SLOWEST, _FASTEST)
	slide.push = push
	slide.bounces_left = push.bounces
	slide.last = agents.positions[index]
	slide.start = slide.last
	all.append(slide)
	_slid[slide.id] = Engine.get_physics_frames()
	slide_count += 1
	if not _horde.status.ice.is_frozen(index):
		_horde.bodies.put_down(index, _DOWN_TIME)
	_glide(index, slide)
	FrostFx.chips(_horde, slide.last + Vector3.UP * 0.3)
	return true


## True for a normal enemy that is Frozen or stands on a rink, and has not
## slid yet.
func can_slide(index: int) -> bool:
	if _horde.agents.healths[index] <= 0.0 or _horde.is_agent_heavy(index) or _is_lifted(index) or _slid.has(_horde.agents.serials[index]):
		return false
	return _horde.status.ice.is_frozen(index) or is_on_rink(_horde.agents.positions[index])


func is_on_rink(place: Vector3) -> bool:
	var tick: int = Engine.get_physics_frames()
	if tick - _rink_tick >= _RINK_TICKS:
		_rink_tick = tick
		_rinks = IceSheets.find(_horde).find_from(RINK)
	for sheet in _rinks:
		if sheet.covers(place):
			return true
	return false


## Lets an enemy that has slid do it once more in the same freeze.
func forgive(serial: int) -> void:
	_slid.erase(serial)


## Looks for the Frozen enemy near `from` that can be sent into the most
## others. Returns [index, way], or an empty array.
func find_shot(from: Vector3, reach: float) -> Array:
	var positions: PackedVector3Array = _horde.agents.positions
	var ready: Array[int] = []
	for index in _horde.status.ice.find_frozen_near(from, reach):
		if can_slide(index):
			ready.append(index)
	var best: Array = []
	var best_score: int = -1
	for n in mini(ready.size(), _SHOT_SAMPLES):
		var index: int = ready[n * ready.size() / mini(ready.size(), _SHOT_SAMPLES)]
		var place: Vector3 = positions[index]
		var around: PackedInt32Array = _horde.query_circle(place, _SHOT_LENGTH)
		for turn in mini(around.size(), _SHOT_WAYS):
			# Every way worth trying leads to somebody.
			var way: Vector3 = positions[around[turn * around.size() / mini(around.size(), _SHOT_WAYS)]] - place
			way.y = 0.0
			if way.length() < 0.5:
				way = Vector3.FORWARD
			way = way.normalized()
			var score: int = 0
			for other in around:
				if other != index and Hits.distance_to_line(positions[other], place + way, place + way * _SHOT_LENGTH) < _SHOT_WIDTH:
					score += 3 if _horde.status.ice.is_frozen(other) else 1
			if score > best_score:
				best_score = score
				best = [index, way]
	return best


func step(delta: float) -> void:
	_strikes = 0
	for n in range(all.size() - 1, -1, -1):
		if not _advance(all[n], delta):
			all.remove_at(n)
	if Engine.get_physics_frames() % 10 == 0:
		_forget_thawed()


## Moves one body. Returns false when its slide is over.
func _advance(slide: Slide, delta: float) -> bool:
	var agents: HordeAgents = _horde.agents
	var index: int = agents.find(slide.id)
	if index == -1 or _is_lifted(index):
		_leave_trail(slide)
		return false
	slide.time_left -= delta
	slide.age += delta
	if slide.time_left <= 0.0:
		_leave_trail(slide)
		agents.knock_x[index] = 0.0
		agents.knock_z[index] = 0.0
		return false
	var place: Vector3 = agents.positions[index]
	var moved: float = Vector2(place.x - slide.last.x, place.z - slide.last.z).length()
	var is_stuck: bool = slide.age > delta * 3.0 and moved < slide.speed * delta * 0.3
	slide.last = place
	# The strike comes first: whoever stands at the wall is hit as well.
	if _strike(index, place, slide):
		_leave_trail(slide)
		_stop_at(index, slide)
		return false
	var sides: Vector2 = _find_wall(place, slide.way, agents.radii[index] + _WALL_REACH)
	if is_stuck or sides != Vector2.ZERO:
		_leave_trail(slide)
		if slide.bounces_left <= 0:
			_stop_at(index, slide)
			return false
		_bounce(index, slide, sides)
	_glide(index, slide)
	return true


func _glide(index: int, slide: Slide) -> void:
	var agents: HordeAgents = _horde.agents
	agents.knock_x[index] = slide.way.x * slide.speed
	agents.knock_z[index] = slide.way.z * slide.speed
	if _horde.status.ice.is_frozen(index):
		var slot: int = index * Status.COUNT + Status.Kind.FROZEN
		agents.status_times[slot] = maxf(agents.status_times[slot], 0.15)


## Hits what stands in the way. Returns true if that stops the slider.
func _strike(index: int, place: Vector3, slide: Slide) -> bool:
	var agents: HordeAgents = _horde.agents
	var reach: float = agents.radii[index] + _REACH
	for other in _horde.query_circle(place, reach):
		var serial: int = agents.serials[other]
		if other == index or slide.struck.has(serial) or _is_lifted(other) or _strikes >= _MOST_STRIKES:
			continue
		var away: Vector3 = agents.positions[other] - place
		away.y = 0.0
		if away.dot(slide.way) < -0.1:
			continue
		slide.struck[serial] = true
		_strikes += 1
		if _horde.is_agent_heavy(other):
			_hit_heavy(other, slide)
			return true
		_hit_light(other, away, slide)
	for enemy in Hits.get_big_enemies(_horde):
		if enemy.get_flat_distance_to(place) > reach + enemy.radius or (enemy.global_position - place).dot(slide.way) < 0.0:
			continue
		var hit: HitInfo = _make_hit(_WALL_DAMAGE)
		var ice: BrittleIce = _horde.status.ice.get_boss_ice(enemy)
		enemy.take_hit(hit, slide.way)
		if ice != null:
			ice.stored += hit.damage * (1.0 - ice.share)
		return true
	return false


func _hit_light(other: int, away: Vector3, slide: Slide) -> void:
	var agents: HordeAgents = _horde.agents
	var way: Vector3 = (away.normalized() * 0.75 + slide.way * 0.45).normalized()
	var hit: HitInfo = _make_hit(_DAMAGE)
	_clack(agents.positions[other])
	_horde.damage_agent(other, hit, way)
	if agents.healths[other] <= 0.0:
		return
	if slide.push.freezes and slide.push.left > 0:
		_horde.status.ice.freeze(other, _STRUCK_FREEZE)
	if can_slide(other):
		start(other, way, slide.push, slide.speed)
	elif not _horde.status.ice.is_frozen(other):
		_horde.bodies.put_down(other)
		agents.knock_x[other] += way.x * 4.0
		agents.knock_z[other] += way.z * 4.0


## The ice of a Brittle one stores the whole impact.
func _hit_heavy(other: int, slide: Slide) -> void:
	var hit: HitInfo = _make_hit(_WALL_DAMAGE)
	var ice: BrittleIce = _horde.status.ice.get_ice(other)
	_clack(_horde.agents.positions[other])
	_horde.damage_agent(other, hit, slide.way)
	if ice != null:
		ice.stored += hit.damage * (1.0 - ice.share)


## The end of a slide, at a wall or at something as firm.
func _stop_at(index: int, slide: Slide) -> void:
	var agents: HordeAgents = _horde.agents
	agents.knock_x[index] = 0.0
	agents.knock_z[index] = 0.0
	if agents.healths[index] <= 0.0:
		return
	var hit: HitInfo = _make_hit(_WALL_DAMAGE)
	hit.force = 6.0
	if agents.healths[index] < agents.max_healths[index] * _SHATTER_BELOW:
		hit.damage = agents.healths[index] * 2.0 + 1.0
		shatter_count += 1
		GameEvents.camera_shake_requested.emit(0.08)
	FrostFx.burst(_horde, agents.positions[index], 1.1)
	_horde.damage_agent(index, hit, -slide.way)
	if agents.healths[index] <= 0.0:
		return
	_horde.status.ice.thaw(index)
	_horde.bodies.put_down(index)
	_horde.bodies.force.meet_wall(index)


func _bounce(index: int, slide: Slide, sides: Vector2) -> void:
	slide.bounces_left -= 1
	bounce_count += 1
	if sides == Vector2.ZERO:
		slide.way = -slide.way
	if sides.x != 0.0:
		slide.way.x = -slide.way.x
	if sides.y != 0.0:
		slide.way.z = -slide.way.z
	slide.start = slide.last
	slide.age = 0.0
	# It may strike those it has passed once more.
	slide.struck.clear()
	_clack(slide.last)
	FrostFx.ring(_horde, slide.last, 0.9)
	_horde.damage_agent(index, _make_hit(_DAMAGE * 0.4), slide.way)


## Which of the two axes a wall blocks: (1, 0), (0, 1), both or none.
func _find_wall(place: Vector3, way: Vector3, reach: float) -> Vector2:
	var sides: Vector2 = Vector2.ZERO
	if absf(way.x) > 0.25 and not _horde.nav.is_walkable_at(place + Vector3(signf(way.x) * reach, 0.0, 0.0)):
		sides.x = 1.0
	if absf(way.z) > 0.25 and not _horde.nav.is_walkable_at(place + Vector3(0.0, 0.0, signf(way.z) * reach)):
		sides.y = 1.0
	if sides == Vector2.ZERO and not _horde.nav.is_walkable_at(place + way * reach):
		return Vector2.ONE
	return sides


func _leave_trail(slide: Slide) -> void:
	if on_stretch.is_valid():
		on_stretch.call(slide.start, slide.last)


func _is_lifted(index: int) -> bool:
	return _horde.agents.body_flags[index] & (HordeBodies.Flag.FLYING | HordeBodies.Flag.HANGING) != 0


## The push this ability began a moment ago, or a new one.
func _get_push(source: StringName) -> Push:
	var push: Push = _pushes.get(source)
	if push == null or Engine.get_physics_frames() - push.tick > _PUSH_TICKS:
		push = make_push(source)
		_pushes[source] = push
	return push


## Bank Shot: how many walls the bodies of this ability bounce off.
func _get_bounces(source: StringName) -> int:
	for ability in _player.loadout.get_abilities():
		if ability.definition.id == source:
			return int(ability.value("banks"))
	return 0


func _forget_thawed() -> void:
	var tick: int = Engine.get_physics_frames()
	for serial: int in _slid.keys():
		var index: int = _horde.agents.find(serial)
		if index == -1 or (tick - int(_slid[serial]) > _AGAIN_TICKS and not _horde.status.ice.is_frozen(index)):
			_slid.erase(serial)


func _make_hit(damage: float) -> HitInfo:
	var hit: HitInfo = _player.offense.make_hit(HitInfo.Kind.BLUNT, damage, 0.0, Schools.School.FORCE)
	hit.is_secondary = true
	hit.source = SOURCE
	return hit


## The crack of ice on ice, not more than some ten times a second.
func _clack(place: Vector3) -> void:
	FrostFx.chips(_horde, place + Vector3.UP * 0.8)
	var tick: int = Engine.get_physics_frames()
	if tick - _sound_tick >= 6:
		_sound_tick = tick
		Sfx.play(&"impact", -9.0)
