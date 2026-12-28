class_name WorldHazard
extends Node3D
## What fills the pits of a world, and what it does to those who fall in.
##
## WATER and VOID take a share of the player's health and put them back on the
## last safe ground. LAVA burns and throws the player up, so that a quick one
## steers out by themselves. An enemy that falls in is gone.
##
## Made by WorldFloor as the node "Hazard". Enemies never walk in: NavGrid
## marks pits as water.

enum Kind { WATER, LAVA, VOID }

const GROUP: StringName = &"world_hazard"
## How each kind looks on the small map. The void is left out of it.
const _MAP_COLORS: Dictionary[Kind, Color] = {
	Kind.WATER: Color(0.27, 0.62, 0.74),
	Kind.LAVA: Color(1.0, 0.50, 0.16),
	Kind.VOID: Color(0.0, 0.0, 0.0, 0.0),
}
const _NOTE_EVERY: float = 0.25
## Ground this close to a pit is not a safe place to come back to: a player who
## still holds forward would fall again at once.
const _SAFE_MARGIN: float = 2.5
## Falling again this soon after coming back costs nothing.
const _GRACE_SECONDS: float = 2.0
## Drowned enemies that turn water fully red.
const _REDDEST: float = 120.0
const _BOUNCE: float = 14.0
## Lava puts the player back after this many bounces in a row.
const _MOST_BOUNCES: int = 3
const _LIQUID: Shader = preload("res://shaders/world_liquid.gdshader")

var kind: Kind = Kind.WATER
var shape: WorldShape
## The height of the surface. It may change while the floor runs.
var surface: float = -0.6
var harm_share: float = 0.1
var splash_color: Color = Color(0.5, 0.62, 0.66)
var material: ShaderMaterial = ShaderMaterial.new()
var drowned: int = 0

var _player: PlayerController
var _horde: HordeSim
var _dry_place: Vector3 = Vector3.INF
var _wait: float = 0.0
var _grace: float = 0.0
var _bounces: int = 0
var _node: MeshInstance3D


static func find(node: Node) -> WorldHazard:
	return node.get_tree().get_first_node_in_group(GROUP) as WorldHazard


func _init() -> void:
	material.shader = _LIQUID
	add_to_group(GROUP)


func _ready() -> void:
	if kind != Kind.VOID:
		_add_surface()
	_connect.call_deferred()


func _physics_process(delta: float) -> void:
	if _horde == null or not _horde.is_running():
		return
	if _node != null:
		_node.position.y = surface
	_drown_swarm()
	_check_player(delta)


func get_map_color() -> Color:
	return _MAP_COLORS[kind]


func _connect() -> void:
	_player = PlayerController.find(self)
	_horde = HordeSim.find(self)


func _drown_swarm() -> void:
	var agents: HordeAgents = _horde.agents
	var water: PackedByteArray = _horde.nav.water
	for index in agents.count:
		if water[agents.cells[index]] == 1 and agents.positions[index].y <= surface and agents.healths[index] > 0.0:
			_drown(index)


func _drown(index: int) -> void:
	var place: Vector3 = _horde.agents.positions[index]
	place.y = surface
	drowned += 1
	if kind == Kind.WATER:
		material.set_shader_parameter("blood", minf(drowned / _REDDEST, 1.0))
	if kind != Kind.VOID:
		DustClouds.puff(self, place, 1.0, splash_color)
	var hit: HitInfo = HitInfo.new()
	hit.damage = _horde.agents.healths[index] + _horde.agents.max_healths[index]
	hit.is_secondary = true
	hit.source = &"river"
	_horde.damage_agent(index, hit, Vector3.RIGHT)


func _check_player(delta: float) -> void:
	if _player == null:
		return
	_grace -= delta
	var place: Vector3 = _player.global_position
	if place.y < surface - 0.3 and _dry_place.is_finite():
		if kind == Kind.LAVA and _bounces < _MOST_BOUNCES:
			_bounce()
		else:
			_put_back()
		return
	_wait -= delta
	if _wait <= 0.0 and _player.is_on_floor() and _horde.nav.is_walkable_at(place):
		_wait = _NOTE_EVERY
		_bounces = 0
		if not _dry_place.is_finite() or not shape.is_pit(Vector2(place.x, place.z), _SAFE_MARGIN):
			_dry_place = place


func _bounce() -> void:
	_bounces += 1
	_hurt()
	_player.global_position.y = surface
	_player.launch(Vector3.UP * _BOUNCE)


func _put_back() -> void:
	_bounces = 0
	if _grace <= 0.0:
		_hurt()
	_grace = _GRACE_SECONDS
	_player.global_position = _dry_place + Vector3.UP * 0.2
	_player.velocity = Vector3.ZERO
	# Or a fast slide would carry them straight back in.
	_player.slide.cancel()
	_player.reset_physics_interpolation()


func _hurt() -> void:
	if kind != Kind.VOID:
		DustClouds.puff(self, _player.global_position + Vector3.UP, 1.6, splash_color)
	_player.health.take_damage(_player.health.max_health * harm_share)
	GameEvents.camera_shake_requested.emit(0.3)


## One flat sheet over every cell that touches a pit.
func _add_surface() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var last: int = WorldShape.POINTS - 1
	var count: int = 0
	for z in last:
		for x in last:
			var n: int = z * WorldShape.POINTS + x
			if shape.pits[n] + shape.pits[n + 1] + shape.pits[n + last + 1] + shape.pits[n + last + 2] == 0:
				continue
			count += 1
			var at: Vector2 = shape.get_place(n)
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				tool.add_vertex(Vector3(at.x + corner.x * WorldShape.CELL, 0.0, at.y + corner.y * WorldShape.CELL))
	if count == 0:
		return
	_node = MeshInstance3D.new()
	_node.mesh = tool.commit()
	_node.material_override = material
	_node.position.y = surface
	_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_node)
