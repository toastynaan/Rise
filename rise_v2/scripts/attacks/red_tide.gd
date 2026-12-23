class_name RedTide
extends Node3D
## A wave of blood that sweeps through the crowd, carries it along and
## leaves the floor wet.
##
## Made in code by CrimsonPoolZone: set `hit` and `half_width`, add it to
## the level and call launch(). It ends after DISTANCE meters, or at a wall.

const DISTANCE: float = 15.0
const _SPEED: float = 11.0
const _HEIGHT: float = 1.7
const _RISE_TIME: float = 0.25
const _REACH: float = 0.9
const _SPILL_STEP: float = 0.75
const _SPILL_WIDTH: float = 1.6

var hit: HitInfo
var half_width: float = 3.0

var _direction: Vector3 = Vector3.FORWARD
var _travelled: float = 0.0
var _age: float = 0.0
var _last_spill: float = 0.0
var _cuts: CutOnce = CutOnce.new()
var _horde: HordeSim
var _material: ShaderMaterial = BloodLook.liquid(0.1, 0.0, 0.08)


func launch(from: Vector3, direction: Vector3) -> void:
	_horde = HordeSim.find(self)
	_direction = direction
	var wave: MeshInstance3D = BloodLook.make_visual(_build_wave(), _material)
	add_child(wave)
	look_at_from_position(from, from + direction)
	scale = Vector3(1.0, 0.05, 1.0)
	reset_physics_interpolation()
	BloodFx.burst(self, from, half_width)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"well")


func _physics_process(delta: float) -> void:
	_age += delta
	var step: float = _SPEED * delta
	_travelled += step
	global_position += _direction * step
	global_position.y = lerpf(global_position.y, _horde.nav.height_at(global_position), 0.25)
	var left: float = (DISTANCE - _travelled) / _SPEED
	scale.y = maxf(smoothstep(0.0, _RISE_TIME, _age) * smoothstep(0.0, _RISE_TIME, left), 0.02)
	var side: Vector3 = _direction.cross(Vector3.UP) * half_width
	_cuts.strip(self, global_position - side, global_position + side, _REACH, hit, _direction)
	_last_spill += step
	if _last_spill >= _SPILL_STEP:
		_last_spill = 0.0
		SpilledBlood.of(self).spill(global_position + side * randf_range(-0.5, 0.5), minf(half_width * 0.5, _SPILL_WIDTH))
	if _travelled >= DISTANCE or not _horde.nav.is_walkable_at(global_position + _direction):
		_break()


func _break() -> void:
	set_physics_process(false)
	BloodFx.burst(self, global_position, half_width)
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale:y", 0.02, _RISE_TIME)
	tween.tween_callback(queue_free)


## A wall of blood that curls over toward -Z and is lower at its ends.
func _build_wave() -> ArrayMesh:
	const COLUMNS: int = 28
	# How far forward and how high the wave is, from its back to its toe.
	const PROFILE: Array[Vector2] = [Vector2(-1.7, 0.0), Vector2(-0.95, 0.35), Vector2(-0.4, 0.8), Vector2(0.1, 1.0), Vector2(0.48, 0.93), Vector2(0.55, 0.74), Vector2(0.24, 0.6), Vector2(0.12, 0.3), Vector2(0.3, 0.0)]
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for column in COLUMNS + 1:
		var across: float = 2.0 * column / COLUMNS - 1.0
		var height: float = _HEIGHT * pow(maxf(1.0 - across * across, 0.0), 0.4) * (0.88 + 0.12 * sin(column * 1.9))
		for point in PROFILE:
			tool.add_vertex(Vector3(across * half_width, point.y * height, -point.x + 0.5 * across * across))
	for column in COLUMNS:
		for n in PROFILE.size() - 1:
			var here: int = column * PROFILE.size() + n
			var next: int = here + PROFILE.size()
			for corner: int in [here, here + 1, next, here + 1, next + 1, next]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()
