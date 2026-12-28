class_name HudBar
extends Control
## A slim flat bar with a pointed end. Health, experience, the Aegis barrier,
## the bosses and the hints all use it.
##
## Made in code: HudBar.new(color, size). Set `value` from 0 to 1. What a blow
## took stays pale for a moment and then drains away, if `has_trail` is on.

## Seconds the pale part waits, and how much of the bar it loses a second.
const _TRAIL_WAIT: float = 0.3
const _TRAIL_SPEED: float = 0.7
const _TRAIL: Color = Color(UiKit.TEXT, 0.95)
## How much of the height the lit upper plane takes.
const _LIT_SHARE: float = 0.42

var value: float = 1.0:
	set(new_value):
		new_value = clampf(new_value, 0.0, 1.0)
		if is_equal_approx(new_value, value):
			return
		if new_value < value:
			_wait = _TRAIL_WAIT
		value = new_value
		_trail = maxf(_trail, value)
		queue_redraw()
var has_trail: bool = false
## How far the bar turns to the danger colour, for a pulse. From 0 to 1.
var alarm: float = 0.0:
	set(new_alarm):
		if not is_equal_approx(new_alarm, alarm):
			alarm = new_alarm
			queue_redraw()

var _color: Color
var _trail: float = 1.0
var _wait: float = 0.0


func _init(color: Color, bar_size: Vector2) -> void:
	_color = color
	custom_minimum_size = bar_size
	size = bar_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if _trail <= value:
		return
	_wait -= delta
	if _wait <= 0.0:
		_trail = move_toward(_trail, value, _TRAIL_SPEED * delta)
		queue_redraw()


func _draw() -> void:
	draw_colored_polygon(_get_shape(0.0, 1.0), Color(UiKit.INK, 0.9))
	if has_trail and _trail > value:
		_fill(_trail, _TRAIL)
	_fill(value, _color.lerp(UiKit.DANGER, alarm))


## Fills the bar up to `share`: one flat colour, and a lighter plane above it
## with a hard edge.
func _fill(share: float, color: Color) -> void:
	var inset: float = maxf(size.y * 0.18, 2.0)
	var shape: PackedVector2Array = _get_shape(inset, share)
	if shape.is_empty():
		return
	draw_colored_polygon(shape, color)
	var height: float = size.y - inset * 2.0
	var end: float = minf(shape[1].x, _get_end(inset, share))
	draw_rect(Rect2(inset, inset, end - inset, height * _LIT_SHARE), color.lightened(0.28))


## Where the first `share` of the bar ends.
func _get_end(inset: float, share: float) -> float:
	return lerpf(inset, size.x - inset * 1.5, share)


## The outline of the first `share` of the bar, `inset` pixels inside its
## edge. Empty when there is too little to draw. The second point is the end
## of the flat top.
func _get_shape(inset: float, share: float) -> PackedVector2Array:
	var left: float = inset
	var right: float = _get_end(inset, 1.0)
	var top: float = inset
	var bottom: float = size.y - inset
	var half: float = (bottom - top) * 0.5
	var shoulder: float = right - half
	var end: float = _get_end(inset, share)
	if end - left < 1.0:
		return PackedVector2Array()
	if end <= shoulder:
		return PackedVector2Array([Vector2(left, top), Vector2(end, top), Vector2(end, bottom), Vector2(left, bottom)])
	var open: float = right - end
	if open < 0.3:
		return PackedVector2Array([Vector2(left, top), Vector2(shoulder, top), Vector2(right, top + half), Vector2(shoulder, bottom), Vector2(left, bottom)])
	return PackedVector2Array([
		Vector2(left, top), Vector2(shoulder, top), Vector2(end, top + half - open),
		Vector2(end, top + half + open), Vector2(shoulder, bottom), Vector2(left, bottom)])
