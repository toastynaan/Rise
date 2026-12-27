class_name TreeCrossing
extends RiverCrossing
## A dead giant on the south bank. Blade cuts it through, and it falls across
## the river and stays there as a bridge.

const _WIDTH: float = 4.5
const _TOP: float = 0.4
const _FALL_SECONDS: float = 1.7
## The size of the trunk compared to an ordinary tree.
const _THICKNESS: float = 5.2
const _TALLNESS: float = 1.75

var _trunk: MeshInstance3D


func _build() -> void:
	super()
	var foot: Vector3 = Vector3(0.0, 0.0, RiverLine.HALF_WIDTH + 3.6)
	_trunk = add_part(TreeShapes.make_trunk(), foot, ForestLook.get_bark())
	_trunk.scale = Vector3(_THICKNESS, _TALLNESS, _THICKNESS)
	add_part(TreeShapes.make_stump(), foot, ForestLook.get_bark()).scale = Vector3(_THICKNESS * 1.1, 2.0, _THICKNESS * 1.1)


func _open() -> void:
	Sfx.play(&"cleave")
	var tween: Tween = create_tween()
	tween.tween_property(_trunk, "rotation:x", -PI * 0.5, _FALL_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_trunk, "position:y", _TOP - TreeShapes.FOOT_RADIUS * _THICKNESS * 0.72, _FALL_SECONDS)
	tween.tween_callback(_land)


func _land() -> void:
	lay_bridge(_WIDTH, _TOP)
	GameEvents.camera_shake_requested.emit(0.8)
	Sfx.play(&"impact")
	for n in 4:
		DustClouds.puff(self, global_position + Vector3(0.0, 0.3, lerpf(-7.0, 7.0, n / 3.0)), 2.4)
	var hit: HitInfo = HitInfo.new()
	hit.damage = 400.0
	hit.force = 8.0
	hit.is_secondary = true
	hit.source = &"falling_tree"
	HordeSim.find(self).damage_circle(global_position, RiverLine.HALF_WIDTH + 2.0, hit)
