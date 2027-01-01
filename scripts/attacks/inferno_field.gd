class_name InfernoField
extends Node3D
## One fire of Inferno. The burning floor itself is a FirePatch. This node
## feeds it, moves it and turns it into a whirl.
##
## Made in code by the Inferno ability: set the values and call burn().

const _FEED_TIME: float = 0.35
## The dead can add this many seconds at most.
const _MAX_FED: float = 6.0
const _CREEP_SPEED: float = 1.3
const _CREEP_BEAT: float = 0.5
const _CREEP_RANGE: float = 9.0
const _GROUP_RADIUS: float = 3.0
const _PULL_SCALE: float = 1.7
const _PULL_SPEED: float = 3.2
const _WHIRL_HEIGHT: float = 5.5
const _MAX_CARRIED: int = 8
const _CARRY_TIME: float = 1.5
const _CARRY_SPEED: float = 9.0
const _SPIN: float = 5.5
const _FLING_SPEED: float = 9.0
const _POOL_SHADER: Shader = preload("res://shaders/blood_pool.gdshader")

## True: every enemy that dies in it makes it last longer.
var feeds: bool = false
## True: it moves toward the nearest crowd.
var creeps: bool = false
## Given: it is a tornado, and flung bodies land with this.
var whirl_hit: HitInfo
## Crimson Inferno: whom the fire feeds, and the share of full health each
## enemy that dies in it gives.
var drinker: PlayerController
var drink_share: float = 0.0

## Frostfire: seconds until fire turns to frost and back. 0 is off. Then
## what the frost does.
var turn_time: float = 0.0
var frost_hit: HitInfo

var _patch: FirePatch
var _fire_hit: HitInfo
var _turn_wait: float = 0.0
var _horde: HordeSim
var _fed: float = 0.0
var _goal: Vector3 = Targeting.NONE
var _goal_wait: float = 0.0
var _age: float = 0.0
## Bodies the whirl holds: serial to seconds left.
var _carried: Dictionary = {}
var _curtains: Array[MeshInstance3D] = []
## The blood under the flames of a Crimson Inferno.
var _pool: MeshInstance3D


## Lights the fire. Returns false where there is no floor.
func burn(source: Node, place: Vector3, radius: float, seconds: float, hit: HitInfo) -> bool:
	_patch = FirePatches.light(source, place, radius, seconds, hit)
	if _patch == null:
		return false
	_fire_hit = hit
	_turn_wait = turn_time
	_horde = HordeSim.find(source)
	Level.of(source).add_child(self)
	global_position = _patch.position
	reset_physics_interpolation()
	if drinker != null:
		_add_pool()
	if feeds or drinker != null:
		_horde.agent_killed.connect(_on_agent_killed)
	if whirl_hit != null:
		_add_curtains()
	FireFx.ring(self, _patch.position, radius)
	return true


func get_patch() -> FirePatch:
	return _patch


func _physics_process(delta: float) -> void:
	_age += delta
	if not _patch.is_burning():
		_drop_all()
		queue_free()
		return
	if creeps:
		_creep(delta)
	if turn_time > 0.0:
		_take_turns(delta)
	if whirl_hit != null:
		_whirl(delta)
	global_position = _patch.position


func _on_agent_killed(death: DeathInfo) -> void:
	if not _patch.covers(death.position):
		return
	if drinker != null:
		_drink(death)
	if feeds and _fed < _MAX_FED:
		_fed += _FEED_TIME
		_patch.time_left += _FEED_TIME
		_patch.flare = maxf(_patch.flare, 0.6)


## The blood of the dead runs through the fire to the player.
func _drink(death: DeathInfo) -> void:
	drinker.blood.heal_share(drink_share)
	_patch.flare = maxf(_patch.flare, 0.6)
	BloodFx.tendril(self, death.position + Vector3.UP * death.body_scale, _patch.position + Vector3.UP * 0.15, 0.16)
	for n in 2:
		BloodFx.draw_in(self, _patch.position + Vector3.UP * 0.3, drinker, 0.24, 0.1 + 0.08 * n)


func _creep(delta: float) -> void:
	_goal_wait -= delta
	if _goal_wait <= 0.0:
		_goal_wait = _CREEP_BEAT
		_goal = Targeting.densest(self, _patch.position, _CREEP_RANGE, _GROUP_RADIUS)
	if not _goal.is_finite():
		return
	var way: Vector3 = _goal - _patch.position
	way.y = 0.0
	if way.length() < 0.3:
		return
	var next: Vector3 = _patch.position + way.normalized() * _CREEP_SPEED * delta
	if _horde.nav.is_walkable_at(next):
		next.y = _horde.nav.height_at(next)
		_patch.position = next


## Fire, then frost, then fire. Each finds the other's victims still there.
func _take_turns(delta: float) -> void:
	_turn_wait -= delta
	var is_frost: bool = _patch.hit == frost_hit
	_patch.flame_height = move_toward(_patch.flame_height, 0.0 if is_frost else 1.0, delta * 5.0)
	if _turn_wait > 0.0:
		return
	_turn_wait = turn_time
	_patch.wait = 0.0
	if is_frost:
		_patch.hit = _fire_hit
		_patch.flare_up()
		FireFx.ring(self, _patch.position, _patch.radius)
		return
	_patch.hit = frost_hit
	IceSheets.lay(self, _patch.position, _patch.radius, minf(turn_time, _patch.time_left), ThermalShockRule.FROSTFIRE)
	IceSpikes.ring(self, _patch.position, _patch.radius * 0.95, 0.8, turn_time * 0.6)
	IceSpikes.ring(self, _patch.position, _patch.radius * 0.5, 0.5, turn_time * 0.6)
	FrostFx.burst(self, _patch.position, _patch.radius)


## Drags the crowd in, and spins the lightest up around the middle.
func _whirl(delta: float) -> void:
	_horde.pull_circle(_patch.position, _patch.radius * _PULL_SCALE, _PULL_SPEED)
	if _carried.size() < _MAX_CARRIED:
		for serial in _horde.bodies.force.pick_light(_patch.position, _patch.radius * 0.8, 2):
			if not _carried.has(serial) and _carried.size() < _MAX_CARRIED:
				_carried[serial] = _CARRY_TIME * randf_range(0.8, 1.3)
	for serial: int in _carried.keys():
		_carried[serial] -= delta
		var index: int = _horde.agents.find(serial)
		if index == -1:
			_carried.erase(serial)
		elif _carried[serial] <= 0.0:
			_carried.erase(serial)
			_fling(index)
		else:
			var share: float = 1.0 - clampf(_carried[serial] / _CARRY_TIME, 0.0, 1.0)
			var angle: float = _age * _SPIN + serial * 1.3
			var out: float = lerpf(0.9, 1.9, share)
			var slot: Vector3 = _patch.position + Vector3(cos(angle) * out, 0.6 + share * 3.0, -sin(angle) * out)
			_horde.bodies.carry(index, slot, _CARRY_SPEED)


## The whirl lets a body go outward, over the crowd.
func _fling(index: int) -> void:
	_horde.agents.throw_marks[index] &= ~ForceThrows.Mark.CARRIED
	var away: Vector3 = _horde.agents.positions[index] - _patch.position
	away.y = 0.0
	_horde.bodies.toss(index, away.normalized() * _FLING_SPEED + Vector3.UP * 4.0, whirl_hit.damage, whirl_hit.source)


func _drop_all() -> void:
	for serial: int in _carried:
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_fling(index)
	_carried.clear()


func _add_curtains() -> void:
	for n in 2:
		var curtain: MeshInstance3D = FireLook.make_visual(FireLook.funnel(), FireLook.wall(9.0 - n * 3.0, 7.0 + n * 3.0, 0.7))
		(curtain.material_override as ShaderMaterial).set_shader_parameter("speed", 1.2)
		(curtain.material_override as ShaderMaterial).set_shader_parameter("brightness", 0.7)
		add_child(curtain)
		_curtains.append(curtain)


## Dark blood that turns like a drain, with the flames standing in it.
func _add_pool() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _POOL_SHADER
	material.set_shader_parameter("churn", 1.0)
	material.set_shader_parameter("bright", Color(0.34, 0.006, 0.008))
	_pool = BloodLook.make_visual(plane, material)
	# Under the flames, which are clear as well.
	material.render_priority = -1
	_pool.position.y = 0.06
	add_child(_pool)


func _process(_delta: float) -> void:
	if _pool != null:
		var share: float = clampf(_age / 0.35, 0.0, 1.0) * clampf(_patch.time_left / 0.6, 0.0, 1.0)
		_pool.scale = Vector3(_patch.radius, 1.0, _patch.radius) * maxf(share, 0.01)
		(_pool.material_override as ShaderMaterial).set_shader_parameter("opacity", share * 0.8)
	for n in _curtains.size():
		var fade: float = clampf(_age / 0.4, 0.0, 1.0) * clampf(_patch.time_left / 0.6, 0.0, 1.0)
		var wide: float = minf(_patch.radius * 0.62, 2.4) * (1.0 - 0.45 * n)
		var tall: float = _WHIRL_HEIGHT * (0.9 + 0.1 * n) * lerpf(0.4, 1.0, fade)
		_curtains[n].scale = Vector3(wide, tall, wide)
		_curtains[n].position = Vector3(sin(_age * 2.3) * 0.15, tall * 0.5, cos(_age * 1.9) * 0.15)
		(_curtains[n].material_override as ShaderMaterial).set_shader_parameter("opacity", fade * 0.9)
