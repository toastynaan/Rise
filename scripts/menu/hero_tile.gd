class_name HeroTile
extends Control
## One character in the column on the left of the character screen: a small
## picture, framed in violet when it is the chosen one.

signal chosen

const SIZE: Vector2 = Vector2(166.0, 172.0)
const _DETAIL: float = 1.5
## Frames the cloth gets to come to rest before the picture stays as it is.
const _SETTLE: int = 90

var hero: Hero
var is_selected: bool = false:
	set(new_selected):
		is_selected = new_selected
		_picture.modulate = Color.WHITE if is_selected else Color(0.74, 0.74, 0.90)
		queue_redraw()

var _picture: TextureRect = TextureRect.new()
var _view: SubViewport = SubViewport.new()
var _frames: int = 0


func _init(new_hero: Hero) -> void:
	hero = new_hero
	custom_minimum_size = SIZE


func _ready() -> void:
	_view.size = Vector2i(SIZE * _DETAIL)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	add_child(_view)
	_build_world()
	_picture.texture = _view.get_texture()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == _SETTLE:
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_view.process_mode = Node.PROCESS_MODE_DISABLED


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		chosen.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(MenuLook.NIGHT, 0.45))
	if is_selected:
		var low: Color = Color(MenuLook.VIOLET, 0.42)
		var high: Color = Color(MenuLook.VIOLET, 0.08)
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]), PackedColorArray([high, high, low, low]))
		for n in 3:
			draw_rect(Rect2(Vector2.ZERO, size).grow(2.0 + n * 3.0), Color(MenuLook.VIOLET, 0.20), false, 3.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color("c08cff"), false, 2.5)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(MenuLook.QUIET, 0.22), false, 1.5)


func _build_world() -> void:
	var camera: Camera3D = Camera3D.new()
	camera.fov = 24.0
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color(0.5, 0.55, 0.95)
	camera.environment.ambient_light_energy = 1.3
	_view.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 1.45, 6.5), Vector3(0.0, 1.22, 0.0))
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, -38.0, 0.0)
	sun.light_energy = 1.5
	_view.add_child(sun)
	var figure: HeroFigure = HeroFigure.new(hero)
	figure.rotation.y = 0.2
	_view.add_child(figure)
