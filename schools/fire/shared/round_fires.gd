class_name RoundFires
extends Node3D
## Draws the flames of the round patches of FirePatches (FirePatch.Look.ROUND):
## circles of small flames that turn. The Flame Trail is made of them, and the
## ground behind a Flame Wave with Hot Ground. Visual only. The ground under
## them is BurntGround, laid by FirePatchesView.

const _CROWN: Shader = preload("res://schools/fire/shared/round_crown.gdshader")
## They stand around the edge. Inside one sees the burnt ground.
const _FLAMES: int = 8
const _GROWS_IN: float = 0.22
const _DIES_IN: float = 0.7
const _SPARKS_A_SECOND: float = 3.0

var patches: FirePatches

var _crowns: MultiMeshInstance3D
var _now: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_crowns = FirePatchesView.make_batch(FlameMeshes.ring(1, _FLAMES), _CROWN)
	(_crowns.material_override as ShaderMaterial).set_shader_parameter("in_a_row", _FLAMES)
	add_child(_crowns)


func _process(delta: float) -> void:
	_now += delta
	var shown: int = 0
	var round: Array[FirePatch] = patches.all.filter(func(patch: FirePatch) -> bool: return patch.look == FirePatch.Look.ROUND)
	FirePatchesView.sort_far_to_near(round, get_viewport().get_camera_3d())
	for patch in round:
		var lit: float = clampf(patch.age / _GROWS_IN, 0.0, 1.0)
		var burnt: float = 1.0 - clampf(patch.time_left / _DIES_IN, 0.0, 1.0)
		var place: Transform3D = Transform3D(patch.tilt.scaled(Vector3.ONE * patch.radius), patch.position)
		var look: Color = Color(patch.flame_seed, lit, burnt, patch.flare)
		_crowns.multimesh.set_instance_transform(shown, place)
		_crowns.multimesh.set_instance_custom_data(shown, look)
		shown += 1
		FireLights.offer(self, patch.position, clampf(patch.radius * 0.6, 0.3, 3.0) * lit * (1.0 - burnt))
		if burnt == 0.0 and randf() < _SPARKS_A_SECOND * patch.radius * delta:
			_shed(patch)
	_crowns.multimesh.visible_instance_count = shown
	(_crowns.material_override as ShaderMaterial).set_shader_parameter("now", _now)


func _shed(patch: FirePatch) -> void:
	var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	FireShed.of(self).flecks.add(patch.position + out * patch.radius * 0.85 + Vector3.UP * 0.3, out.cross(Vector3.UP) * 1.5 + Vector3.UP * randf_range(1.5, 4.0), randf_range(0.04, 0.085), 0.0, patch.position.y)
