class_name HudIcon
extends Control
## A small picture for the HUD, drawn in code: a skull or a stopwatch.
##
## Made in code: HudIcon.new(HudIcon.Kind.SKULL).

enum Kind { SKULL, CLOCK }

const _SIZE: float = 18.0

var _kind: Kind


func _init(kind: Kind) -> void:
	_kind = kind
	custom_minimum_size = Vector2.ONE * _SIZE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	match _kind:
		Kind.SKULL:
			_draw_skull()
		Kind.CLOCK:
			_draw_clock()


func _draw_skull() -> void:
	draw_circle(Vector2(9.0, 7.5), 6.8, UiKit.TEXT, true, -1.0, true)
	draw_rect(Rect2(5.5, 11.0, 7.0, 5.5), UiKit.TEXT)
	for x: float in [6.4, 11.6]:
		draw_circle(Vector2(x, 8.2), 1.9, Color(UiKit.INK, 1.0), true, -1.0, true)
	for x: float in [7.8, 10.2]:
		draw_line(Vector2(x, 13.5), Vector2(x, 16.5), Color(UiKit.INK, 1.0), 1.0)


func _draw_clock() -> void:
	var middle: Vector2 = Vector2(9.0, 10.0)
	draw_arc(middle, 6.6, 0.0, TAU, 32, UiKit.TEXT, 1.6, true)
	draw_line(Vector2(9.0, 3.0), Vector2(9.0, 0.8), UiKit.TEXT, 2.2)
	draw_line(middle, middle + Vector2(0.0, -4.0), UiKit.TEXT, 1.5, true)
	draw_line(middle, middle + Vector2(2.8, 1.4), UiKit.TEXT, 1.5, true)
