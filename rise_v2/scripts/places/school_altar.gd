class_name SchoolAltar
extends WorldPlace
## An altar of a school you do not know. It teaches you one of its moves and
## lets this run draw cards from one more school.


func _on_near(_delta: float) -> void:
	spend()
	player.rewards.offer_school()


func _build() -> void:
	near_radius = 2.6
	add_stone(Vector3(3.4, 0.4, 3.4), Vector3.UP * 0.15)
	add_stone(Vector3(2.4, 0.5, 2.4), Vector3.UP * 0.5)
	add_stone(Vector3(1.1, 0.9, 1.1), Vector3.UP * 1.1)
	for side: float in [-1.0, 1.0]:
		add_stone(Vector3(0.6, 4.6, 0.6), Vector3(side * 2.2, 2.2, -1.2), Vector3(0.0, 0.3, side * 0.05))
	add_stone(Vector3(5.6, 0.5, 0.8), Vector3(0.0, 4.6, -1.2))
	var orb: SphereMesh = SphereMesh.new()
	orb.radius = 0.42
	orb.height = 0.84
	add_part(orb, Vector3.UP * 2.1, ForestLook.make_glow(color, 3.0))
	add_light(2.4, 11.0)
