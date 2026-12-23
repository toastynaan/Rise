class_name SlashFlash
extends MeshInstance3D
## A thin line of steel that appears where a cut lands and is gone at once.
##
## Made in code with SlashFlash.spawn(), or SlashFlash.along() for a line
## that runs a given way. It frees itself when done.
## Visual only. Removing it changes nothing about gameplay.

const COLOR: Color = Color(0.8, 0.87, 1.0)
const _DRAW_TIME: float = 0.05
const _FADE_TIME: float = 0.13
## Thickness at the middle, in meters. Both ends are points.
const _THICKNESS: float = 0.055
## The most lines repeat() shows in one physics tick.
const _MAX_REPEATS: int = 4

static var _line_mesh: ArrayMesh
static var _repeat_tick: int = -1
static var _repeat_count: int = 0


## Shows a cut line through `position`, at a random slant. `length` is in
## meters.
static func spawn(level: Node, position: Vector3, length: float) -> void:
	# Any diagonal, so repeated cuts do not look identical.
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.RIGHT, randf_range(-0.9, 0.9)).rotated(Vector3.UP, randf() * TAU)
	along(level, position, way, length)


## Shows a cut line through `position` that runs along `way`.
static func along(level: Node, position: Vector3, way: Vector3, length: float, thickness: float = _THICKNESS) -> void:
	var flash: SlashFlash = SlashFlash.new()
	level.add_child(flash)
	flash._play(position, way.normalized(), length, thickness)


## Shows that a cut landed again on an enemy standing at `feet`.
static func repeat(source: Node, feet: Vector3, direction: Vector3) -> void:
	var tick: int = Engine.get_physics_frames()
	if tick != _repeat_tick:
		_repeat_tick = tick
		_repeat_count = 0
	_repeat_count += 1
	if _repeat_count > _MAX_REPEATS:
		return
	var side: Vector3 = direction.cross(Vector3.UP) + Vector3.UP * randf_range(0.3, 0.9)
	along(Level.of(source), feet + Vector3.UP * 1.1, side, 2.0)


## A line 1 m long and 1 m thick, pointed at both ends, to be scaled.
static func get_line_mesh() -> ArrayMesh:
	if _line_mesh == null:
		_line_mesh = _build_line_mesh()
	return _line_mesh


func _play(at: Vector3, way: Vector3, length: float, thickness: float) -> void:
	mesh = get_line_mesh()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var up: Vector3 = Vector3.UP
	if absf(way.y) > 0.99:
		up = Vector3.RIGHT
	look_at_from_position(at, at + way, up)
	scale = Vector3(thickness, thickness, length * 0.2)
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector3(thickness, thickness, length), _DRAW_TIME)
	tween.tween_property(self, "scale", Vector3(0.001, 0.001, length * 1.1), _FADE_TIME).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


static func _build_line_mesh() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: Array[Vector3] = [Vector3(0.5, 0.0, 0.0), Vector3(0.0, 0.5, 0.0), Vector3(-0.5, 0.0, 0.0), Vector3(0.0, -0.5, 0.0)]
	for n in 4:
		for tip: Vector3 in [Vector3(0.0, 0.0, 0.5), Vector3(0.0, 0.0, -0.5)]:
			tool.add_vertex(ring[n])
			tool.add_vertex(ring[(n + 1) % 4])
			tool.add_vertex(tip)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = COLOR
	tool.set_material(material)
	return tool.commit()
