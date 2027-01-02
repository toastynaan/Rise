class_name MenuLogo
extends Control
## The name of the game, with a crystal that stands through the I.
##
## Made in code: add_child(MenuLogo.new()). Its middle is the middle of the I.

const _LETTERS: int = 118
## The middle of each letter, from the middle of the I.
const _PLACES: Dictionary[String, float] = {"R": -108.0, "I": 0.0, "S": 92.0, "E": 192.0}
const _CRYSTAL: Vector2 = Vector2(30.0, 142.0)
const _RAY: float = 130.0

var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	MenuLook.draw_crystal(self, Vector2.ZERO, _CRYSTAL, 1.0 + 0.25 * sin(_time * 1.6))
	for side: float in [-1.0, 1.0]:
		var from: Vector2 = Vector2(-162.0, 0.0) if side < 0.0 else Vector2(240.0, 0.0)
		MenuLook.draw_ray(self, from, from + Vector2(_RAY * side, 0.0), Color(MenuLook.VIOLET_LIGHT, 0.9))
		draw_colored_polygon(UiKit.diamond(from, 4.0), MenuLook.VIOLET_LIGHT)
	var font: Font = UiKit.FONT
	# Capitals have no part below the line, so the middle is half their height up.
	var line: float = font.get_ascent(_LETTERS) * 0.36
	for letter in _PLACES:
		var wide: float = font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _LETTERS).x
		var at: Vector2 = Vector2(_PLACES[letter] - wide * 0.5, line)
		draw_string(font, at + Vector2(3.0, 5.0), letter, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _LETTERS, Color(MenuLook.NIGHT, 0.75))
		draw_string(font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _LETTERS, Color("e6e4f4"))
