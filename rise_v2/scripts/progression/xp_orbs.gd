class_name XpOrbs
extends MultiMeshInstance3D
## Every experience orb on the floor, drawn in one batch.
##
## Add to a level as a MultiMeshInstance3D named "XpOrbs". In group
## "xp_orbs". It finds the horde and the player by itself.
##
## Each kill drops an orb. An orb lies still until the player comes within
## `pickup_radius`, then flies to them and adds its value to Experience.
## An orb left lying for `drift_after` seconds starts to drift to the
## player, slower than they run. Ranged builds kill far away, and without
## the drift most of their experience stayed out of reach.
## When `max_orbs` is reached, a new orb's value is added to an old one,
## so no experience is ever lost.

const GROUP: String = "xp_orbs"

@export var max_orbs: int = 500
@export var pickup_radius: float = 3.0
## How fast a pulled orb flies, in m/s.
@export var fly_speed: float = 20.0
## Seconds an orb lies still before it starts to drift to the player.
@export var drift_after: float = 5.0
## How fast a drifting orb moves, in m/s. Keep it under the run speed.
@export var drift_speed: float = 4.0
@export var color: Color = Color(0.35, 0.9, 0.8)

var _count: int = 0
var _positions: PackedVector3Array = PackedVector3Array()
var _values: PackedInt32Array = PackedInt32Array()
var _pulled: PackedByteArray = PackedByteArray()
var _ages: PackedFloat32Array = PackedFloat32Array()
var _player: PlayerController


func _ready() -> void:
	add_to_group(GROUP)
	_positions.resize(max_orbs)
	_values.resize(max_orbs)
	_pulled.resize(max_orbs)
	_ages.resize(max_orbs)
	_build_mesh()
	_connect.call_deferred()


func get_count() -> int:
	return _count


## The experience lying on the floor, not yet picked up.
func get_held_xp() -> int:
	var total: int = 0
	for index in _count:
		total += _values[index]
	return total


## Drops an orb worth `value` experience.
func add(position: Vector3, value: int) -> void:
	if _count >= max_orbs:
		_values[randi() % _count] += value
		return
	_positions[_count] = position + Vector3.UP * 0.4
	_values[_count] = value
	_pulled[_count] = 0
	_ages[_count] = 0.0
	_count += 1


## Drops `value` experience as a scatter of several orbs.
func add_burst(position: Vector3, value: int, pieces: int) -> void:
	var each: int = maxi(value / pieces, 1)
	# The first orb carries what the division leaves over.
	var spare: int = maxi(value - each * pieces, 0)
	for n in pieces:
		var offset: Vector3 = Vector3(randf_range(-1.5, 1.5), 0.0, randf_range(-1.5, 1.5))
		add(position + offset, each + spare)
		spare = 0


## Orbs within `radius` of one place fly out of another, to the player. For
## portals.
func send(from: Vector3, radius: float, to: Vector3) -> void:
	for index in _count:
		if _pulled[index] == 0 and _positions[index].distance_squared_to(from) <= radius * radius:
			_positions[index] = to + Vector3.UP
			_pulled[index] = 1


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	var target: Vector3 = _player.global_position + Vector3.UP * 0.9
	var reach_squared: float = pickup_radius * pickup_radius
	var step: float = fly_speed * delta
	var drift_step: float = drift_speed * delta
	var gained: int = 0
	var index: int = 0
	while index < _count:
		var offset: Vector3 = target - _positions[index]
		if _pulled[index] == 0 and offset.length_squared() <= reach_squared:
			_pulled[index] = 1
		if _pulled[index] == 1:
			if offset.length() <= step + 0.4:
				gained += _values[index]
				_remove(index)
				continue
			_positions[index] += offset.normalized() * step
		else:
			_ages[index] += delta
			if _ages[index] >= drift_after:
				_positions[index] += offset.normalized() * drift_step
		index += 1
	if gained > 0:
		_player.experience.add(gained)
		Sfx.play(&"pickup", -10.0)


func _process(_delta: float) -> void:
	multimesh.visible_instance_count = _count
	for index in _count:
		multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, _positions[index]))


## Moves the last orb into the gap, so the list stays packed.
func _remove(index: int) -> void:
	_count -= 1
	_positions[index] = _positions[_count]
	_values[index] = _values[_count]
	_pulled[index] = _pulled[_count]
	_ages[index] = _ages[_count]


func _connect() -> void:
	_player = PlayerController.find(self)
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		horde.agent_killed.connect(_on_agent_killed)


func _on_agent_killed(death: DeathInfo) -> void:
	add(death.position, death.xp_value)


func _build_mesh() -> void:
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.1
	sphere.height = 0.2
	sphere.radial_segments = 8
	sphere.rings = 4
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	sphere.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = sphere
	multimesh.instance_count = max_orbs
	multimesh.visible_instance_count = 0
	# The orbs can be anywhere on the floor, so never cull the batch.
	custom_aabb = AABB(Vector3(-100.0, -10.0, -100.0), Vector3(200.0, 40.0, 200.0))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
