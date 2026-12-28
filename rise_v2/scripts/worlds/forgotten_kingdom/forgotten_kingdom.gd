class_name ForgottenKingdom
extends WorldFloor
## A first sketch, to be replaced.


func _plan() -> void:
	arrival = Vector2(0.0, 96.0)
	guardian_at = Vector2(0.0, -76.0)
	way_down = Vector2(0.0, -96.0)
	entries = PackedVector2Array([Vector2(-105.0, 0.0), Vector2(105.0, 0.0), Vector2(-90.0, -100.0), Vector2(90.0, -100.0)])
	shape.roll(3.0, 40.0, luck)
	shape.raise(arrival, 12.0, 48.0, 12.0)
	shape.level(guardian_at, 22.0, 10.0, 1.0)
	shape.level(way_down, 6.0, 8.0, 1.0)
	shape.smooth(4)
	shape.limit_grade()
	shape.dig_line(PackedVector2Array([Vector2(-120.0, 10.0), Vector2(-20.0, 0.0), Vector2(120.0, 14.0)]), 5.0)
	shape.fill_line(Vector2(0.0, 20.0), Vector2(0.0, -20.0), 4.0)
	shape.paint_line(WorldShape.PATH, arrival, guardian_at, 1.2, 3.4)
	claim_line(arrival, way_down, 5.0)
	claim(guardian_at, 22.0)


func _fill() -> void:
	mason.add_house(Vector2(24.0, 40.0), Vector2(12.0, 10.0), 5.0, 0.4, 0.2, true)
	mason.add_tower(Vector2(-22.0, 44.0), 3.2, 11.0)
	mason.add_arch(Vector2(0.0, 60.0), 6.0, 7.0)
	add_place("shrine", Vector2(30.0, -30.0), "Shrine", Color(1.0, 0.8, 0.42))
	add_chest(Vector2(-30.0, -30.0))
	for at in scatter(12, 14.0, 2.0):
		add_column(at)
