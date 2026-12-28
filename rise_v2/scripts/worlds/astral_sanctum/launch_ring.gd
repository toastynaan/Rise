class_name LaunchRing
extends Node3D
## A ring on the ground that throws the player over to another island. They
## come down like a star: what stands where they land is thrown aside.
##
##   ring.target = Vector3(...)      where they land
##
## It steers the flight, so nobody falls short. The swarm cannot use it, but
## there is always a bridge too.

const RADIUS: float = 2.1
const _PACE: float = 25.0
const _LEAST: float = 1.3
const _MOST: float = 2.7
const _REST: float = 1.0
const _LAND_REACH: float = 4.5
const _LAND_SHARE: float = 0.3
const _LAND_FORCE: float = 10.0
## Keeps the fall as it is. See PlayerController.launch().
const _NO_RISE: float = -1000.0

var target: Vector3 = Vector3.ZERO
var color: Color = AstralLook.CYAN
## Seconds in the air. 0 takes as long as the distance needs.
var flight: float = 0.0

var _player: PlayerController
var _is_flying: bool = false
var _age: float = 0.0
var _seconds: float = 1.0
var _rest: float = 0.0
var _hoops: Array[MeshInstance3D] = []


func _ready() -> void:
	var glow: Material = AstralLook.get_glow(color, 1.2)
	_add(_make_torus(RADIUS - 0.22, RADIUS), glow, Vector3.UP * 0.1).scale.y = 0.4
	_add(_make_torus(RADIUS + 0.25, RADIUS + 0.75), AstralLook.get_marble(), Vector3.UP * 0.08).scale.y = 0.5
	var way: Vector3 = (target - position).slide(Vector3.UP).normalized()
	for n in 3:
		var hoop: MeshInstance3D = _add(_make_torus(1.0, 1.055), glow, way * (1.3 + n * 1.5) + Vector3.UP * (1.8 + n * 1.5))
		hoop.basis = Basis(Quaternion(Vector3.UP, (way + Vector3.UP * (1.5 - n * 0.35)).normalized())).scaled(Vector3.ONE * (1.35 - n * 0.28))
		hoop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hoops.append(hoop)
	_connect.call_deferred()


func _process(_delta: float) -> void:
	for n in _hoops.size():
		var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004 - n * 1.1)
		_hoops[n].transparency = 0.7 - 0.7 * beat


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	_rest -= delta
	if _is_flying:
		_guide(delta)
	elif _rest <= 0.0 and EnemyAttacks.is_in_circle(_player.global_position, global_position, RADIUS + 0.3, 1.6):
		_launch()


func _connect() -> void:
	_player = PlayerController.find(self)


func _launch() -> void:
	_is_flying = true
	_age = 0.0
	var way: Vector3 = target - _player.global_position
	_seconds = clampf(way.slide(Vector3.UP).length() / _PACE, _LEAST, _MOST)
	if flight > 0.0:
		_seconds = flight
	var gravity: float = MovementFeel.get_feel().gravity
	_player.launch(Vector3.UP * (way.y / _seconds + gravity * _seconds * 0.5))
	BlastRing.spawn(Level.of(self), global_position, 5.0, color)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"air_jump")
	Sfx.play(&"dash")


## Sets the speed over the ground so that the player comes down at the target,
## fast at first and slower at the end.
func _guide(delta: float) -> void:
	_age += delta
	var way: Vector3 = target - _player.global_position
	var gravity: float = MovementFeel.get_feel().gravity
	var rise: float = _player.velocity.y
	var left: float = (rise + sqrt(maxf(rise * rise - 2.0 * gravity * way.y, 0.0))) / gravity
	var is_down: bool = _age > 0.25 and _player.is_on_floor()
	if is_down or left < 0.04 or _age > _MOST * 3.0:
		_land(is_down or left < 0.04)
		return
	var flat: Vector3 = way.slide(Vector3.UP)
	var wanted: Vector3 = flat / left * (1.0 + 0.55 * clampf(left / _seconds, 0.0, 1.0))
	var now: Vector3 = _player.velocity.slide(Vector3.UP)
	_player.launch(wanted - now + Vector3.UP * _NO_RISE)


func _land(has_landed: bool) -> void:
	_is_flying = false
	_rest = _REST
	if not has_landed:
		return
	var place: Vector3 = _player.global_position
	BlastRing.spawn(Level.of(self), place, _LAND_REACH, color)
	Crush.line(self, place, place, _LAND_REACH, _LAND_SHARE, &"star_landing", {}, 14.0)
	Destruction.blast(get_tree(), place + Vector3.UP * 0.5, 2.0, _LAND_FORCE)
	DustClouds.puff(self, place, 1.6, AstralLook.DUST)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"land_hard")


func _make_torus(inner: float, outer: float) -> TorusMesh:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.rings = 32
	torus.ring_segments = 6
	return torus


func _add(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	add_child(part)
	return part
