class_name VigilCircle
extends Node3D
## One Vigil: candles that fly to their places in a circle, and a ring of blue
## fire that closes from them to the middle. It burns and herds everyone it
## passes. Whoever dies inside leaves a wisp, Burning or not.
##
## Made by the skill, which sets the values.

const _FLY_TIME: float = 0.4
const _BAND: float = 1.1
const _AGAIN: float = 0.45
const _DRAG_SPEED: float = 4.5
const _HEIGHT: float = 1.0
const _FLAMES_PER_METER: float = 1.7
const _MOST_FLAMES: int = 70

var player: PlayerController
var starts: PackedVector3Array = PackedVector3Array()
var candles: int = 3
var radius: float = 2.6
var hit: HitInfo
var seconds: float = 2.4
var candles_hunt: bool = false
var is_last_light: bool = false

var _age: float = 0.0
var _horde: HordeSim
var _cuts: CutOnce = CutOnce.new()


func _ready() -> void:
	_horde = HordeSim.find(self)
	_horde.agent_killed.connect(_on_killed)
	_cuts.again_after = _AGAIN
	Sfx.play(&"spell", -3.0)


func _exit_tree() -> void:
	if is_instance_valid(_horde):
		_horde.agent_killed.disconnect(_on_killed)


## Where the ring of fire is now, in meters from the middle.
func get_ring() -> float:
	return radius * (1.0 - clampf((_age - _FLY_TIME) / seconds, 0.0, 1.0))


func _physics_process(delta: float) -> void:
	_age += delta
	if _age < _FLY_TIME:
		return
	var ring: float = get_ring()
	_cuts.ring(self, global_position, maxf(ring - _BAND, 0.0), ring + _BAND * 0.5, hit)
	_herd(ring)
	if _age >= _FLY_TIME + seconds:
		_close()


## The fire pushes the light ones ahead of it.
func _herd(ring: float) -> void:
	var agents: HordeAgents = _horde.agents
	for index in _horde.query_circle(global_position, ring + _BAND):
		var inward: Vector3 = RiftSpots.flat(global_position - agents.positions[index])
		if inward.length() < maxf(ring - _BAND, 0.5) or _horde.is_agent_heavy(index):
			continue
		inward = inward.normalized() * _DRAG_SPEED
		agents.knock_x[index] = inward.x
		agents.knock_z[index] = inward.z


## Dead inside. A Burning one leaves its wisp by the rule.
func _on_killed(death: DeathInfo) -> void:
	if death.statuses & Status.flag(Status.Kind.BURNING) or RiftSpots.flat_distance(death.position, global_position) > radius + _BAND:
		return
	var rule: SoulflameRule = SoulflameRule.find(self)
	if rule != null:
		rule.give_wisp(death.position)


func _close() -> void:
	set_physics_process(false)
	var fire: BlueFire = BlueFire.of(self)
	fire.rise(global_position, 1.8, 4.2, 0.6)
	fire.flash(global_position, 5.0 + radius)
	SoulFx.ring(self, global_position, radius)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"blast", -7.0)
	if candles_hunt:
		for n in candles:
			BlueWisps.of(self).hunt_from(_get_candle(n), _get_way(n))
	if is_last_light:
		var light: LastLight = LastLight.new()
		light.player = player
		light.hit = hit
		Level.of(self).add_child(light)
		light.global_position = global_position
	queue_free()


func _get_way(n: int) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, TAU * n / candles)


func _get_candle(n: int) -> Vector3:
	var place: Vector3 = global_position + _get_way(n) * radius
	place.y = _horde.nav.height_at(place)
	return place


func _process(_delta: float) -> void:
	var fire: BlueFire = BlueFire.of(self)
	var flown: float = smoothstep(0.0, _FLY_TIME, _age)
	for n in candles:
		var stand: Vector3 = _get_candle(n) + Vector3.UP * 0.25
		var from: Vector3 = starts[n] if n < starts.size() else stand
		var place: Vector3 = from.lerp(stand, flown) + Vector3.UP * sin(flown * PI) * 1.6
		var size: float = lerpf(0.7, 1.0, flown)
		if starts.is_empty():
			size *= 0.75 * flown
		fire.add(place, size * 0.8, size * 1.7, fmod(n * 0.37, 1.0), 1.2)
	if _age < _FLY_TIME:
		return
	var ring: float = get_ring()
	var count: int = clampi(roundi(TAU * ring * _FLAMES_PER_METER), 5, _MOST_FLAMES)
	for n in count:
		var turn: float = TAU * n / count + _age * 0.5
		var place: Vector3 = global_position + Vector3(cos(turn), 0.0, sin(turn)) * ring
		fire.add(place, 0.9, _HEIGHT * (0.9 + 0.5 * fmod(n * 0.618, 1.0)), fmod(n * 0.37, 1.0), 0.95)
