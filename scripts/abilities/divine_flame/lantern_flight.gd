class_name LanternFlight
extends Node3D
## One full Lantern Shield on its way to whoever struck it last. It bursts where
## it lands.
##
##   LanternFlight.launch(player, place, way, foe, hit)     foe may be null

const RADIUS: float = 3.2
const _SPEED: float = 19.0
const _RANGE: float = 12.0
const _LONGEST: float = 2.0

var _foe: Foe
var _way: Vector3 = Vector3.FORWARD
var _hit: HitInfo
var _flown: float = 0.0
var _age: float = 0.0
var _plate: MeshInstance3D


static func launch(source: Node, place: Vector3, way: Vector3, foe: Foe, hit: HitInfo) -> void:
	var flight: LanternFlight = LanternFlight.new()
	flight._foe = foe
	flight._way = way
	flight._hit = hit
	Level.of(source).add_child(flight)
	flight.global_position = place
	Sfx.play(&"dash", -8.0)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_plate = SoulLook.show(AegisLook.kite(), AegisLook.light())
	add_child(_plate)
	var look: ShaderMaterial = FireLook.ball(2.5)
	FireLook.make_holy(look)
	var fire: MeshInstance3D = FireLook.make_visual(FireLook.sphere(), look)
	fire.scale = Vector3.ONE * 0.3
	add_child(fire)


func _physics_process(delta: float) -> void:
	_age += delta
	var step: float = _SPEED * delta
	if _foe != null and _foe.is_alive():
		var offset: Vector3 = _foe.get_position() + Vector3.UP - global_position
		if offset.length() <= step + 0.5:
			_burst()
			return
		_way = offset.normalized()
	var to: Vector3 = global_position + _way * step
	_flown += step
	if _flown >= _RANGE or _age >= _LONGEST or not HordeSim.find(self).nav.is_walkable_at(to):
		_burst()
		return
	global_position = to
	_plate.global_transform = SoulLook.aim(to, _way, Vector3.ONE * 1.15)
	FireLights.offer(self, to, 1.0)


func _burst() -> void:
	var place: Vector3 = RiftSpots.on_floor(HordeSim.find(self), global_position)
	Hits.circle(self, place, RADIUS, _hit)
	FireFx.burst(self, place + Vector3.UP * 0.6, RADIUS * 0.8)
	AegisFx.pieces(self, place + Vector3.UP, 8, _way)
	Sfx.play(&"blast", -7.0)
	queue_free()
