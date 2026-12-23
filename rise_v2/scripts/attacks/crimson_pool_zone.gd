class_name CrimsonPoolZone
extends Node3D
## A pool of blood that slows the enemies in it and wounds them every
## second.
##
## Made in code by CrimsonPool: create it, set the values below and add it
## to the level at its place on the floor.

const _WOUND_GAP: float = 1.0
const _RISE_TIME: float = 0.35
## The pool drinks the blood this far beyond its edge.
const _DRINK_REACH: float = 2.0
const _DRINK_GAP: float = 0.2
const _DRINKS_PER_GAP: int = 4
## How much one cell of blood widens it, in meters.
const _GROWTH_PER_CELL: float = 0.05
const _MOST_GROWTH: float = 1.6
const _SINK_DEPTH: float = 0.42
const _HAND_REACH: float = 2.8
const _HAND_GAP: float = 0.35
const _HANDS_AT_ONCE: int = 5
const _HAND_SPEED: float = 13.0
const _FLASH_SHARE: float = 0.3
const _ARMS: int = 7
const _POOL_SHADER: Shader = preload("res://shaders/blood_pool.gdshader")

var player: PlayerController
var hit: HitInfo
var radius: float = 2.6
var duration: float = 4.0
## What the walking speed in the pool is multiplied by.
var pace: float = 0.6
var drinks: bool = false
var sinks: bool = false
## The share of full health it gives the player each second they stand in it.
var feeds: float = 0.0
var has_hands: bool = false
## Twitching Pool. See PoolTwitch.
var twitches: bool = false
## Font of Blood: health it takes each second. See MartyrRule.
var font: float = 0.0
## Set for a pool that ends as a Red Tide.
var tide_hit: HitInfo
## Red Grave: called for each enemy that dies in the pool. True means that a
## warrior climbs out.
var on_drowned: Callable

var _age: float = 0.0
var _start_radius: float = 0.0
var _wound_wait: float = 0.0
var _drink_wait: float = 0.0
var _hand_wait: float = 0.0
var _horde: HordeSim
## Warriors that have yet to climb out.
var _owed: int = 0
## Serials of the enemies slowed in the last tick.
var _slowed: Dictionary = {}
var _surface: MeshInstance3D
var _material: ShaderMaterial = ShaderMaterial.new()
var _arms: Array[MeshInstance3D] = []


func _ready() -> void:
	_horde = HordeSim.find(self)
	_start_radius = radius
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	_material.shader = _POOL_SHADER
	_material.render_priority = 2
	if sinks:
		_material.set_shader_parameter("churn", 0.8)
	_surface = BloodLook.make_visual(plane, _material)
	_surface.position.y = 0.09
	add_child(_surface)
	if has_hands:
		_add_arms()
	if twitches:
		add_child(PoolTwitch.new())
	if on_drowned.is_valid():
		_horde.agent_killed.connect(_on_killed)
	BloodFx.ring(self, global_position, radius)
	Sfx.play(&"well", -6.0)


func _exit_tree() -> void:
	_release({})


func _physics_process(delta: float) -> void:
	_age += delta
	if _owed > 0:
		_raise_warrior()
	if _age >= duration:
		_end()
		return
	if drinks:
		_drink(delta)
	_hold_down()
	_wound_wait -= delta
	if _wound_wait <= 0.0:
		_wound_wait = _WOUND_GAP
		Hits.circle(self, global_position, radius, hit)
		_soften_flashes()
	if feeds > 0.0 and _is_player_inside():
		player.blood.heal_share(feeds * delta)
	if font > 0.0 and _is_player_inside():
		MartyrRule.drink(self, font)
	if has_hands:
		_hand_wait -= delta
		if _hand_wait <= 0.0:
			_hand_wait = _HAND_GAP
			_reach_out()


func _process(_delta: float) -> void:
	var share: float = smoothstep(0.0, _RISE_TIME, _age) * smoothstep(0.0, _RISE_TIME, duration - _age)
	# The shader's edge lies a little inside the square.
	_surface.scale = Vector3(radius, 1.0, radius) * 1.12 * maxf(share, 0.01)
	_material.set_shader_parameter("opacity", share)
	for n in _arms.size():
		var angle: float = TAU * n / _arms.size() + 0.4 * sin(_age * 1.7 + n)
		var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		_arms[n].position = out * radius * 0.86 + Vector3.UP * 0.55 * share
		_arms[n].rotation = Vector3(out.z * 0.5, 0.0, -out.x * 0.5) * (1.0 + 0.5 * sin(_age * 3.0 + n * 2.0))
		_arms[n].scale = Vector3(share, share, share)


## The whole pool is hurt at once. At full strength that many hit flashes
## would light up the screen.
func _soften_flashes() -> void:
	var flashes: PackedFloat32Array = _horde.agents.flash_times
	for index in _horde.query_circle(global_position, radius):
		flashes[index] = minf(flashes[index], MannequinSpec.FLASH_TIME * _FLASH_SHARE)
	_horde.agents.flash_times = flashes


## Slows what is inside, and lets go of what has left.
func _hold_down() -> void:
	var agents: HordeAgents = _horde.agents
	var inside: Dictionary = {}
	for index in _horde.query_circle(global_position, radius):
		inside[agents.serials[index]] = true
		agents.slows[index] = minf(agents.slows[index], pace)
		if sinks and agents.body_flags[index] & HordeBodies.Flag.HELPLESS == 0:
			_sink(agents, index)
	_release(inside)
	_slowed = inside


## The body stands knee deep. Both places are lowered, or it would shake.
func _sink(agents: HordeAgents, index: int) -> void:
	var place: Vector3 = agents.positions[index]
	var depth: float = _SINK_DEPTH * smoothstep(0.0, 0.8, _age)
	place.y = _horde.nav.height_at(place) - depth
	agents.positions[index] = place
	agents.previous_positions[index].y = place.y


func _release(inside: Dictionary) -> void:
	if not is_instance_valid(_horde):
		return
	for serial: int in _slowed:
		if inside.has(serial):
			continue
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_horde.status.refresh_slow(index)


func _drink(delta: float) -> void:
	_drink_wait -= delta
	if _drink_wait > 0.0 or radius >= _start_radius * _MOST_GROWTH:
		return
	_drink_wait = _DRINK_GAP
	var blood: SpilledBlood = SpilledBlood.of(self)
	var places: PackedVector3Array = blood.get_places(global_position, radius + _DRINK_REACH)
	if places.is_empty():
		return
	if places[0].distance_to(global_position) > radius * 0.7:
		BloodFx.tendril(self, global_position + Vector3.UP * 0.15, places[0] + Vector3.UP * 0.1, 0.12)
	radius += blood.drink(global_position, radius + _DRINK_REACH, _DRINKS_PER_GAP) * _GROWTH_PER_CELL


## Pulls in a few enemies that stand near the edge.
func _reach_out() -> void:
	var agents: HordeAgents = _horde.agents
	var caught: int = 0
	for index in _horde.query_circle(global_position, radius + _HAND_REACH):
		var gap: Vector3 = global_position - agents.positions[index]
		gap.y = 0.0
		if gap.length() <= radius * 0.9:
			continue
		var speed: float = _HAND_SPEED * _horde.enemy_types[agents.type_ids[index]].knockback_scale
		agents.knock_x[index] = gap.normalized().x * speed
		agents.knock_z[index] = gap.normalized().z * speed
		var edge: Vector3 = global_position - gap.normalized() * radius * 0.85
		BloodFx.tendril(self, agents.positions[index] + Vector3.UP * 0.9, edge + Vector3.UP * 0.1, 0.16)
		caught += 1
		if caught >= _HANDS_AT_ONCE:
			return


func _on_killed(death: DeathInfo) -> void:
	var gap: Vector3 = death.position - global_position
	if Vector2(gap.x, gap.z).length() > radius or not on_drowned.is_valid():
		return
	BloodFx.tendril(self, death.position + Vector3.UP * death.body_scale, global_position + Vector3.UP * 0.1, 0.12)
	if on_drowned.call():
		_owed += 1


## One warrior climbs out of the middle, red from head to foot. With 36
## standing nobody does.
func _raise_warrior() -> void:
	_owed -= 1
	var army: ArmySim = ArmySim.find(self)
	if army == null:
		return
	var spot: Vector3 = global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * radius * 0.3
	var warrior: Summon = army.raise(ArmySim.Unit.WARRIOR, spot)
	if warrior == null:
		return
	warrior.look = SummonLooks.Look.THRALL
	BloodFx.burst(self, warrior.position, 1.8)
	for n in 5:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 5.0)
		BloodFx.tendril(self, warrior.position + way * radius * 0.8 + Vector3.UP * 0.1, warrior.position + Vector3.UP * 1.3, 0.13)


func _is_player_inside() -> bool:
	var gap: Vector3 = player.global_position - global_position
	return Vector2(gap.x, gap.z).length() <= radius and absf(gap.y) < 1.0


func _end() -> void:
	if tide_hit != null:
		var tide: RedTide = RedTide.new()
		tide.hit = tide_hit
		tide.half_width = radius
		Level.of(self).add_child(tide)
		tide.launch(global_position, _pick_way())
	queue_free()


## Toward the crowd around the pool, or away from the player if there is
## none.
func _pick_way() -> Vector3:
	var total: Vector3 = Vector3.ZERO
	for index in _horde.query_circle(global_position, RedTide.DISTANCE):
		total += (_horde.get_agent_position(index) - global_position).normalized()
	total.y = 0.0
	if total.length() < 0.5:
		total = (global_position - player.global_position).slide(Vector3.UP)
	if total.length() < 0.1:
		return Vector3.FORWARD
	return total.normalized()


func _add_arms() -> void:
	var arm: CylinderMesh = CylinderMesh.new()
	arm.top_radius = 0.03
	arm.bottom_radius = 0.14
	arm.height = 1.2
	arm.radial_segments = 8
	arm.rings = 10
	var material: ShaderMaterial = BloodLook.liquid(0.04, 0.05)
	for n in _ARMS:
		var visual: MeshInstance3D = BloodLook.make_visual(arm, material)
		add_child(visual)
		_arms.append(visual)
