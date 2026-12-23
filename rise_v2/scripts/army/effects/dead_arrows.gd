class_name DeadArrows
extends Node3D
## The archers' arrows in flight, and the arrows of Black Rain.
##
## Attach to a Node3D child of Army, named "Arrows".
##
## An arrow is a few numbers in an object, drawn in one batch. It hits
## where it was aimed when it gets there. With `pierces`, one that kills
## flies on into the enemy behind.

class Arrow:
	extends RefCounted
	var position: Vector3
	var target: Vector3
	var direction: Vector3
	var hit: HitInfo
	var radius: float = 0.8
	var pierces: bool = false
	var bursts: bool = false
	## Pyre Archers: it spreads fire. One that burns lights its victim too.
	var spreads: bool = false
	var burns: bool = false
	var kills_left: int = 4
	var time_left: float = 0.0
	## Rain falls and stays stuck in the floor. It deals no damage itself.
	var is_rain: bool = false
	var stuck: float = -1.0

const _CAPACITY: int = 160
const _SPEED: float = 42.0
const _RAIN_SPEED: float = 34.0
const _STUCK_TIME: float = 0.9
const _CHEST: Vector3 = Vector3(0.0, 0.9, 0.0)
## How far behind a dead enemy the arrow looks for the next one, in meters.
const _REACH_BEHIND: float = 6.0
const _BURNS_EVERY: int = 3
const _BURN_TIME: float = 4.0
const _BURN_POWER: float = 3.0
## How far fire jumps from a Burning victim, and to how many.
const _SPREAD_RADIUS: float = 2.4
const _MOST_SPREAD: int = 6

var _arrows: Array[Arrow] = []
var _batch: MultiMesh
var _fire_count: int = 0
## The flames on burning arrows. Made with the first of them.
var _flames: FlameCards


func _ready() -> void:
	var pieces: MeshPieces = MeshPieces.new()
	pieces.glow = 1.0
	pieces.rod(Vector3(0.0, 0.0, 0.55), Vector3(0.0, 0.0, -0.5), 0.022, SummonLooks.GLOW)
	pieces.rod(Vector3(0.0, 0.0, -0.45), Vector3(0.0, 0.0, -0.72), 0.06, SummonLooks.GLOW, 0.0)
	pieces.rod(Vector3(0.0, 0.0, 1.5), Vector3(0.0, 0.0, 0.5), 0.0, Color(0.3, 0.1, 0.5), 0.03)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://shaders/bone_prop.gdshader")
	_batch = PooledBatch.add_to(self, pieces.commit(), material, _CAPACITY, false)


## Shoots from `from` at an enemy standing at `target`.
func shoot(from: Vector3, target: Vector3, hit: HitInfo, radius: float, pierces: bool, bursts: bool, spreads: bool = false) -> void:
	var arrow: Arrow = _add()
	if arrow == null:
		return
	arrow.position = from
	arrow.hit = hit
	arrow.radius = radius
	arrow.pierces = pierces
	arrow.bursts = bursts
	arrow.spreads = spreads
	if spreads:
		_fire_count += 1
		arrow.burns = _fire_count % _BURNS_EVERY == 0
	_aim(arrow, target)


## The arrows that are on their way to an enemy. For portals, like the next
## two.
func get_flying() -> Array[Arrow]:
	return _arrows.filter(func(arrow: Arrow) -> bool: return not arrow.is_rain and arrow.time_left > 0.0)


## Puts an arrow somewhere else and aims it anew.
func redirect(arrow: Arrow, place: Vector3, target: Vector3) -> void:
	arrow.position = place
	_aim(arrow, target)


## A second arrow like this one. Null if there are too many.
func copy(arrow: Arrow) -> Arrow:
	var twin: Arrow = _add()
	if twin != null:
		for key: String in ["position", "target", "direction", "hit", "radius", "pierces", "bursts", "spreads", "burns", "kills_left", "time_left"]:
			twin.set(key, arrow.get(key))
	return twin


## One arrow of a volley that goes straight up and is gone.
func shoot_up(from: Vector3) -> void:
	var arrow: Arrow = _add()
	if arrow == null:
		return
	arrow.position = from
	arrow.is_rain = true
	arrow.direction = Vector3(randf_range(-0.12, 0.12), 1.0, randf_range(-0.12, 0.12)).normalized()
	arrow.time_left = 0.5
	arrow.stuck = _STUCK_TIME


## One arrow that falls onto `place` and stays there for a moment.
func drop(place: Vector3) -> void:
	var arrow: Arrow = _add()
	if arrow == null:
		return
	arrow.is_rain = true
	arrow.direction = Vector3(randf_range(-0.12, 0.12), -1.0, randf_range(-0.12, 0.12)).normalized()
	arrow.position = place - arrow.direction * 11.0
	arrow.time_left = 10.6 / _RAIN_SPEED


func _physics_process(delta: float) -> void:
	for n in range(_arrows.size() - 1, -1, -1):
		var arrow: Arrow = _arrows[n]
		if arrow.time_left > 0.0:
			arrow.time_left -= delta
			arrow.position += arrow.direction * (_RAIN_SPEED if arrow.is_rain else _SPEED) * delta
			if arrow.time_left > 0.0:
				continue
			if not arrow.is_rain and _strike(arrow):
				continue
		if arrow.is_rain:
			arrow.stuck = maxf(arrow.stuck, 0.0) + delta
			if arrow.stuck < _STUCK_TIME:
				continue
		_arrows.remove_at(n)


func _process(_delta: float) -> void:
	var ahead: float = Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second
	for n in _arrows.size():
		var arrow: Arrow = _arrows[n]
		var place: Vector3 = arrow.position
		if arrow.time_left > 0.0:
			place += arrow.direction * (_RAIN_SPEED if arrow.is_rain else _SPEED) * ahead
		var up: Vector3 = Vector3.UP if absf(arrow.direction.y) < 0.9 else Vector3.RIGHT
		_batch.set_instance_transform(n, Transform3D(Basis.looking_at(arrow.direction, up), place))
		_batch.set_instance_color(n, Color(1.0, 1.0, 1.0, 1.0))
	_batch.visible_instance_count = _arrows.size()
	_show_flames(ahead)


## Pyre Archers. Fire on the victim jumps to those beside it.
func _spread_fire(arrow: Arrow, horde: HordeSim, victim: int) -> void:
	var burn: BurnRules = horde.status.burn
	var player: PlayerController = PlayerController.find(self)
	var power: float = _BURN_POWER * player.stats.get_damage_multiplier(Schools.School.FIRE)
	var seconds: float = _BURN_TIME * player.stats.get_duration_multiplier()
	if not burn.is_burning(victim):
		if arrow.burns:
			burn.ignite(victim, seconds, power, arrow.hit.source)
			FireFx.embers(self, arrow.target + Vector3.UP)
		return
	var lit: int = 0
	for index in horde.query_circle(arrow.target, _SPREAD_RADIUS):
		if lit >= _MOST_SPREAD:
			break
		if index != victim and not burn.is_burning(index):
			lit += 1
			burn.ignite(index, seconds, power, arrow.hit.source)
	if lit > 0:
		FireFx.ring(self, arrow.target, _SPREAD_RADIUS)
		FireFx.embers(self, arrow.target + Vector3.UP)


func _show_flames(ahead: float) -> void:
	if _flames == null:
		if _fire_count == 0:
			return
		_flames = FlameCards.make(_CAPACITY)
		add_child(_flames)
	_flames.clear()
	for arrow in _arrows:
		if arrow.burns and arrow.time_left > 0.0:
			_flames.add(arrow.position + arrow.direction * _SPEED * ahead + Vector3.DOWN * 0.15, 0.4, 0.6, arrow.radius, 1.2)
	_flames.show_cards()


func _add() -> Arrow:
	if _arrows.size() >= _CAPACITY:
		return null
	var arrow: Arrow = Arrow.new()
	_arrows.append(arrow)
	return arrow


func _aim(arrow: Arrow, target: Vector3) -> void:
	arrow.target = target
	var way: Vector3 = target + _CHEST - arrow.position
	arrow.time_left = maxf(way.length() / _SPEED, 0.01)
	arrow.direction = way.normalized() if way.length_squared() > 0.001 else Vector3.FORWARD


## The arrow has arrived. Returns true if it flies on.
func _strike(arrow: Arrow) -> bool:
	var horde: HordeSim = HordeSim.find(self)
	# The enemy may have walked on a little.
	var victim: int = horde.find_nearest(arrow.target, 1.6)
	if victim != -1:
		arrow.target = horde.get_agent_position(victim)
	if arrow.spreads and victim != -1:
		_spread_fire(arrow, horde, victim)
	Hits.circle(self, arrow.target, arrow.radius, arrow.hit)
	if arrow.bursts:
		GraveFlash.spawn(Level.of(self), arrow.target, arrow.radius, 0.22)
	if not arrow.pierces or victim == -1 or horde.get_agent_health(victim) > 0.0 or arrow.kills_left <= 0:
		return false
	arrow.kills_left -= 1
	var behind: Vector3 = arrow.direction
	behind.y = 0.0
	behind = behind.normalized()
	var next: int = horde.find_nearest(arrow.target + behind * _REACH_BEHIND * 0.5, _REACH_BEHIND * 0.5)
	if next == -1:
		return false
	_aim(arrow, horde.get_agent_position(next))
	return true
