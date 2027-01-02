extends "res://tests/test_harness.gd"
## Checks the Kindled, the character whose head burns: that the body can take the
## place of the Risen, that its fire has the colour of the Fire school, and that a
## Fusion which changes that colour changes it here too.

const _SCENE: PackedScene = preload("res://scenes/player/the_kindled.tscn")

var _body: RisenBody


func _run_tests() -> void:
	silence_abilities()
	await clear_horde()
	_body = _SCENE.instantiate() as RisenBody
	player.get_node("VisualRoot").add_child(_body)
	await frames(20)
	_test_fire()
	await _test_tone()


func _test_fire() -> void:
	section("Fire")
	var skeleton: Skeleton3D = _body.skeleton
	var head: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin
	var mount: Node3D = skeleton.get_node("FireMount")
	check("it burns in the head", mount.visible and mount.position.distance_to(head) < 0.1)
	check("in the colour of Fire", _get_color().is_equal_approx(FlameTone.fire().warm))


func _test_tone() -> void:
	section("Another fire")
	player.fusions.unlock(Fusions.find_definition(&"soulflame"))
	await frames(90)
	check("Soulflame turns it blue", _get_color().is_equal_approx(BlueFire.MID), _get_color().to_html(false))


func _get_color() -> Color:
	return (_body.look as KindledLook).tone.warm
