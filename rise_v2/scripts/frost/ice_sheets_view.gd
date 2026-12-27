class_name IceSheetsView
extends Node3D
## Draws the sheets of IceSheets in one batch. Visual only.

const _SHADER: Shader = preload("res://shaders/ice_floor.gdshader")
const _GROW_TIME: float = 0.3
const _FADE_TIME: float = 0.6
## A sheet is drawn a little wider than it reaches.
const _SCALE: float = 1.18

var sheets: IceSheets

var _batch: MultiMesh


func _ready() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	# Under everything else that is see-through.
	material.render_priority = -1
	_batch = PooledBatch.add_to(self, plane, material, IceSheets.CAPACITY, false)


func _process(_delta: float) -> void:
	var shown: int = 0
	for sheet in sheets.all:
		if shown >= IceSheets.CAPACITY:
			break
		var size: float = sheet.radius * _SCALE
		# Each lies a hair above the last, so overlaps do not flicker.
		var place: Vector3 = sheet.position + Vector3.UP * (0.025 + fmod(shown * 0.0007, 0.05))
		_batch.set_instance_transform(shown, Transform3D(GroundTilt.get_basis(self, place) * Basis.from_scale(Vector3(size, 1.0, size)), place))
		var solid: float = clampf(sheet.time_left / _FADE_TIME, 0.0, 1.0)
		_batch.set_instance_custom_data(shown, Color(sheet.look_seed, solid, float(sheet.look), smoothstep(0.0, _GROW_TIME, sheet.age)))
		shown += 1
	_batch.visible_instance_count = shown
