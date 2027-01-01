class_name FireRing
extends Node3D
## A ring of flame that runs outward and hurts each enemy once as it passes:
## Fire Ring, Backblaze and the nova of a dying sun.
##
##   var ring: FireRing = FireRing.new()
##   ring.hit = make_hit(...)
##   ring.reach = 4.0
##   ring.release(self, place)
##
## The extras below are all optional.

const _SPEED: float = 15.0
const _MAX_THROWN: int = 10
const _THROWN_RADIUS: float = 1.5
const _FADE_TIME: float = 0.28
const _HEIGHT: float = 1.5
## Meters between two rows of flames, and the share of its reach they start at.
const _ROW_GAP: float = 1.0
const _FIRST_ROW: float = 0.6
## Crown of Dawn: it starts back from this much further out, in meters. The way
## out has pushed everyone past its edge.
const _BACK_FROM: float = 2.0
## Whiteout: how wide a cloud each enemy leaves, and the share of health
## under which a normal one boils away.
const _STEAM_RADIUS: float = 2.0
const _BOILS_BELOW: float = 0.35

var hit: HitInfo
var reach: float = 3.0
## Given: bodies the ring kills fly, and this burns what they land on.
var landing_hit: HitInfo

## True: each Chilled or Frozen enemy the ring crosses turns to steam, and a
## weak normal one with it (Whiteout).
var steams: bool = false
## Called with the place of every swarm enemy the ring kills.
var on_kill: Callable
## Crown of Dawn: the ring runs back to this node when it is done, and burns
## everyone once more. `on_return` is told how many.
var home: Node3D
var return_hit: HitInfo
var on_return: Callable

## Made of rows of the flames that all of Fire uses, in place of a curtain.
var is_of_flames: bool = false
## Divine Flame: white and gold.
var is_holy: bool = false

var _radius: float = 0.3
var _next_row: float = 0.6
var _fade_left: float = _FADE_TIME
var _claimed: Dictionary = {}
var _thrown: int = 0
var _curtain: MeshInstance3D
var _back_cuts: CutOnce = CutOnce.new()
var _is_back: bool = false


func release(source: Node, place: Vector3) -> void:
	Level.of(source).add_child(self)
	global_position = place
	if not is_of_flames:
		FireFx.ring(self, place, reach * 1.05)
	else:
		BurntGround.burn_ring(self, place, reach, 0.4)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_curtain = FireLook.make_visual(FireLook.tube(), FireLook.wall(6.0 + reach * 7.0))
	if is_holy:
		FireLook.make_holy(_curtain.material_override)
	_curtain.visible = not is_of_flames
	add_child(_curtain)
	_next_row = reach * _FIRST_ROW
	_place_curtain()


func _physics_process(delta: float) -> void:
	if _is_back:
		_come_back(delta)
	elif _radius < reach:
		_radius = minf(_radius + _SPEED * delta, reach)
		_sweep()
		if is_of_flames and _radius >= _next_row:
			_next_row += _ROW_GAP
			FlameCircle.lay_row(self, global_position, _radius, lerpf(0.4, 0.75, _radius / reach))
	elif is_instance_valid(home) and return_hit != null:
		_is_back = true
		_radius = reach + _BACK_FROM
		_curtain.visible = true
		FireLook.make_holy(_curtain.material_override)
	else:
		_fade_left -= delta
		if _fade_left <= 0.0:
			queue_free()
	_place_curtain()


func _process(_delta: float) -> void:
	for n in 4:
		var angle: float = TAU * n / 4.0
		FireLights.offer(self, global_position + Vector3(cos(angle), 0.0, sin(angle)) * _radius, 0.9)


## Hurts everything the front has passed and has not touched yet.
func _sweep() -> void:
	HellfireRule.touch(self, global_position, _radius)
	ThermalShockRule.touch(self, global_position, _radius)
	RiftfireRule.touch(self, global_position, _radius, hit)
	if steams:
		SteamPuffs.ring(self, global_position, _radius)
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		var agents: HordeAgents = horde.agents
		for index in horde.query_circle(global_position, _radius):
			if _claimed.has(agents.serials[index]):
				continue
			_claimed[agents.serials[index]] = true
			_strike(horde, index)
	for enemy in Hits.get_big_enemies(self):
		var key: int = -enemy.get_instance_id()
		if not _claimed.has(key) and enemy.get_flat_distance_to(global_position) <= _radius + enemy.radius:
			_claimed[key] = true
			enemy.take_hit(hit, _away(enemy.global_position))


## Closes in on the player, wherever they are by now.
func _come_back(delta: float) -> void:
	if not is_instance_valid(home):
		queue_free()
		return
	_radius -= _SPEED * delta
	var left: float = maxf(_radius, 0.3) / _SPEED
	global_position = global_position.lerp(home.global_position, minf(delta / left, 1.0))
	var burned: int = _back_cuts.ring(self, global_position, maxf(_radius, 0.0), reach + _BACK_FROM, return_hit)
	if burned > 0 and on_return.is_valid():
		on_return.call(burned)
	if _radius <= 0.4:
		queue_free()


func _strike(horde: HordeSim, index: int) -> void:
	var place: Vector3 = horde.agents.positions[index]
	var away: Vector3 = _away(place)
	hit.thrown = landing_hit != null and _thrown < _MAX_THROWN
	var is_boiled: bool = steams and (horde.status.ice.is_chilled(index) or horde.status.ice.is_frozen(index))
	if is_boiled:
		hit.execute_below = _BOILS_BELOW
		hit.vanishes = true
	horde.damage_agent(index, hit, away)
	if is_boiled:
		hit.execute_below = 0.0
		hit.vanishes = false
		SteamClouds.lay(self, place, _STEAM_RADIUS)
	if horde.agents.healths[index] > 0.0:
		return
	if on_kill.is_valid():
		on_kill.call(place)
	if hit.thrown:
		_thrown += 1
		FlyingEmbers.throw(self, place + Vector3.UP * 0.8, (away + Vector3.UP * hit.lift) * hit.force, landing_hit, _THROWN_RADIUS)


func _place_curtain() -> void:
	var share: float = clampf(_fade_left / _FADE_TIME, 0.0, 1.0)
	var tall: float = _HEIGHT * lerpf(0.6, 1.15, _radius / reach) * lerpf(0.5, 1.0, share)
	_curtain.scale = Vector3(maxf(_radius, 0.1), tall, maxf(_radius, 0.1))
	_curtain.position.y = tall * 0.5
	(_curtain.material_override as ShaderMaterial).set_shader_parameter("opacity", share)


func _away(place: Vector3) -> Vector3:
	var offset: Vector3 = place - global_position
	offset.y = 0.0
	return offset.normalized() if offset.length_squared() > 0.0001 else Vector3.FORWARD
