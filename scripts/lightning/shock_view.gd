class_name ShockView
extends Node3D
## The currents that crawl over Shocked and numb enemies. Blue and fitful: Shocked,
## it burns. All over, in a blue haze: in a steady current, see Electrocution. Pale and
## all over: numb, run through it.
##
## Made by ShockRules when the first enemy is Shocked. One batch. Visual only.

const _SHADER: Shader = preload("res://shaders/shock_cage.gdshader")
const _CAPACITY: int = 260
const _FAR: float = 42.0
const _NUMB_STRENGTH: float = 0.8
const _SHOCKED_STRENGTH: float = 0.7
## In a steady current it runs around the whole body, arms and all.
const _LIT_SIZE: Vector3 = Vector3(1.65, 1.08, 1.65)

var horde: HordeSim

var _batch: MultiMesh


## The tube around a body of size 1, which the shader draws on.
static func make_cage() -> CylinderMesh:
	var cage: CylinderMesh = CylinderMesh.new()
	cage.top_radius = 0.26
	cage.bottom_radius = 0.3
	cage.height = 1.75
	cage.radial_segments = 10
	cage.rings = 1
	cage.cap_top = false
	cage.cap_bottom = false
	return cage


static func make_material() -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	return material


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_batch = PooledBatch.add_to(self, make_cage(), make_material(), _CAPACITY, false)


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye: Vector3 = camera.global_position
	var shock: ShockRules = horde.status.shock
	var agents: HordeAgents = horde.agents
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var now: int = Engine.get_physics_frames()
	# A body without its soul is numb too, but not from a current.
	var empties: OutOfBodyRule = OutOfBodyRule.find(self)
	var shown: int = 0
	for i in agents.count:
		if shown >= _CAPACITY:
			break
		var is_numb: bool = agents.numb_ends[i] > now and (empties == null or not empties.is_empty(agents.serials[i]))
		if (not is_numb and not shock.is_shocked(i)) or agents.healths[i] <= 0.0:
			continue
		var place: Vector3 = agents.previous_positions[i].lerp(agents.positions[i], fraction)
		if place.distance_squared_to(eye) > _FAR * _FAR:
			continue
		_add(shown, place, agents.yaws[i], horde.enemy_types[agents.type_ids[i]].body_scale, agents.serials[i], is_numb, shock.currents.is_slowed(agents.serials[i]))
		shown += 1
	for enemy in Hits.get_big_enemies(self):
		if shown < _CAPACITY and shock.is_boss_shocked(enemy):
			_add(shown, enemy.get_global_transform_interpolated().origin, 0.0, enemy.body_scale, enemy.get_instance_id() % 97, false, shock.currents.is_slowed(Foe.from_boss(enemy).get_key()))
			shown += 1
	_batch.visible_instance_count = shown


func _add(slot: int, place: Vector3, yaw: float, size: float, number: int, is_numb: bool, is_lit: bool) -> void:
	var strength: float = _NUMB_STRENGTH if is_numb else _SHOCKED_STRENGTH
	if is_lit:
		strength = 1.0
	var girth: Vector3 = _LIT_SIZE if is_lit else Vector3.ONE
	_batch.set_instance_transform(slot, Transform3D(Basis(Vector3.UP, yaw).scaled(girth * size), place + Vector3.UP * 0.9 * size))
	_batch.set_instance_custom_data(slot, Color(fmod(number * 0.137, 1.0), strength, float(is_numb), float(is_lit)))
