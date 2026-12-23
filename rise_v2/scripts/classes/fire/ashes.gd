extends TraitRule
## Ashes, a Fire passive. An enemy that dies Burning leaves a heap of ash.
## A player who walks through it attacks faster for a moment. Made by
## FireRules.

const HASTE: float = 0.3
const HASTE_TIME: float = 3.0
const _BETTER_HASTE: float = 0.5
const _BETTER_HASTE_TIME: float = 5.0
const _MAX_HEAPS: int = 40
const _HEAP_TIME: float = 12.0
const _REACH: float = 1.5
const _HEAP_SIZE: float = 0.4

## Each heap: [place, seconds left, seed].
var _heaps: Array[Array] = []
var _haste_left: float = 0.0
var _view: MultiMeshInstance3D
var _embers: GPUParticles3D


func get_heap_count() -> int:
	return _heaps.size()


func _on_horde_ready() -> void:
	horde.agent_killed.connect(_on_agent_killed)
	_view = _make_view()
	add_child(_view)
	_embers = GPUParticles3D.new()
	_embers.process_material = FireLook.make_spark_process(0.5, 2.6, 50.0)
	_embers.draw_pass_1 = FireLook.make_spark_mesh(0.05)
	_embers.amount = 18
	_embers.lifetime = 0.8
	_embers.emitting = false
	add_child(_embers)


func _end() -> void:
	player.stats.set_haste(&"ashes", 0.0)


func _on_agent_killed(death: DeathInfo) -> void:
	if death.statuses & Status.flag(Status.Kind.BURNING) == 0 or not horde.nav.is_walkable_at(death.position):
		return
	if _heaps.size() >= _MAX_HEAPS:
		_heaps.remove_at(0)
	var place: Vector3 = death.position
	place.y = horde.nav.height_at(place)
	_heaps.append([place, _HEAP_TIME, randf()])


func _step(delta: float) -> void:
	var feet: Vector3 = player.global_position
	for n in range(_heaps.size() - 1, -1, -1):
		_heaps[n][1] -= delta
		var place: Vector3 = _heaps[n][0]
		if place.distance_to(feet) <= _REACH:
			DustClouds.puff(self, place + Vector3.UP * 0.3, 0.7, Color(0.36, 0.34, 0.33))
			_heaps.remove_at(n)
			_haste_left = grade(HASTE_TIME, _BETTER_HASTE_TIME)
		elif _heaps[n][1] <= 0.0:
			_heaps.remove_at(n)
	_haste_left = maxf(_haste_left - delta, 0.0)
	player.stats.set_haste(&"ashes", grade(HASTE, _BETTER_HASTE) if _haste_left > 0.0 else 0.0)
	_embers.global_position = feet + Vector3.UP * 0.5
	_embers.emitting = _haste_left > 0.0
	_show_heaps()


func _show_heaps() -> void:
	for n in _heaps.size():
		var size: float = _HEAP_SIZE * (0.8 + 0.4 * float(_heaps[n][2])) * clampf(_heaps[n][1], 0.0, 1.0)
		var turned: Basis = Basis(Vector3.UP, float(_heaps[n][2]) * TAU).scaled(Vector3(size, size * 0.3, size))
		_view.multimesh.set_instance_transform(n, Transform3D(turned, _heaps[n][0]))
	_view.multimesh.visible_instance_count = _heaps.size()


## Low grey mounds.
func _make_view() -> MultiMeshInstance3D:
	var mound: SphereMesh = SphereMesh.new()
	mound.radius = 1.0
	mound.height = 2.0
	mound.radial_segments = 9
	mound.rings = 5
	var ash: StandardMaterial3D = StandardMaterial3D.new()
	ash.albedo_color = Color(0.17, 0.165, 0.165)
	ash.roughness = 1.0
	mound.material = ash
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	view.multimesh = MultiMesh.new()
	view.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	view.multimesh.mesh = mound
	view.multimesh.instance_count = _MAX_HEAPS
	view.multimesh.visible_instance_count = 0
	view.multimesh.custom_aabb = AABB(Vector3(-500.0, -50.0, -500.0), Vector3(1000.0, 100.0, 1000.0))
	return view
