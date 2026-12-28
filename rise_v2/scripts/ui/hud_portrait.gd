class_name HudPortrait
extends Control
## The Risen's face in a small frame, with his level on a badge under it.
##
## Made by HudVitals. It films a second copy of his head in a little world of
## its own. The copy wears the same two materials as the body in the level, so
## it blinks, flashes when he is hit, burns brighter as he grows and goes dark
## when he dies, all without any code here. See RisenLook.

const RADIUS: float = 42.0

const _MODEL: PackedScene = preload("res://assets/characters/the_risen/the_risen.glb")
## Pictures a second. The face hardly moves, so it needs no more.
const _RATE: float = 30.0
## Pixels of the picture for each pixel of the HUD, for sharp large screens.
const _DETAIL: float = 2.0
## From the head bone to the middle of the picture, and on to the camera.
const _FACE: Vector3 = Vector3(0.0, 0.055, 0.02)
const _CAMERA: Vector3 = Vector3(0.24, 0.02, 0.80)
const _BACK: Color = Color("14202f")
const _LIGHT: Color = Color("2f6a7d")
const _SHAKE: float = 5.0

## How close to death he is, for a pulse. From 0 to 1.
var alarm: float = 0.0:
	set(new_alarm):
		if not is_equal_approx(new_alarm, alarm):
			alarm = new_alarm
			_back.queue_redraw()

var _view: SubViewport = SubViewport.new()
var _back: Control = Control.new()
var _frame: Control = Control.new()
var _level: Label
var _clip: AnimationPlayer
var _skeleton: Skeleton3D
var _wait: float = 0.0
var _shake: float = 0.0
var _flare: float = 0.0
var _home: Vector2


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2.ONE * RADIUS * 2.0
	_home = position
	_build_world()
	_build_frame()


func _process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 4.0)
	position = _home + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake * _SHAKE
	if _flare > 0.0:
		_flare = move_toward(_flare, 0.0, delta * 1.2)
		_frame.queue_redraw()
		_back.queue_redraw()
	_wait -= delta
	if _wait <= 0.0:
		_wait += 1.0 / _RATE
		_wait = maxf(_wait, 0.0)
		_clip.advance(1.0 / _RATE)
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## Dresses the copy in the materials of the real body.
func show_body(body: RisenBody) -> void:
	for part: String in ["Body", "Eyes"]:
		var worn: MeshInstance3D = body.skeleton.get_node(part) as MeshInstance3D
		(_skeleton.get_node(part) as MeshInstance3D).material_override = worn.material_override


func set_level(level: int) -> void:
	_level.text = str(level)


## A jolt, for a hit he took. 1 is a hard one.
func jolt(strength: float) -> void:
	_shake = clampf(_shake + strength, 0.0, 1.0)


## The frame lights up for a moment, for a new level.
func shine() -> void:
	_flare = 1.0


func _build_world() -> void:
	_view.size = Vector2i.ONE * roundi(RADIUS * 2.0 * _DETAIL)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)

	var model: Node3D = _MODEL.instantiate() as Node3D
	_view.add_child(model)
	_skeleton = model.get_node("TheRisen/Skeleton3D") as Skeleton3D
	_clip = model.get_node("AnimationPlayer") as AnimationPlayer
	_clip.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_clip.play(&"idle")
	_clip.advance(0.0)

	var head: Transform3D = _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone("head"))
	var face: Vector3 = head.origin + _FACE
	var camera: Camera3D = Camera3D.new()
	camera.fov = 26.0
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color(0.42, 0.52, 0.64)
	camera.environment.ambient_light_energy = 0.9
	_view.add_child(camera)
	camera.look_at_from_position(face + _CAMERA, face)
	_add_light(Vector3(0.7, 0.8, 1.0), Color(1.0, 0.93, 0.84), 3.2)
	_add_light(Vector3(-1.0, 0.5, -0.7), Color(0.45, 0.8, 1.0), 3.0)


## A light that shines from `side` onto the face.
func _add_light(side: Vector3, color: Color, energy: float) -> void:
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.light_color = color
	light.light_energy = energy
	_view.add_child(light)
	light.look_at_from_position(side, Vector3.ZERO)


func _build_frame() -> void:
	var glass: Polygon2D = Polygon2D.new()
	glass.polygon = _get_octagon(RADIUS)
	glass.color = _BACK
	glass.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	add_child(glass)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.draw.connect(_draw_back)
	glass.add_child(_back)
	var picture: TextureRect = TextureRect.new()
	picture.texture = _view.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = size
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.add_child(picture)

	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.draw.connect(_draw_frame)
	add_child(_frame)
	_level = UiKit.label("1", 15)
	_level.size = Vector2(40.0, 20.0)
	_level.position = Vector2(RADIUS - 20.0, RADIUS * 2.0 - 10.0)
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_level)


## Dark behind, with one hard patch of cold light, so that the skull stands
## out. The patch turns gold for a new level and to the danger colour near
## death.
func _draw_back() -> void:
	var patch: Color = _LIGHT.lerp(UiKit.GOLD, _flare).lerp(UiKit.DANGER, alarm)
	_back.draw_colored_polygon(PackedVector2Array([
		Vector2(RADIUS * 1.15, 0.0), Vector2(RADIUS * 2.0, 0.0), Vector2(RADIUS * 2.0, RADIUS * 1.25), Vector2(RADIUS * 0.75, RADIUS * 2.0), Vector2(0.0, RADIUS * 2.0)]), patch)


func _draw_frame() -> void:
	var ring: PackedVector2Array = _get_octagon(RADIUS)
	ring.append(ring[0])
	_frame.draw_polyline(ring, UiKit.INK, 7.0, true)
	var badge: Vector2 = Vector2(RADIUS, RADIUS * 2.0)
	_frame.draw_colored_polygon(UiKit.diamond(badge, 23.0, 0.8), UiKit.INK)
	_frame.draw_colored_polygon(UiKit.diamond(badge, 17.0, 0.8), UiKit.PLANE.lerp(UiKit.GOLD, _flare))


## Eight corners around the middle of this control, flat side up.
func _get_octagon(radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for n in 8:
		points.append(Vector2.ONE * RADIUS + Vector2.from_angle((n + 0.5) * TAU / 8.0) * radius)
	return points
