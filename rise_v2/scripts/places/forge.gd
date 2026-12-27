class_name Forge
extends WorldPlace
## An old forge that still burns. It makes one move better at using one
## stat: that grade goes up a step for the rest of the run.


func _on_near(_delta: float) -> void:
	if not player.rewards.has_grade_to_raise():
		map.show_hint("FORGE  ·  None of your moves can get any better here")
		return
	spend()
	player.rewards.offer_forge()


func _build() -> void:
	near_radius = 2.8
	add_stone(Vector3(3.2, 1.5, 2.2), Vector3(0.0, 0.7, -1.6))
	add_stone(Vector3(1.1, 4.4, 1.1), Vector3(-0.9, 2.2, -2.0), Vector3(0.0, 0.2, 0.0))
	var coals: BoxMesh = BoxMesh.new()
	coals.size = Vector3(1.6, 0.16, 1.1)
	add_part(coals, Vector3(0.6, 1.5, -1.4), ForestLook.make_glow(color, 3.0))
	add_stone(Vector3(0.7, 0.8, 0.7), Vector3(0.5, 0.4, 0.6))
	add_stone(Vector3(1.5, 0.35, 0.6), Vector3(0.5, 0.95, 0.6))
	add_light(2.2, 11.0, 3.0)
