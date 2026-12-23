class_name KiBeam
extends Node3D
## Unbroken Breath: a beam pours from the player's palms for two seconds and
## turns with the camera. It hurts all in it a few times a second and knocks
## normal enemies down. Used by Ki Wave.
##
## Set the values below, then add it to the level.

const _TICK: float = 0.2
const _FADE: float = 0.18
const _HEIGHT: float = 0.95
const _PROBE: float = 0.75

var player: PlayerController
var hit: HitInfo
var length: float = 12.0
var half_width: float = 1.1
var time: float = 2.0
var down_time: float = 1.0
var trips: KiTrips
## Where a double pours it from. It then keeps its way.
var place: Vector3
var is_double: bool = false

var _way: Vector3 = Vector3.FORWARD
var _wait: float = 0.0
var _reach: float = 1.0
var _look: ShaderMaterial
var _core: MeshInstance3D
var _floor: MeshInstance3D
var _horde: HordeSim


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_way = SkillAim.get_flat_direction(player)
	_look = KiLook.flow()
	_look.set_shader_parameter("soft_sides", false)
	_look.set_shader_parameter("speed", 3.4)
	_look.set_shader_parameter("lanes", 9.0)
	_look.set_shader_parameter("body", 0.24)
	_look.set_shader_parameter("crest", Vector2(1.5, 2.0))
	_look.set_shader_parameter("strength", 1.0)
	var tube: ArrayMesh = _make_tube()
	_core = SoulLook.show(tube, _look)
	add_child(_core)
	var flat: ShaderMaterial = KiLook.flow()
	flat.set_shader_parameter("crest", Vector2(1.5, 2.0))
	flat.set_shader_parameter("body", 0.12)
	flat.set_shader_parameter("strength", 0.7)
	_floor = SoulLook.show(PlaneMesh.new(), flat)
	add_child(_floor)
	Sfx.play(&"blast", -6.0)


func _physics_process(delta: float) -> void:
	time -= delta
	if time <= 0.0:
		_end()
		return
	if not is_double:
		_way = SkillAim.get_flat_direction(player)
		place = player.global_position
	_measure()
	_wait -= delta
	if _wait <= 0.0:
		_wait = _TICK
		_strike()


func _process(_delta: float) -> void:
	var from: Vector3 = place if is_double else player.get_global_transform_interpolated().origin
	global_position = from
	_core.transform = SoulLook.aim(Vector3.UP * _HEIGHT + _way * 0.45, _way, Vector3(half_width * 0.55, half_width * 0.4, _reach))
	_floor.transform = SoulLook.aim(Vector3.UP * 0.1 + _way * (_reach * 0.5 + 0.4), _way, Vector3(half_width, 1.0, _reach * 0.5))


func _measure() -> void:
	_reach = _PROBE
	while _reach < length and _horde.nav.is_walkable_at(place + _way * (_reach + _PROBE)):
		_reach += _PROBE


func _strike() -> void:
	for foe in LightningTargets.along(self, place, place + _way * _reach, half_width, {}):
		var index: int = foe.get_index()
		foe.strike(hit, _way)
		if index != -1 and foe.is_alive() and KiFloor.knock_down(_horde, index, down_time) and trips != null:
			trips.watch(foe, down_time)
	KiFx.ring(self, RiftSpots.on_floor(_horde, place + _way * _reach), half_width * 1.3)
	Sfx.play(&"spell", -12.0)


func _end() -> void:
	set_physics_process(false)
	_floor.hide()
	var tween: Tween = create_tween()
	tween.tween_property(_look, "shader_parameter/strength", 0.0, _FADE).from(1.0)
	tween.tween_callback(queue_free)


## A tube toward -Z that widens from the palms on. UV.y runs along it.
func _make_tube() -> ArrayMesh:
	return SoulLook.lathe(PackedVector2Array([Vector2(0.25, 0.0), Vector2(0.75, -0.08), Vector2(1.0, -0.3), Vector2(1.0, -1.0)]), 18)
