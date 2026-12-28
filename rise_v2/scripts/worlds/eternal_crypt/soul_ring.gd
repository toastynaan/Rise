class_name SoulRing
extends MeshInstance3D
## The green ring on the ground that shows how far a soul lantern reaches. It
## follows the slopes, and stands out for as long as the lantern burns.
##
##   ring = SoulRing.make(ground, place, 11.0)

const _SIDES: int = 56
const _WIDTH: float = 2.4
const _ABOVE: float = 0.16
const _ROWS: Array[float] = [0.0, 0.5, 1.0]
const _SHADER: Shader = preload("res://shaders/eternal_crypt_ring.gdshader")

var _material: ShaderMaterial = ShaderMaterial.new()


## The ring is made around `place`, so add it to the level, not to the lantern.
static func make(ground: GroundHeights, place: Vector3, radius: float) -> SoulRing:
	var ring: SoulRing = SoulRing.new()
	ring.mesh = _make_mesh(ground, place, radius)
	ring.position = place
	ring._material.shader = _SHADER
	ring._material.set_shader_parameter("ring_color", CryptLook.SOUL)
	ring._material.set_shader_parameter("marks", roundf(radius * 2.4))
	ring.material_override = ring._material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ring


func set_strength(share: float) -> void:
	_material.set_shader_parameter("strength", share)


func fade_out() -> void:
	var tween: Tween = create_tween()
	tween.tween_method(set_strength, 1.4, 0.0, 0.7)
	tween.tween_callback(queue_free)


static func _make_mesh(ground: GroundHeights, place: Vector3, radius: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in _SIDES:
		for row in _ROWS.size() - 1:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var share: float = _ROWS[row + corner.y]
				var spoke: Vector2 = Vector2.from_angle(TAU * float(side + corner.x) / _SIDES) * (radius - _WIDTH * (1.0 - share))
				var height: float = ground.get_height(place + Vector3(spoke.x, 0.0, spoke.y)) - place.y
				tool.set_uv(Vector2(float(side + corner.x) / _SIDES, share))
				tool.add_vertex(Vector3(spoke.x, height + _ABOVE, spoke.y))
	return tool.commit()
