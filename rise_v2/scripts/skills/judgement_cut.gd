extends ManualSkill
## Judgement Cut, the Blade class skill. Hold the button to mark a zone
## where the camera looks. Release to fill the zone with cuts. It slices
## normal enemies, hurts bosses and cuts through breakable walls.
##
## Values read from the data file: cooldown, damage, radius, range, force.

const _WORLD_MASK: int = 1
## Seconds between releasing the button and the cuts landing.
const _DELAY: float = 0.12
const _FLASH_COUNT: int = 8
const _HIT_STOP: float = 0.08
const _MARK_COLOR: Color = Color(0.75, 0.7, 1.0)

var _marker: MeshInstance3D


func _process(_delta: float) -> void:
	if _marker != null:
		_marker.global_position = _get_aim_point() + Vector3.UP * 0.15


func _on_pressed() -> void:
	if _marker == null:
		_add_marker()


func _on_released() -> void:
	if _marker == null:
		return
	var center: Vector3 = _marker.global_position
	_marker.queue_free()
	_marker = null
	start_cooldown()
	_cut(center)


func _cut(center: Vector3) -> void:
	await get_tree().create_timer(_DELAY, false).timeout
	var radius: float = _get_radius()
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.CUT, value("damage"), 4.0)
	Hits.circle(self, center, radius, hit)
	Destruction.blast(get_tree(), center, radius, value("force", 20.0))
	for n in _FLASH_COUNT:
		var spot: Vector2 = Vector2.from_angle(randf() * TAU) * randf() * radius * 0.7
		SlashFlash.spawn(Level.of(self), center + Vector3(spot.x, 1.0, spot.y), radius * 1.3)
	GameEvents.camera_shake_requested.emit(0.6)
	Sfx.play(&"judgement")
	HitStop.stop(_HIT_STOP)


func _get_radius() -> float:
	return value("radius", 5.0) * player.stats.get_area_multiplier()


## The point on the ground the camera is looking at, kept within range of
## the player.
func _get_aim_point() -> Vector3:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var origin: Vector3 = player.global_position
	if camera == null:
		return origin
	var from: Vector3 = camera.global_position
	var forward: Vector3 = -camera.global_basis.z
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + forward * 60.0, _WORLD_MASK)
	var result: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(query)
	var point: Vector3 = from + forward * 20.0
	if not result.is_empty():
		point = result["position"]

	var flat: Vector3 = point - origin
	flat.y = 0.0
	flat = flat.limit_length(value("range", 18.0))
	point = origin + flat
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		point.y = horde.nav.height_at(point)
	return point


func _add_marker() -> void:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.94
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 5
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = _MARK_COLOR
	torus.material = material
	_marker = MeshInstance3D.new()
	_marker.mesh = torus
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var radius: float = _get_radius()
	_marker.scale = Vector3(radius, 0.5, radius)
	Level.of(self).add_child(_marker)
