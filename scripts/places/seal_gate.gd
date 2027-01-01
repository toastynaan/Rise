class_name SealGate
extends WorldGate
## A pane of light across a gap: the red seal that Blood opens, or the door
## of a crypt that only a key opens.

const _SIZE: Vector3 = Vector3(6.0, 4.5, 1.5)

@export var color: Color = Color(0.8, 0.04, 0.08)

var _pane: MeshInstance3D


func _build() -> void:
	add_block(_SIZE)
	var glass: StandardMaterial3D = ForestLook.make_glow(color, 0.8)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = 0.45
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pane: BoxMesh = BoxMesh.new()
	pane.size = Vector3(_SIZE.x, _SIZE.y, 0.12)
	_pane = add_part(pane, Vector3.UP * _SIZE.y * 0.5, glass)
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 1.15
	ring.outer_radius = 1.3
	add_part(ring, Vector3.UP * 2.3, ForestLook.make_glow(color, 2.5), Vector3(PI * 0.5, 0.0, 0.0)).reparent(_pane)


func _open() -> void:
	Sfx.play(&"spell")
	BlastRing.spawn(Level.of(self), global_position, 4.0, color)
	var tween: Tween = create_tween()
	tween.tween_property(_pane, "scale", Vector3(1.0, 0.01, 1.0), 0.6)
	tween.tween_callback(_pane.hide)
