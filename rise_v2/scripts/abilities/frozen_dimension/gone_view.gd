class_name GoneView
extends Node3D
## Shows where bodies are about to fall back into the world: a dark spot on
## the floor that grows while its owner is gone, inside a cold rim. One batch
## for all of them. Visual only. Made by FrozenDimensionRule.

const _SHADER: Shader = preload("res://shaders/gone_spot.gdshader")
const _LIFT: float = 0.09

var gone: GoneBodies

var _batch: MultiMesh


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	_batch = PooledBatch.add_to(self, plane, material, GoneBodies.MOST, false)


func _process(_delta: float) -> void:
	var shown: int = 0
	for entry in gone.all:
		if shown >= GoneBodies.MOST:
			break
		var nearness: float = clampf(1.0 - entry.wait / GoneBodies.GONE_TIME, 0.0, 1.0)
		var size: float = lerpf(0.45, 1.0, nearness)
		_batch.set_instance_transform(shown, Transform3D(Basis.from_scale(Vector3(size, 1.0, size)), gone.find_landing(entry) + Vector3.UP * _LIFT))
		_batch.set_instance_custom_data(shown, Color(nearness, entry.place.x * 0.37, 0.0, 0.0))
		shown += 1
	_batch.visible_instance_count = shown
