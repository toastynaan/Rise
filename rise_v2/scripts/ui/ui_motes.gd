class_name UiMotes
extends Control
## A few tiny lights that drift up behind a menu, like fireflies.
##
## UiKit.shade() adds one, so every full-screen menu has them. They keep
## moving while the game is paused.

const _COUNT: int = 16
const _RISE: float = 14.0
const _SWAY: float = 26.0

var _time: float = 0.0
## Where each one starts, from 0 to 1 on both sides, and its own rhythm.
var _seeds: Array[Vector3] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for n in _COUNT:
		_seeds.append(Vector3(randf(), randf(), randf_range(0.6, 1.4)))


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	for n in _COUNT:
		var mote: Vector3 = _seeds[n]
		var beat: float = _time * mote.z
		var at: Vector2 = Vector2(
			mote.x * size.x + sin(beat * 0.7 + n) * _SWAY,
			fposmod(mote.y * size.y - _time * _RISE * mote.z, size.y))
		var color: Color = UiKit.COLD
		if n % 4 == 0:
			color = UiKit.GOLD
		var glow: float = 0.35 + 0.65 * absf(sin(beat * 1.3 + n * 2.0))
		draw_colored_polygon(UiKit.diamond(at, 7.0, 1.3), Color(color, 0.10 * glow))
		draw_colored_polygon(UiKit.diamond(at, 2.4, 1.3), Color(color, 0.85 * glow))
