class_name HeroEmblem
extends Control
## The sign over a character's gift: a six-sided frame with a snowflake, a flame
## or a crystal in it. Drawn in code.

const _REACH: float = 52.0

var _hero: Hero


func _init(hero: Hero) -> void:
	_hero = hero
	custom_minimum_size = Vector2.ONE * _REACH * 2.2
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	var middle: Vector2 = size * 0.5
	for n in 4:
		draw_colored_polygon(_get_frame(middle, _REACH + 4.0 + n * 5.0), Color(_hero.light, 0.06))
	draw_colored_polygon(_get_frame(middle, _REACH), Color(_hero.light.darkened(0.62), 0.85))
	var edge: PackedVector2Array = _get_frame(middle, _REACH)
	edge.append(edge[0])
	draw_polyline(edge, _hero.light.lightened(0.2), 2.5, true)
	match _hero.school:
		Schools.School.FROST:
			_draw_snowflake(middle)
		Schools.School.FIRE:
			_draw_flame(middle)
		_:
			MenuLook.draw_crystal(self, middle, Vector2(13.0, 32.0), 0.8)


func _get_frame(middle: Vector2, reach: float) -> PackedVector2Array:
	var corners: PackedVector2Array = PackedVector2Array()
	for n in 6:
		corners.append(middle + Vector2.UP.rotated(TAU * n / 6.0) * reach)
	return corners


func _draw_snowflake(middle: Vector2) -> void:
	var color: Color = Color("e8f3ff")
	for n in 6:
		var way: Vector2 = Vector2.UP.rotated(TAU * n / 6.0)
		draw_line(middle, middle + way * 34.0, color, 3.0, true)
		for branch: float in [14.0, 24.0]:
			for side: float in [-1.0, 1.0]:
				var from: Vector2 = middle + way * branch
				draw_line(from, from + way.rotated(side * 0.9) * (32.0 - branch) * 0.75, color, 2.4, true)


func _draw_flame(middle: Vector2) -> void:
	for layer: Array in [[1.0, Color("ff7a2c")], [0.62, Color("ffd27a")]]:
		var size_now: float = layer[0]
		var foot: Vector2 = middle + Vector2(0.0, 30.0)
		var outline: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in [Vector2(0, -62), Vector2(7, -46), Vector2(20, -34), Vector2(24, -18), Vector2(17, -4), Vector2(0, 0), Vector2(-17, -4), Vector2(-24, -17), Vector2(-20, -30), Vector2(-12, -38), Vector2(-9, -28), Vector2(-3, -44)]:
			outline.append(foot + point * size_now)
		draw_colored_polygon(outline, layer[1])
