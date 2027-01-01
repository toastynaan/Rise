class_name ChoiceCard
extends Button
## One card on the choice screen: a plane of ink with a slanted patch of
## light in the colour of its school. A tier-up, a Fusion or a class has a
## broad band of colour at the top, any other card a thin one.
##
## Made by ChoiceScreen. The card under the mouse rises into the warm light.

const _SIZE: Vector2 = Vector2(380.0, 440.0)
const _SMALL_SIZE: Vector2 = Vector2(340.0, 384.0)
## A card with more letters than this is written smaller.
const _LONG_TEXT: int = 320
const _CUT: float = 26.0
const _BAND: float = 50.0
const _THIN_BAND: float = 9.0
const _MARGIN: float = 26.0
const _KEY_REACH: float = 21.0
const _LIFT: float = 12.0
const _SHADOW: Vector2 = Vector2(10.0, 12.0)

## What falls on the card under the mouse: gold to pick it, the danger colour
## to banish it.
var light: Color = UiKit.GOLD:
	set(new_light):
		light = new_light
		_plate.queue_redraw()

var _option: ChoiceOption
var _is_small: bool
## Holds everything seen, so that it can rise while the button stays put.
var _plate: Control = Control.new()
var _key: Label
var _lit: float = 0.0
var _tween: Tween


func _init(option: ChoiceOption, index: int, is_small: bool) -> void:
	_option = option
	_is_small = is_small
	custom_minimum_size = _SIZE
	if is_small:
		custom_minimum_size = _SMALL_SIZE
	for state: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_plate.size = custom_minimum_size
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.draw.connect(_draw_plate)
	add_child(_plate)
	_write(index)


func _ready() -> void:
	mouse_entered.connect(set_lit.bind(true))
	mouse_exited.connect(set_lit.bind(false))


## Slides the card in from below, `delay` seconds from now.
func arrive(delay: float) -> void:
	_plate.modulate.a = 0.0
	_plate.position.y = 46.0
	_tween = create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_tween.tween_property(_plate, "position:y", 0.0, 0.32).set_delay(delay)
	_tween.tween_property(_plate, "modulate:a", 1.0, 0.16).set_delay(delay).set_trans(Tween.TRANS_LINEAR)


func set_lit(is_lit: bool) -> void:
	if _tween != null:
		_tween.kill()
	_plate.modulate.a = 1.0
	_tween = create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(_plate, "position:y", -_LIFT * float(is_lit), 0.14)
	_tween.tween_method(_set_light, _lit, float(is_lit), 0.14)


func _set_light(share: float) -> void:
	_lit = share
	_key.add_theme_color_override("font_color", UiKit.TEXT.lerp(UiKit.INK, share))
	_plate.queue_redraw()


func _draw_plate() -> void:
	var full: Vector2 = _plate.size
	var shape: PackedVector2Array = PackedVector2Array([
		Vector2.ZERO, Vector2(full.x - _CUT, 0.0), Vector2(full.x, _CUT),
		full, Vector2(_CUT, full.y), Vector2(0.0, full.y - _CUT)])
	var shadow: PackedVector2Array = PackedVector2Array()
	for point in shape:
		shadow.append(point + _SHADOW * (1.0 + _lit * 0.8))
	_plate.draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.5))
	var body: Color = UiKit.INK.lerp(UiKit.PLANE, 0.35 + 0.45 * _lit)
	_plate.draw_colored_polygon(shape, body)

	# The patch of light. Its edge is hard, as on a floor under trees.
	var patch: Color = body.lerp(_option.color, 0.11).lerp(light, 0.13 * _lit)
	_plate.draw_colored_polygon(PackedVector2Array([
		Vector2(full.x * 0.66, 0.0), Vector2(full.x - _CUT, 0.0), Vector2(full.x, _CUT),
		Vector2(full.x, full.y * 0.46), Vector2(full.x * 0.46, full.y), Vector2(full.x * 0.12, full.y)]), patch)

	_draw_band(full.x)
	if _lit > 0.0:
		_plate.draw_colored_polygon(PackedVector2Array([
			Vector2(_CUT - _THIN_BAND, full.y - _THIN_BAND), Vector2(full.x, full.y - _THIN_BAND), full, Vector2(_CUT, full.y)]), Color(light, _lit))

	var foot: Vector2 = Vector2(full.x * 0.5, full.y)
	_plate.draw_colored_polygon(UiKit.diamond(foot, _KEY_REACH + 5.0), UiKit.INK)
	_plate.draw_colored_polygon(UiKit.diamond(foot, _KEY_REACH), UiKit.PLANE.lerp(light, _lit))


## The colour at the top: broad and slanted on a special card, else a line.
func _draw_band(width: float) -> void:
	var band: PackedVector2Array = PackedVector2Array([
		Vector2.ZERO, Vector2(width - _CUT, 0.0), Vector2(width - _CUT + _THIN_BAND, _THIN_BAND), Vector2(0.0, _THIN_BAND)])
	if _option.is_special:
		band = PackedVector2Array([
			Vector2.ZERO, Vector2(width - _CUT, 0.0), Vector2(width, _CUT), Vector2(width, _CUT + 8.0), Vector2(0.0, _BAND)])
	_plate.draw_colored_polygon(band, _option.frame)


func _write(index: int) -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = _MARGIN
	column.offset_right = -_MARGIN
	column.offset_top = 9.0
	column.offset_bottom = -_KEY_REACH - 14.0
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 12)
	_plate.add_child(column)

	column.add_child(_make_tag())
	var title: Label = UiKit.label(_option.title, 32)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(title)
	var body_size: int = 19
	if _option.body.length() > _LONG_TEXT or _is_small:
		body_size = 15
	var body: Label = UiKit.label(_option.body, body_size)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Text that is too long is cut off. It never leaves the card.
	body.clip_text = true
	body.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	column.add_child(body)
	if not _option.grades.is_empty():
		var grades: Label = UiKit.label(_option.grades, 15, UiKit.COLD)
		grades.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(grades)

	_key = UiKit.label(str(index + 1), 18)
	_key.size = Vector2.ONE * _KEY_REACH * 2.0
	_key.position = Vector2(_plate.size.x * 0.5, _plate.size.y) - Vector2.ONE * _KEY_REACH
	_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_plate.add_child(_key)


## The small line at the top. On a broad band it is written in ink, unless the
## band is too dark for that.
func _make_tag() -> Label:
	var tag: Label = UiKit.label(_option.tag, 16, _option.color.lightened(0.15))
	tag.clip_text = true
	tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tag.custom_minimum_size = Vector2(0.0, 34.0)
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _option.is_special:
		tag.custom_minimum_size.y = 40.0
		tag.add_theme_color_override("font_color", UiKit.INK)
		if _option.frame.get_luminance() < 0.3:
			tag.add_theme_color_override("font_color", UiKit.TEXT)
	return tag
