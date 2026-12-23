class_name SinkHole
extends Node3D
## The Great Grave: the floor sinks six metres wide under the crowd.
## Normal enemies are swallowed. Heavy ones are stuck to the waist for two
## seconds. Heavy enemies and bosses only take damage.
##
## Made in code with SinkHole.spawn(). It frees itself when done.

const _RADIUS: float = 3.0
const _OPEN_TIME: float = 0.35
const _STAY_TIME: float = 2.6
const _CLOSE_TIME: float = 0.5
const _LOOK_TICKS: int = 6
## Swallowed enemies sink this deep, and are gone after this long.
const _DEPTH: float = 2.8
const _SWALLOW_TIME: float = 0.55
const _WAIST: float = 0.85
const _STUCK_TIME: float = 2.0

var _army: ArmySim
var _hit: HitInfo
var _age: float = 0.0
var _tick: int = 0
var _hole: MultiMesh


static func spawn(army: ArmySim, place: Vector3, hit: HitInfo) -> void:
	var hole: SinkHole = SinkHole.new()
	hole._army = army
	hole._hit = hit
	place.y = army.horde.nav.height_at(place)
	Level.of(army).add_child(hole)
	hole.global_position = place
	hole._open()


func _open() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = Vector2.ONE * _RADIUS * 2.5
	var pit: ShaderMaterial = ShaderMaterial.new()
	pit.shader = preload("res://shaders/pit.gdshader")
	pit.set_shader_parameter("is_round", true)
	pit.set_shader_parameter("half_size", Vector2(_RADIUS, _RADIUS))
	pit.set_shader_parameter("depth", 3.2)
	_hole = PooledBatch.add_to(self, sheet, pit, 1, false)
	_hole.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3.UP * 0.07))
	_hole.set_instance_color(0, Color(0.5, 0.18, 0.95).srgb_to_linear())
	_hole.visible_instance_count = 1
	_show_openness(0.0)
	var place: Vector3 = global_position
	Hits.circle(_army, place, _RADIUS, _hit)
	_army.bones.dirt(place, 40, 7.0, _RADIUS)
	_army.sprouts.hands(place, _RADIUS * 1.1, 16, _STAY_TIME * 0.8, 1.2)
	GraveFlash.spawn(Level.of(_army), place, _RADIUS * 1.6, 1.4)
	GameEvents.camera_shake_requested.emit(0.8)
	Sfx.play(&"breach", -6.0)


func _physics_process(delta: float) -> void:
	_age += delta
	_tick += 1
	var openness: float = ease(clampf(_age / _OPEN_TIME, 0.0, 1.0), 0.4)
	if _age > _STAY_TIME:
		openness = 1.0 - (_age - _STAY_TIME) / _CLOSE_TIME
	_show_openness(maxf(openness, 0.0))
	if _tick % _LOOK_TICKS == 1:
		_swallow()
	if _age >= _STAY_TIME + _CLOSE_TIME:
		queue_free()


func _show_openness(openness: float) -> void:
	_hole.set_instance_custom_data(0, Color(openness, 0.0, 0.0, 0.0))


## Pulls down whoever stands on the hole, and ends those who are deep.
func _swallow() -> void:
	var horde: HordeSim = _army.horde
	var agents: HordeAgents = horde.agents
	for index in horde.query_circle(global_position, _RADIUS):
		var depth: float = global_position.y - agents.positions[index].y
		if horde.is_agent_heavy(index):
			if _age < 0.5 and depth < 0.1:
				horde.bodies.hang(index, -_WAIST * _get_size(index), _STUCK_TIME)
				agents.spins[index] = 0.0
		elif depth > _DEPTH * 0.8:
			var gone: HitInfo = HitInfo.new()
			gone.damage = agents.max_healths[index] * 100.0
			gone.vanishes = true
			gone.is_secondary = true
			gone.source = _hit.source
			horde.damage_agent(index, gone, Vector3.ZERO)
		elif depth < 0.1 and _age < _STAY_TIME - _SWALLOW_TIME:
			horde.bodies.hang(index, -_DEPTH, _STAY_TIME)
			agents.spins[index] = randf_range(-0.6, 0.6)


func _get_size(index: int) -> float:
	return _army.horde.enemy_types[_army.horde.agents.type_ids[index]].body_scale
