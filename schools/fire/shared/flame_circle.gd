class_name FlameCircle
extends Node3D
## A circle of flames around the player that turns and follows the ground. The
## Fire Ring is a thick band of them, and the Flame Aura a thin line. Visual only.
## Set the values, and call show_at() on every frame.

const _SHADER: Shader = preload("res://schools/fire/shared/flame_circle.gdshader")
## How far the tip of an arm hangs back, in radians.
const ARM_BEND: float = 0.5
## How tall a row of lay_row() is, in meters.
const _ROW_HEIGHT: float = 0.9
const _FLAMES_IN_ARM: int = 12
## The ground is measured at this many places around the ring.
const _SAMPLES: int = 16
## No flame stands further above or below the player than this.
const _STEEPEST: float = 2.5

var radius: float = 3.2
var half_width: float = 0.3
var rows: int = 2
## Meters of the ring that each flame of a row takes.
var gap: float = 0.46
## Half the width of a flame and its height, in meters, and how far it leans back.
var flame_width: float = 0.46
var height: float = 0.95
var lean: float = 0.2
var sparks_a_second: float = 20.0
## How much light each quarter of it gives. See FireLights.
var light: float = 0.6
var turn: float = 0.0
var way: float = 1.0
var arms: int = 0
var arm_reach: float = 0.0
var arm_turn: float = 0.0
## 0 to 1 as it runs up, and 0 to 1 as it dies.
var lit: float = 0.0
var burnt: float = 0.0

var _ring: MeshInstance3D
var _arms: MeshInstance3D
var _now: float = 0.0
var _sparks: float = 0.0


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ring = _add_part()
	_arms = _add_part()
	_arms.visible = false


func _add_part() -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.material_override = FlameMeshes.make_paint(_SHADER)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.custom_aabb = AABB(Vector3(-30.0, -8.0, -30.0), Vector3(60.0, 16.0, 60.0))
	add_child(part)
	return part


func show_at(place: Vector3) -> void:
	var delta: float = get_process_delta_time()
	_now += delta
	global_position = place
	var horde: HordeSim = HordeSim.find(self)
	# More flames on a longer ring. Steps of four, so that few meshes are made.
	var in_a_row: int = clampi(roundi(TAU * radius / gap / 4.0) * 4, 20, 72)
	_ring.mesh = FlameMeshes.ring(rows, in_a_row)
	(_ring.material_override as ShaderMaterial).set_shader_parameter("in_a_row", in_a_row)
	_paint(_ring, _measure(horde, place, radius), turn, 0.0)
	_arms.visible = arms > 0
	if arms > 0:
		_arms.mesh = FlameMeshes.arms(arms, _FLAMES_IN_ARM)
		_paint(_arms, _measure(horde, place, (radius + arm_reach) * 0.5), arm_turn, arm_reach)
	_shed(horde, place, delta)
	for n in 4:
		FireLights.offer(self, place + _get_out(turn + TAU * n / 4.0) * radius + Vector3.UP * 0.5, light * lit * (1.0 - burnt))


func _paint(part: MeshInstance3D, ground: PackedFloat32Array, angle: float, reach: float) -> void:
	var paint: ShaderMaterial = part.material_override as ShaderMaterial
	paint.set_shader_parameter("now", _now)
	paint.set_shader_parameter("radius", radius)
	paint.set_shader_parameter("half_width", half_width)
	paint.set_shader_parameter("arm_reach", reach)
	paint.set_shader_parameter("arm_bend", ARM_BEND)
	paint.set_shader_parameter("tall", height)
	paint.set_shader_parameter("flame_width", flame_width)
	paint.set_shader_parameter("lean", lean)
	paint.set_shader_parameter("turn", angle)
	paint.set_shader_parameter("way", way)
	paint.set_shader_parameter("lit", lit)
	paint.set_shader_parameter("burnt", burnt)
	paint.set_shader_parameter("ground", ground)


## The height of the ground around the ring, seen from its middle.
func _measure(horde: HordeSim, place: Vector3, out: float) -> PackedFloat32Array:
	var ground: PackedFloat32Array = PackedFloat32Array()
	ground.resize(_SAMPLES)
	if horde == null:
		return ground
	var middle: float = horde.nav.height_at(place)
	for n in _SAMPLES:
		var spot: Vector3 = place + _get_out(TAU * n / _SAMPLES) * out
		ground[n] = clampf(horde.nav.height_at(spot), middle - _STEEPEST, middle + _STEEPEST) - place.y
	return ground


## Sparks that the turning throws off.
func _shed(horde: HordeSim, place: Vector3, delta: float) -> void:
	_sparks += sparks_a_second * lit * (1.0 - burnt) * (radius / 3.2) * delta
	var shed: FireShed = FireShed.of(self)
	while _sparks >= 1.0:
		_sparks -= 1.0
		var angle: float = randf() * TAU
		var out: Vector3 = _get_out(angle)
		var onward: Vector3 = _get_out(angle + way * PI * 0.5)
		var spot: Vector3 = place + out * (radius + randf_range(-half_width, half_width))
		if horde != null:
			spot.y = horde.nav.height_at(spot)
		shed.flecks.add(spot + Vector3.UP * randf_range(0.3, 0.9), onward * randf_range(3.0, 7.0) + out * randf_range(0.0, 2.0) + Vector3.UP * randf_range(1.0, 4.0), randf_range(0.05, 0.1), 0.0, spot.y)


static func _get_out(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle))


## One row of a ring that runs or falls outward.
static func lay_row(source: Node, middle: Vector3, out_by: float, share: float) -> void:
	var batch: FlameBatch = FlameBatch.of(source)
	var horde: HordeSim = HordeSim.find(source)
	var count: int = clampi(roundi(TAU * out_by / 0.95), 7, 30)
	for n in count:
		var out: Vector3 = _get_out(TAU * (n + randf_range(-0.3, 0.3)) / count)
		var foot: Vector3 = middle + out * out_by
		if horde != null:
			if not horde.nav.is_walkable_at(foot):
				continue
			foot.y = horde.nav.height_at(foot)
		batch.add(foot, 0.42, _ROW_HEIGHT * share * randf_range(0.75, 1.25), out * 0.55, 0.36)
