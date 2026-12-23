class_name GraveCrack
extends MeshInstance3D
## The floor splits along a line from one grave to another. Whoever stands
## on the crack is hit as it passes.
##
## Made in code with GraveCrack.spawn(). It frees itself when done.

## How fast a crack runs, in m/s.
const SPEED: float = 38.0
const _HALF_WIDTH: float = 0.95
const _STAY_TIME: float = 0.9
const _SPIKE_GAP: float = 0.75

var _army: ArmySim
var _from: Vector3
var _to: Vector3
var _hit: HitInfo
var _delay: float
var _age: float = 0.0
var _has_hit: bool = false
var _material: ShaderMaterial


static func spawn(army: ArmySim, from: Vector3, to: Vector3, hit: HitInfo, delay: float) -> void:
	var crack: GraveCrack = GraveCrack.new()
	crack._army = army
	crack._from = from
	crack._to = to
	crack._hit = hit
	crack._delay = delay
	Level.of(army).add_child(crack)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var length: float = _from.distance_to(_to)
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = Vector2(1.6, length)
	mesh = sheet
	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/grave_crack.gdshader")
	_material.set_shader_parameter("length_m", length)
	_material.set_shader_parameter("seed", randf() * 50.0)
	material_override = _material
	var up: Vector3 = Vector3.UP * 0.08
	look_at_from_position((_from + _to) * 0.5 + up, _to + up, Vector3.UP)


func _physics_process(delta: float) -> void:
	_delay -= delta
	if _delay > 0.0:
		return
	_age += delta
	var run_time: float = _from.distance_to(_to) / SPEED
	_material.set_shader_parameter("reach", clampf(_age / run_time, 0.0, 1.0))
	_material.set_shader_parameter("fade", 1.0 - smoothstep(0.4, 1.0, (_age - run_time) / _STAY_TIME))
	if not _has_hit:
		_strike(run_time)
	if _age >= run_time + _STAY_TIME:
		queue_free()


func _strike(run_time: float) -> void:
	_has_hit = true
	var along: Vector3 = _to - _from
	var side: Vector3 = along.cross(Vector3.UP).normalized()
	Hits.strip(_army, _from, _to, _HALF_WIDTH, _hit, side)
	var spikes: int = int(along.length() / _SPIKE_GAP)
	for n in spikes:
		var share: float = (n + 0.5) / spikes
		var place: Vector3 = _from + along * share + side * randf_range(-0.35, 0.35)
		place.y = _army.horde.nav.height_at(place)
		_army.sprouts.spear(place, side * (1.0 if n % 2 == 0 else -1.0), randf_range(0.6, 1.1), share * run_time, 0.35)
	_army.bones.dirt((_from + _to) * 0.5, 8, 4.5, along.length() * 0.35)
	Sfx.play(&"impact", -8.0)
