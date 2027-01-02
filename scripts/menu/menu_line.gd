class_name MenuLine
extends Control
## A thin line with a small diamond on its middle, between two parts of a page.

var _color: Color
var _strength: float


func _init(color: Color, strength: float) -> void:
	_color = color
	_strength = strength
	custom_minimum_size = Vector2(0.0, 22.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var middle: Vector2 = size * 0.5
	for side: float in [-1.0, 1.0]:
		MenuLook.draw_ray(self, middle, middle + Vector2(size.x * 0.46 * side, 0.0), Color(_color, _strength), 2.0)
	draw_colored_polygon(UiKit.diamond(middle, 5.0), Color(_color.lightened(0.5), _strength))
