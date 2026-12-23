class_name RollingComet
extends Node3D
## A burning ball of bodies that rolls straight on (Kinetic Inferno). It
## crushes a group together, picks up the light enemies in its way and grows
## with each. Heavy enemies and bosses are hit, never picked up. At a wall,
## or at the end of its way, it bursts and throws everything it holds.
##
## Made in code by Comet and by Firelift: set the values below, then call
## roll(). The more bodies it has taken, the harder it bursts.

const _GATHER_TIME: float = 0.5
const _SPEED: float = 7.5
const _MAX_DISTANCE: float = 26.0
const _SMALL: float = 0.75
const _GROWTH: float = 0.23
const _GRAB_BEYOND: float = 0.55
const _GRABS_PER_TICK: int = 3
const _CARRY_SPEED: float = 45.0
## From the middle of a body down to its feet, which is where it is held.
const _BODY_MIDDLE: float = 0.9
const _HIT_GAP: float = 0.5
const _PATCH_GAP: float = 1.5
const _BURST_BEYOND: float = 2.0
const _DAMAGE_PER_BODY: float = 0.05
const _WALL_FORCE: float = 22.0
const _DUST_GAP: float = 0.16
## How solid it looks while it hides the player.
const _LEAST_OPACITY: float = 0.2
## The angles that spread the bodies evenly over the ball.
const _GOLDEN: float = 0.618
const _TURN: float = 2.4

var direction: Vector3 = Vector3.FORWARD
## The most bodies it holds.
var capacity: int = 40
## How far around its start it crushes a group together.
var gather_radius: float = 3.0
## Dealt to what it rolls into and cannot pick up.
var roll_hit: HitInfo
## Dealt to everything around it when it bursts, the bodies in it as well.
var burst_hit: HitInfo
## Dealt by the fire it leaves behind on the floor.
var ground_hit: HitInfo
var ground_time: float = 2.5

## Bodies it has picked up. Those that burned to nothing count too.
var taken: int = 0

var _bodies: Array[int] = []
## Which place in the ball each body has, by serial.
var _slots: Dictionary = {}
var _recent: Dictionary = {}
var _age: float = 0.0
var _travelled: float = 0.0
var _patch_left: float = 0.0
var _dust_wait: float = 0.0
var _size: float = _SMALL
var _turned: Basis = Basis.IDENTITY
var _horde: HordeSim
var _ball: MeshInstance3D
var _crown: MeshInstance3D


func roll(source: Node, place: Vector3) -> void:
	_horde = HordeSim.find(source)
	Level.of(source).add_child(self)
	roll_hit.throws = true
	burst_hit.throws = true
	global_position = Vector3(place.x, _horde.nav.height_at(place) + _size, place.z)
	_ball = FireLook.make_visual(FireLook.sphere(), FireLook.ball(2.8))
	(_ball.material_override as ShaderMaterial).set_shader_parameter("brightness", 0.8)
	add_child(_ball)
	_crown = FireLook.make_visual(FireLook.tube(), FireLook.wall(8.0, 1.5))
	add_child(_crown)
	_settle(0.05)
	reset_physics_interpolation()
	for serial in _horde.bodies.force.pick_light(global_position, gather_radius, mini(capacity, 14)):
		_take(serial)
	FireFx.ring(self, global_position, gather_radius)
	ForceFx.burst(self, global_position, gather_radius * 0.7)
	Sfx.play(&"well", -3.0)


func get_body_count() -> int:
	return _bodies.size()


func get_size() -> float:
	return _size


func _physics_process(delta: float) -> void:
	_age += delta
	_drop_the_dead()
	_size = lerpf(_size, _SMALL + _GROWTH * sqrt(float(mini(taken, capacity))), minf(delta * 5.0, 1.0))
	_settle(clampf(_age / _GATHER_TIME, 0.05, 1.0))
	if _age >= _GATHER_TIME:
		if _is_blocked() or _travelled >= _MAX_DISTANCE:
			_burst()
			return
		_advance(delta)
		_pick_up()
		_strike(delta)
	_carry()


func _process(_delta: float) -> void:
	FireLights.offer(self, global_position + Vector3.UP * _size, 1.5 + _size)
	var room: float = ClearView.get_room(self, global_position, _size * 0.6, _size + 1.5)
	for part: MeshInstance3D in [_ball, _crown]:
		(part.material_override as ShaderMaterial).set_shader_parameter("opacity", lerpf(_LEAST_OPACITY, 1.0, room))


func _is_blocked() -> bool:
	return not _horde.nav.is_walkable_at(global_position + direction * maxf(_size * 0.8, 0.8))


func _advance(delta: float) -> void:
	var step: float = _SPEED * delta
	_travelled += step
	var next: Vector3 = global_position + direction * step
	next.y = lerpf(next.y, _horde.nav.height_at(next) + _size * 0.92, minf(delta * 9.0, 1.0))
	global_position = next
	var axis: Vector3 = Vector3.UP.cross(direction).normalized()
	_turned = (Basis(axis, step / _size) * _turned).orthonormalized()
	_ball.basis = _turned.scaled(Vector3.ONE * _size)
	_patch_left -= step
	if _patch_left <= 0.0 and ground_hit != null:
		_patch_left = _PATCH_GAP
		FirePatches.light(self, global_position, clampf(_size * 0.8, 0.8, 1.7), ground_time, ground_hit)
	_dust_wait -= delta
	if _dust_wait <= 0.0:
		_dust_wait = _DUST_GAP
		DustClouds.puff(self, global_position + Vector3.DOWN * _size * 0.8, 0.5 + _size * 0.3, Color(0.13, 0.11, 0.1))
		GameEvents.camera_shake_requested.emit(0.03 + 0.03 * _size)


func _pick_up() -> void:
	var room: int = mini(capacity - _bodies.size(), _GRABS_PER_TICK)
	if room <= 0:
		return
	for serial in _horde.bodies.force.pick_light(global_position, _size + _GRAB_BEYOND, room):
		_take(serial)


func _take(serial: int) -> void:
	_bodies.append(serial)
	_slots[serial] = taken
	taken += 1
	_horde.status.burn.ignite(_horde.agents.find(serial), 4.0, roll_hit.status_power, roll_hit.source)
	if _age > 0.0:
		Sfx.play(&"impact", -12.0)


## Hits what it cannot take: heavy enemies, bosses, and everyone once the
## ball is full.
func _strike(delta: float) -> void:
	for key: int in _recent.keys():
		_recent[key] -= delta
		if _recent[key] <= 0.0:
			_recent.erase(key)
	var agents: HordeAgents = _horde.agents
	var is_full: bool = _bodies.size() >= capacity
	for index in _horde.query_circle(global_position, _size + _GRAB_BEYOND):
		var serial: int = agents.serials[index]
		if _recent.has(serial) or agents.throw_marks[index] & ForceThrows.Mark.CARRIED or not (is_full or _horde.is_agent_heavy(index)):
			continue
		_recent[serial] = _HIT_GAP
		_horde.damage_agent(index, roll_hit, _get_push(agents.positions[index]))
	for enemy in Hits.get_big_enemies(self):
		var key: int = -enemy.get_instance_id()
		if not _recent.has(key) and enemy.get_flat_distance_to(global_position) <= _size + enemy.radius + 0.3:
			_recent[key] = _HIT_GAP
			enemy.take_hit(roll_hit, _get_push(enemy.global_position))
			Sfx.play(&"impact")


## Those it hits are pushed ahead and to the side.
func _get_push(place: Vector3) -> Vector3:
	var away: Vector3 = (place - global_position).slide(Vector3.UP).normalized()
	return (away + direction * 0.6).normalized()


## Holds the bodies on the surface and turns them with it.
func _carry() -> void:
	var agents: HordeAgents = _horde.agents
	var drawn: float = smoothstep(0.0, 1.0, _age / _GATHER_TIME)
	for serial in _bodies:
		var index: int = agents.find(serial)
		var n: int = _slots[serial]
		var height: float = 1.0 - 2.0 * fmod((n + 0.5) * _GOLDEN, 1.0)
		var width: float = sqrt(1.0 - height * height)
		var out: Vector3 = _turned * Vector3(cos(n * _TURN) * width, height, sin(n * _TURN) * width)
		var slot: Vector3 = global_position + out * _size * 0.8 + Vector3.DOWN * _BODY_MIDDLE
		slot.y = maxf(slot.y, global_position.y - _size - 0.3)
		_horde.bodies.carry(index, slot, lerpf(8.0, _CARRY_SPEED, drawn))
		# The hover height follows too slowly for a ball that rolls.
		agents.positions[index].y = lerpf(agents.positions[index].y, slot.y, 0.15 + 0.6 * drawn)


func _drop_the_dead() -> void:
	for n in range(_bodies.size() - 1, -1, -1):
		if _horde.agents.find(_bodies[n]) == -1:
			_slots.erase(_bodies[n])
			_bodies.remove_at(n)


func _burst() -> void:
	for serial in _bodies:
		_horde.agents.throw_marks[_horde.agents.find(serial)] &= ~ForceThrows.Mark.CARRIED
	burst_hit.damage *= 1.0 + _DAMAGE_PER_BODY * mini(taken, capacity)
	burst_hit.impact_damage = burst_hit.damage * 0.25
	burst_hit.lift = 0.8
	var reach: float = _size + _BURST_BEYOND
	Hits.circle(self, global_position, reach, burst_hit)
	Destruction.blast(get_tree(), global_position + direction * _size, reach, _WALL_FORCE)
	FireFx.burst(self, global_position, reach)
	FireFx.pillar(self, global_position + Vector3.DOWN * _size, _size * 0.7, 4.0 + _size * 1.5, 0.6)
	if ground_hit != null:
		FirePatches.light(self, global_position, reach * 0.6, ground_time * 1.5, ground_hit)
	GameEvents.camera_shake_requested.emit(0.3 + 0.2 * _size)
	Sfx.play(&"blast")
	queue_free()


func _settle(share: float) -> void:
	_ball.scale = Vector3.ONE * _size * share
	_crown.scale = Vector3(_size * 1.05, _size * 2.3, _size * 1.05) * share
	_crown.position.y = _size * 0.45 * share
