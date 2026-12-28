class_name SchoolAltar
extends WorldPlace
## An altar of a school you do not know. It teaches you one of its moves and
## lets this run draw cards from one more school. Two great horns hold a light
## over it.

const _HORN: Color = Color(0.40, 0.42, 0.46)


func _on_near(_delta: float) -> void:
	spend()
	player.rewards.offer_school()


func _build() -> void:
	near_radius = 2.6
	add_stone(Vector3(3.6, 0.4, 3.6), Vector3.UP * 0.15)
	add_stone(Vector3(2.4, 0.5, 2.4), Vector3.UP * 0.5)
	add_stone(Vector3(1.1, 0.9, 1.1), Vector3.UP * 1.1)
	add_part(PlaceShapes.make_horns(), Vector3(0.0, 0.0, -1.0), ForestLook.get_flat(_HORN))
	var orb: SphereMesh = SphereMesh.new()
	orb.radius = 0.8
	orb.height = 1.6
	orb.radial_segments = 8
	orb.rings = 4
	add_part(orb, Vector3(0.0, 6.4, -1.0), ForestLook.make_glow(color, 1.1))
	add_light(5.0, 16.0, 3.0)
