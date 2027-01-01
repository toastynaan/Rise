class_name HudMapGround
extends Node2D
## The part of the small map that turns: the ground, and a dot for every enemy,
## or a diamond for a big one.
##
## Made by HudMap. One unit here is one meter of the floor, x for x and y for
## z. HudMap moves, turns and scales the whole node, so the dots need a new
## drawing only a few times a second.

const _SHADER: Shader = preload("res://shaders/hud_map.gdshader")
const _DRAWS_PER_SECOND: float = 10.0
## Enemies this close together, in meters, share one dot.
const _SPACING: float = 2.4
const _DOT: float = 2.2
const _BIG_DOT: float = 5.0

var _horde: HordeSim
var _wait: float = 0.0
var _terrain: Sprite2D = Sprite2D.new()
var _material: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	_material.shader = _SHADER
	_terrain.material = _material
	_terrain.centered = false
	_terrain.show_behind_parent = true
	add_child(_terrain)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 1.0 / _DRAWS_PER_SECOND
		queue_redraw()


func show_floor(horde: HordeSim) -> void:
	_horde = horde
	if _horde == null:
		return
	_horde.nav.changed.connect(_read_terrain)
	if _horde.nav.is_built:
		_read_terrain()


func _draw() -> void:
	if _horde == null:
		return
	var pixel: float = 1.0 / maxf(transform.get_scale().x, 0.01)
	var taken: Dictionary[Vector2i, bool] = {}
	for index in _horde.agents.count:
		var place: Vector3 = _horde.agents.positions[index]
		var spot: Vector2i = Vector2i(roundi(place.x / _SPACING), roundi(place.z / _SPACING))
		if not taken.has(spot):
			taken[spot] = true
			draw_circle(Vector2(place.x, place.z), _DOT * pixel, UiKit.DANGER)
	for node in get_tree().get_nodes_in_group(BigEnemy.GROUP):
		var enemy: BigEnemy = node as BigEnemy
		if not enemy.health.is_dead():
			var middle: Vector2 = Vector2(enemy.global_position.x, enemy.global_position.z)
			draw_colored_polygon(UiKit.diamond(middle, (_BIG_DOT + 2.5) * pixel), UiKit.INK)
			draw_colored_polygon(UiKit.diamond(middle, _BIG_DOT * pixel), UiKit.DANGER)


## Hands the NavGrid's own bytes to the shader. Runs again when a wall breaks.
func _read_terrain() -> void:
	var nav: NavGrid = _horde.nav
	var open: Image = Image.create_from_data(nav.width, nav.depth, false, Image.FORMAT_R8, nav.walkable)
	var water: Image = Image.create_from_data(nav.width, nav.depth, false, Image.FORMAT_R8, nav.water)
	var texture: ImageTexture = ImageTexture.create_from_image(open)
	_terrain.texture = texture
	_terrain.position = Vector2(nav.origin.x, nav.origin.z)
	_terrain.scale = Vector2.ONE * nav.cell_size
	_material.set_shader_parameter("walkable", texture)
	_material.set_shader_parameter("water", ImageTexture.create_from_image(water))
	var heights: Image = Image.create_from_data(nav.width, nav.depth, false, Image.FORMAT_RF, nav.heights.to_byte_array())
	_material.set_shader_parameter("heights", ImageTexture.create_from_image(heights))
	_material.set_shader_parameter("water_below", nav.origin.y + nav.min_walkable_height)
	var hazard: WorldHazard = WorldHazard.find(self)
	if hazard != null:
		_material.set_shader_parameter("water_color", hazard.get_map_color())
