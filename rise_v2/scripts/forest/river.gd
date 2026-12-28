class_name River
extends Node3D
## The water, and what happens to those who end up in it.
##
## A swarm enemy that lands in it drowns, and the river slowly turns red.
## The player is washed back to the last dry ground they stood on and loses
## a share of their health. Enemies never walk in: NavGrid marks it as
## water.

const _STEP: float = 3.0
const _MARGIN: float = 30.0
## The player is in the water below this height.
const _PLAYER_DEPTH: float = -0.9
const _HARM_SHARE: float = 0.1
## Drowned enemies that turn the river fully red.
const _REDDEST: float = 120.0
## How often the last dry place is written down, in seconds.
const _NOTE_EVERY: float = 0.25

var drowned: int = 0

var _material: ShaderMaterial = ForestLook.get_water()
var _player: PlayerController
var _horde: HordeSim
var _dry_place: Vector3 = Vector3.INF
var _wait: float = 0.0


func _ready() -> void:
	_add_water()
	_connect.call_deferred()


func _physics_process(delta: float) -> void:
	if _horde == null or not _horde.is_running():
		return
	_drown_swarm()
	_check_player(delta)


func _connect() -> void:
	_player = PlayerController.find(self)
	_horde = HordeSim.find(self)


func _drown_swarm() -> void:
	var agents: HordeAgents = _horde.agents
	var water: PackedByteArray = _horde.nav.water
	for index in agents.count:
		if water[agents.cells[index]] == 0 or agents.positions[index].y > RiverLine.SURFACE or agents.healths[index] <= 0.0:
			continue
		_drown(index)


func _drown(index: int) -> void:
	var place: Vector3 = _horde.agents.positions[index]
	place.y = RiverLine.SURFACE
	drowned += 1
	_material.set_shader_parameter("blood", minf(drowned / _REDDEST, 1.0))
	DustClouds.puff(self, place, 1.0, Color(0.5, 0.62, 0.66))
	var hit: HitInfo = HitInfo.new()
	hit.damage = _horde.agents.healths[index] + _horde.agents.max_healths[index]
	hit.is_secondary = true
	hit.source = &"river"
	_horde.damage_agent(index, hit, Vector3.RIGHT)


func _check_player(delta: float) -> void:
	if _player == null:
		return
	if _player.global_position.y < _PLAYER_DEPTH and _dry_place.is_finite():
		_wash_back()
		return
	_wait -= delta
	if _wait <= 0.0 and _player.is_on_floor() and _horde.nav.is_walkable_at(_player.global_position):
		_wait = _NOTE_EVERY
		_dry_place = _player.global_position


func _wash_back() -> void:
	DustClouds.puff(self, _player.global_position + Vector3.UP, 1.6, Color(0.5, 0.62, 0.66))
	_player.global_position = _dry_place + Vector3.UP * 0.2
	_player.velocity = Vector3.ZERO
	# Or a fast slide would carry them straight back in.
	_player.slide.cancel()
	_player.reset_physics_interpolation()
	_player.health.take_damage(_player.health.max_health * _HARM_SHARE)
	GameEvents.camera_shake_requested.emit(0.3)


func _add_water() -> void:
	_material.set_shader_parameter("blood", 0.0)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var end: float = ForestGround.SIZE * 0.5 + _MARGIN
	var x: float = -end
	while x < end:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var at: float = x + corner.x * _STEP
			tool.set_uv(Vector2(at, corner.y))
			tool.add_vertex(Vector3(at, RiverLine.SURFACE, RiverLine.get_middle(at) + (corner.y * 2.0 - 1.0) * RiverLine.HALF_WIDTH))
		x += _STEP
	tool.set_material(_material)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = tool.commit()
	add_child(node)
