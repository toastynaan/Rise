class_name BlueFire
extends Node3D
## Draws all the blue flames of the Soulflame Fusion in one batch, with two
## lights.
##
##   BlueFire.of(self).add(place, 0.4, 0.8, seed)       once a frame
##   BlueFire.of(self).rise(place, 0.6, 2.5, 0.5)       one flame that leaps
##                                                      up and dies down
##   BlueFire.of(self).stream(from, player, 0.4)        fire that is drawn
##                                                      over to a node
##   BlueFire.of(self).flash(place, 8.0)                a short light
##
## Visual only.

const _GROUP: String = "blue_fire"
const _MOST: int = 420
const _MOST_SHORT: int = 200
const _STREAM_TIME: float = 0.4
const _STREAM_FLAMES: int = 7
const _LIGHT_REACH: float = 7.0
const _LIGHT_MOST: float = 1.6
const _LIGHT_COLOR: Color = Color(0.3, 0.6, 1.0)
const _DEEP: Color = Color(0.03, 0.1, 0.62)
const _MID: Color = Color(0.1, 0.42, 1.0)
const _CORE: Color = Color(0.72, 0.94, 1.0)


## A flame that lives by itself for a moment.
class Short:
	var place: Vector3
	var size: Vector2
	## Below 0 it has not started yet.
	var age: float
	var life: float
	var look_seed: float = randf()
	## For a stream: what it flies to.
	var target: Node3D


var _cards: FlameCards
var _shorts: Array[Short] = []
var _glow: OmniLight3D
var _flash: OmniLight3D
var _flash_tween: Tween
## Sum of the places added this frame, and how many.
var _sum: Vector3 = Vector3.ZERO
var _count: int = 0


static func of(source: Node) -> BlueFire:
	var fire: BlueFire = source.get_tree().get_first_node_in_group(_GROUP) as BlueFire
	if fire == null:
		fire = BlueFire.new()
		Level.of(source).add_child(fire)
	return fire


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# After everything that adds a flame.
	process_priority = 90
	_cards = FlameCards.make(_MOST)
	var look: ShaderMaterial = _cards.multimesh.mesh.surface_get_material(0)
	look.set_shader_parameter("deep_color", _DEEP)
	look.set_shader_parameter("mid_color", _MID)
	look.set_shader_parameter("core_color", _CORE)
	add_child(_cards)
	_glow = _make_light()
	_flash = _make_light()


func add(place: Vector3, width: float, height: float, look_seed: float, heat: float = 1.0, lean: float = 0.0) -> void:
	_cards.add(place, width, height, look_seed, heat, lean)
	_sum += place
	_count += 1


func rise(place: Vector3, width: float, height: float, seconds: float, delay: float = 0.0) -> void:
	_start(place, Vector2(width, height), seconds, delay)


func stream(from: Vector3, target: Node3D, width: float) -> void:
	for n in _STREAM_FLAMES:
		var one: Short = _start(from, Vector2(width, width * 1.7), _STREAM_TIME, n * 0.035)
		if one != null:
			one.target = target


func flash(place: Vector3, reach: float) -> void:
	_flash.global_position = place + Vector3.UP * 1.6
	_flash.omni_range = reach
	_flash.light_energy = 2.2
	_flash.show()
	if _flash_tween != null:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "light_energy", 0.0, 0.4)
	_flash_tween.tween_callback(_flash.hide)


func _start(place: Vector3, size: Vector2, life: float, delay: float) -> Short:
	if _shorts.size() >= _MOST_SHORT:
		return null
	var one: Short = Short.new()
	one.place = place
	one.size = size
	one.life = life
	one.age = -delay
	_shorts.append(one)
	return one


func _process(delta: float) -> void:
	for n in range(_shorts.size() - 1, -1, -1):
		var one: Short = _shorts[n]
		one.age += delta
		if one.age >= one.life or (one.target != null and not is_instance_valid(one.target)):
			_shorts.remove_at(n)
		elif one.age > 0.0:
			_show_short(one)
	_cards.show_cards()
	_cards.clear()
	_glow.visible = _count > 0
	if _count > 0:
		_glow.global_position = _sum / _count + Vector3.UP * 1.2
		_glow.light_energy = minf(0.3 + 0.09 * _count, _LIGHT_MOST)
	_sum = Vector3.ZERO
	_count = 0


func _show_short(one: Short) -> void:
	var share: float = one.age / one.life
	if one.target != null:
		var goal: Vector3 = one.target.get_global_transform_interpolated().origin + Vector3.UP * 1.1
		var place: Vector3 = one.place.lerp(goal, share * share * (3.0 - 2.0 * share))
		_cards.add(place + Vector3.DOWN * one.size.y * 0.3, one.size.x, one.size.y, one.look_seed, 1.1 * (1.0 - share * 0.4))
		return
	var up: float = smoothstep(0.0, 0.25, share)
	_cards.add(one.place, one.size.x * (1.0 - share * 0.35), one.size.y * up, one.look_seed, 1.15 * (1.0 - share * share))


func _make_light() -> OmniLight3D:
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = _LIGHT_COLOR
	light.light_specular = 0.2
	light.omni_range = _LIGHT_REACH
	light.visible = false
	add_child(light)
	return light
