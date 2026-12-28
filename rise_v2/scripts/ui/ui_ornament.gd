class_name UiOrnament
extends Control
## The mark under the title of a menu: a gold diamond between two blades.
##
## Made in code: column.add_child(UiOrnament.new()).

const _REACH: float = 150.0
const _GAP: float = 18.0


func _init() -> void:
	custom_minimum_size = Vector2(_REACH * 2.0, 22.0)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var middle: Vector2 = size * 0.5
	draw_colored_polygon(UiKit.diamond(middle, 7.0), UiKit.GOLD)
	for side: float in [-1.0, 1.0]:
		var near: Vector2 = middle + Vector2(_GAP * side, 0.0)
		draw_colored_polygon(PackedVector2Array([
			near, near + Vector2(8.0 * side, -2.5), middle + Vector2(_REACH * side, 0.0), near + Vector2(8.0 * side, 2.5)]), UiKit.COLD)
