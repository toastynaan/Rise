class_name BoulderGate
extends WorldGate
## A boulder in a gap. Force tears it out of the ground and throws it away.

const _SIZE: Vector3 = Vector3(6.0, 4.5, 3.0)

var _rock: MeshInstance3D


func _build() -> void:
	add_block(_SIZE)
	var shape: SphereMesh = SphereMesh.new()
	shape.radius = 3.0
	shape.height = 5.2
	shape.radial_segments = 9
	shape.rings = 5
	_rock = add_part(shape, Vector3.UP * 1.9, ForestLook.get_rock())


func _open() -> void:
	Sfx.play(&"impact")
	DustClouds.puff(self, global_position + Vector3.UP, 3.0)
	var away: Vector3 = (global_position - player.global_position).slide(Vector3.UP).normalized()
	var tween: Tween = create_tween()
	tween.tween_property(_rock, "global_position", _rock.global_position + Vector3.UP * 7.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(_rock, "rotation", Vector3(1.4, 0.8, 0.5), 0.7)
	tween.tween_property(_rock, "global_position", _rock.global_position + away * 90.0 + Vector3.UP * 26.0, 1.1).set_ease(Tween.EASE_IN)
	tween.tween_callback(_rock.queue_free)
