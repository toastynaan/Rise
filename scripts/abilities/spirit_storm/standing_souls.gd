class_name StandingSouls
extends Node3D
## The souls that stand on the floor with Spirit Storm, 20 at most. It keeps
## their time, walks those that have a goal and draws them all in one batch.
## A thin current joins souls that stand close: the bridge lightning can use.
##
##   souls.add(place, yaw, size, death)   null if there was no room
##   souls.nearest(from, reach, used)     `used` holds ids to leave out
##   souls.light(soul)                    it flares
##   souls.send_home(soul)                it flies to the player and pays
##   souls.take(soul)                     it is gone and pays nothing
##
## Owned by SpiritStormRule. Get it with SpiritStormRule.get_souls(self).

const MOST: int = 20
const STAND_TIME: float = 3.0
## The longest a soul stands, whatever holds it, but for a march.
const LONGEST: float = 8.0
const TINT: Color = Color(0.5, 1.0, 0.86)
const _LINK: float = 4.0
const _LINK_TICKS: int = 7
const _LINK_TIME: float = 0.42
const _FADE: float = 0.35
const _LIFT: float = 0.14

## Told who gets a soul that goes home: func(death: DeathInfo).
var pay: Callable = Callable()
var all: Array[StandingSoul] = []

var _next_id: int = 1
var _time: float = 0.0
var _bodies: BodyOverlay
var _nav: NavGrid


func add(place: Vector3, yaw: float, size: float, death: DeathInfo) -> StandingSoul:
	if all.size() >= MOST and not _make_room():
		return null
	var soul: StandingSoul = StandingSoul.new()
	soul.id = _next_id
	_next_id += 1
	soul.place = RiftSpots.on_floor(HordeSim.find(self), place)
	soul.before = soul.place
	soul.yaw = yaw
	soul.size = size
	soul.left = STAND_TIME
	soul.death = death
	if death != null:
		soul.body = BodyKind.of(death.type)
	all.append(soul)
	return soul


func nearest(from: Vector3, reach: float, used: Dictionary = {}) -> StandingSoul:
	var best: StandingSoul = null
	var best_distance: float = reach * reach
	for soul in all:
		if soul.is_carried or used.has(soul.id):
			continue
		var distance: float = from.distance_squared_to(soul.place)
		if distance <= best_distance:
			best_distance = distance
			best = soul
	return best


func light(soul: StandingSoul) -> void:
	soul.glow = 1.0


func send_home(soul: StandingSoul) -> void:
	take(soul)
	if soul.death != null:
		soul.death.position = soul.place
		pay.call(soul.death)
	else:
		SoulFx.tear(self, soul.place, soul.yaw, soul.body)


func take(soul: StandingSoul) -> void:
	all.erase(soul)


## True while it still stands somewhere.
func has(soul: StandingSoul) -> bool:
	return soul in all


## The oldest one that nothing holds flies home.
func _make_room() -> bool:
	for soul in all:
		if not soul.is_kept and not soul.is_tied and not soul.is_carried:
			send_home(soul)
			return true
	return false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_nav = HordeSim.find(self).nav
	var ghost: ShaderMaterial = SoulLook.ghost_material()
	ghost.set_shader_parameter("deep", Color(0.14, 0.58, 0.62))
	ghost.set_shader_parameter("pale", Color(0.8, 1.0, 0.92))
	ghost.set_shader_parameter("body", 0.24)
	ghost.set_shader_parameter("outline", 0.9)
	ghost.set_shader_parameter("fray", Vector2(0.05, 0.7))
	ghost.set_shader_parameter("leg_swing", 0.6)
	_bodies = BodyOverlay.make(self, MannequinSpec.ALL_PARTS, ghost, MOST)


func _physics_process(delta: float) -> void:
	for soul in all.duplicate():
		soul.before = soul.place
		soul.age += delta
		soul.glow = maxf(soul.glow - delta * 2.5, 0.0)
		if soul.is_carried:
			continue
		if soul.is_walking():
			_walk(soul, delta)
		elif soul.is_tied and soul.age < LONGEST:
			continue
		else:
			soul.left -= delta
			if soul.left <= 0.0:
				send_home(soul)
	if Engine.get_physics_frames() % _LINK_TICKS == 0:
		_join()


func _walk(soul: StandingSoul, delta: float) -> void:
	var way: Vector3 = RiftSpots.flat(soul.goal - soul.place)
	var stride: float = soul.pace * delta
	if way.length() <= stride:
		soul.goal = Vector3.INF
		return
	soul.yaw = lerp_angle(soul.yaw, atan2(-way.x, -way.z), minf(12.0 * delta, 1.0))
	var next: Vector3 = soul.place + way.normalized() * stride
	if not _nav.is_walkable_at(next):
		soul.goal = Vector3.INF
		return
	next.y = lerpf(soul.place.y, _nav.height_at(next), 0.3)
	soul.place = next


## A thin thread from each soul to the nearest one after it.
func _join() -> void:
	for n in all.size():
		var soul: StandingSoul = all[n]
		var other: StandingSoul = null
		var best: float = _LINK * _LINK
		for m in range(n + 1, all.size()):
			var distance: float = soul.place.distance_squared_to(all[m].place)
			if distance < best and not all[m].is_carried:
				best = distance
				other = all[m]
		if other != null and not soul.is_carried:
			LightningBolts.draw(self, _chest(soul), _chest(other), 0.07, _LINK_TIME, 0.0, TINT)


func _chest(soul: StandingSoul) -> Vector3:
	return soul.place + Vector3.UP * 1.15 * soul.size


func _process(delta: float) -> void:
	_time += delta
	var fraction: float = Engine.get_physics_interpolation_fraction()
	_bodies.begin()
	for n in all.size():
		var soul: StandingSoul = all[n]
		var size: float = soul.size
		if soul.is_carried:
			size *= 0.42
		var strength: float = 0.72 * minf(soul.age / 0.2, 1.0)
		if not soul.is_tied and not soul.is_walking():
			strength *= clampf(soul.left / _FADE, 0.4, 1.0)
		var sway: Vector3 = Vector3(0.0, _LIFT + 0.05 * sin(_time * 2.4 + soul.id), 0.0)
		# A current through it pulls it straight for a moment.
		var shape: Vector3 = Vector3(1.0 - soul.glow * 0.12, 1.0 + soul.glow * 0.14, 1.0 - soul.glow * 0.12) * size
		var at: Transform3D = Transform3D(Basis(Vector3.UP, soul.yaw) * Basis.from_scale(shape), soul.before.lerp(soul.place, fraction) + sway)
		var walk: float = _time * 11.0 if soul.is_walking() else 0.0
		_bodies.add(soul.body, at, Color(fmod(soul.id * 0.137, 1.0), strength * (1.0 + soul.glow * 1.1), walk, 0.0))
	_bodies.finish()
