class_name GuardPlates
extends Node3D
## Plates of light in flight (Broken Guard). A plate flies straight, hits
## everyone once, and shoves the light enemies ahead of it to where it ends.
## Used for the plates off the fists, for Punching Shields, for the wall of
## Shell Breaker and for the Unbroken Fist.
##
##   var flight: GuardPlates.Flight = GuardPlates.of(self).send(place, way, 10.0, 1.0, hit)
##   flight.comes_back = true      it returns to the player at the end
##   flight.breaks_walls = true
##
## Returns null if far too many are in the air.

enum Shape { PLATE, SHIELD, WALL, FIST }

const _GROUP: String = "guard_plates"
const _MOST: int = 24
const _SPEED: float = 19.0
const _BACK_SPEED: float = 16.0
const _HEIGHT: float = 1.05
const _CATCH: float = 1.3
const _LONGEST: float = 3.0
const _BOARD: float = 1.9
## Shoved bodies run a little ahead of the plate.
const _SHOVE: float = 1.05


class Flight:
	var place: Vector3
	var way: Vector3
	var reach: float
	var half_width: float
	var hit: HitInfo
	var shape: Shape
	var comes_back: bool = false
	var breaks_walls: bool = false
	var is_back: bool = false
	var flown: float = 0.0
	var time: float = 0.0
	var struck: Dictionary = {}
	var visuals: Array[MeshInstance3D] = []


## Counted for tests.
var sent_count: int = 0

var _all: Array[Flight] = []
var _horde: HordeSim
var _player: PlayerController


static func of(source: Node) -> GuardPlates:
	var plates: GuardPlates = source.get_tree().get_first_node_in_group(_GROUP) as GuardPlates
	if plates == null:
		plates = GuardPlates.new()
		Level.of(source).add_child(plates)
	return plates


func send(place: Vector3, way: Vector3, reach: float, half_width: float, hit: HitInfo, shape: Shape = Shape.PLATE) -> Flight:
	if _all.size() >= _MOST:
		return null
	var one: Flight = Flight.new()
	one.place = place
	one.way = way
	one.reach = reach
	one.half_width = half_width
	one.hit = hit
	one.shape = shape
	_dress(one)
	_all.append(one)
	sent_count += 1
	return one


func get_flights() -> Array[Flight]:
	return _all


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_player = PlayerController.find(self)


func _physics_process(delta: float) -> void:
	for n in range(_all.size() - 1, -1, -1):
		var one: Flight = _all[n]
		one.time += delta
		if _fly(one, delta):
			_show(one)
			continue
		_finish(one)
		_all.remove_at(n)


## False once it is over.
func _fly(one: Flight, delta: float) -> bool:
	var speed: float = _SPEED
	if one.is_back:
		speed = _BACK_SPEED
		var home: Vector3 = RiftSpots.flat(_player.global_position - one.place)
		if home.length() < _CATCH or one.time > _LONGEST:
			return false
		one.way = home.normalized()
	var from: Vector3 = one.place
	var to: Vector3 = from + one.way * speed * delta
	if one.breaks_walls:
		Destruction.blast(get_tree(), to, one.half_width, 30.0)
	one.flown += speed * delta
	if one.flown >= one.reach or not _horde.nav.is_walkable_at(to):
		if one.comes_back and not one.is_back:
			one.is_back = true
			one.reach = INF
			one.struck.clear()
			AegisFx.ring(self, from, 1.0)
			return true
		if not one.is_back:
			return false
	one.place = RiftSpots.on_floor(_horde, to)
	_meet(one, from)
	_shove(one, speed)
	return true


func _meet(one: Flight, from: Vector3) -> void:
	var side: Vector3 = one.way.cross(Vector3.UP)
	# A wide front is a line across the way, not a circle.
	var half: Vector3 = side * maxf(one.half_width - 0.6, 0.0)
	var reach: float = 0.6 + from.distance_to(one.place)
	for foe in LightningTargets.along(self, one.place - half, one.place + half, reach, one.struck):
		foe.strike(one.hit, one.way)
		if one.struck.size() % 3 == 1:
			AegisFx.stamp(self, foe.get_position(), one.way, 0.8)
			Sfx.play(&"impact", -12.0)


## Light enemies before it are pushed along at its own speed.
func _shove(one: Flight, speed: float) -> void:
	var agents: HordeAgents = _horde.agents
	var side: Vector3 = one.way.cross(Vector3.UP)
	for index in _horde.query_circle(one.place, one.half_width + 0.9):
		if _horde.is_agent_heavy(index) or agents.body_flags[index] & HordeSteering.IN_AIR:
			continue
		var offset: Vector3 = agents.positions[index] - one.place
		var ahead: float = offset.dot(one.way)
		if ahead < -0.5 or ahead > 1.0 or absf(offset.dot(side)) > one.half_width + 0.3:
			continue
		agents.knock_x[index] = one.way.x * speed * _SHOVE
		agents.knock_z[index] = one.way.z * speed * _SHOVE


func _dress(one: Flight) -> void:
	var count: int = 1
	var mesh: Mesh = AegisLook.kite()
	var look: Material = AegisLook.light()
	match one.shape:
		Shape.WALL:
			count = maxi(roundi(one.half_width * 2.0 / _BOARD), 1)
			mesh = AegisLook.tower()
		Shape.FIST:
			mesh = KiLook.fist()
			var ghost: ShaderMaterial = AegisLook.ghost(0.08)
			ghost.set_shader_parameter("near_fade", Vector2(2.5, 6.0))
			look = ghost
	for n in count:
		var visual: MeshInstance3D = SoulLook.show(mesh, look)
		add_child(visual)
		one.visuals.append(visual)
	_show(one)


func _show(one: Flight) -> void:
	var grown: float = clampf(one.time / 0.1, 0.25, 1.0)
	match one.shape:
		Shape.WALL:
			var board: float = one.half_width * 2.0 / one.visuals.size()
			for n in one.visuals.size():
				var slot: float = (n - (one.visuals.size() - 1) * 0.5) * board * grown
				var place: Vector3 = one.place + one.way.cross(Vector3.UP) * slot + Vector3.UP * 1.15
				one.visuals[n].global_transform = SoulLook.aim(place, one.way, Vector3(board / 0.64 * grown, 2.2, 2.0))
				AegisLook.clear_view(one.visuals[n], 1.2)
		Shape.FIST:
			var size: float = one.half_width * 5.5 * grown
			one.visuals[0].global_transform = SoulLook.aim(one.place + Vector3.UP * (0.4 + one.half_width * 0.75), one.way, Vector3.ONE * size)
		_:
			var width: float = one.half_width * 2.0 * grown
			one.visuals[0].global_transform = SoulLook.aim(one.place + Vector3.UP * _HEIGHT, one.way, Vector3(width / 0.8, 1.5 * grown, 2.0))
			AegisLook.clear_view(one.visuals[0], 1.0)


func _finish(one: Flight) -> void:
	var chest: Vector3 = one.place + Vector3.UP * _HEIGHT
	if one.is_back:
		AegisFx.ring(self, one.place, 0.8)
	else:
		AegisFx.pieces(self, chest, 5 if one.shape != Shape.WALL else 24, one.way)
		AegisFx.ring(self, one.place, one.half_width)
	if one.shape == Shape.FIST:
		DustClouds.puff(self, one.place, 1.8)
		GameEvents.camera_shake_requested.emit(0.4)
		Sfx.play(&"blast", -4.0)
	for visual in one.visuals:
		visual.queue_free()
