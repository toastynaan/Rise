extends ManualSkill
## Judgement Cut, the Blade class skill. Hold the button to mark a zone
## where the camera looks. Release to fill the zone with cuts. It slices
## normal enemies, hurts bosses and cuts through breakable walls.
##
## Values read from the data file: cooldown, damage, radius, range, force.

## Seconds between releasing the button and the cuts landing.
const _DELAY: float = 0.12
const _FLASH_COUNT: int = 8
const _HIT_STOP: float = 0.08
const _MARK_COLOR: Color = Color(0.75, 0.7, 1.0)

var _marker: MeshInstance3D
## Counts down from the release to the cuts landing. 0 when none is due.
var _cut_left: float = 0.0
var _cut_center: Vector3 = Vector3.ZERO


func _physics_process(delta: float) -> void:
	super(delta)
	if _cut_left <= 0.0:
		return
	_cut_left -= delta
	if _cut_left <= 0.0:
		_cut(_cut_center)


func _process(_delta: float) -> void:
	if _marker != null:
		_marker.global_position = _get_aim_point() + Vector3.UP * 0.15


func _exit_tree() -> void:
	# The marker lives in the level, so it must be removed by hand if the
	# skill is swapped out while the button is held.
	if _marker != null:
		_marker.queue_free()


func _on_pressed() -> void:
	if _marker == null:
		_add_marker()


func _on_released() -> void:
	if _marker == null:
		return
	_cut_center = _marker.global_position
	_cut_left = _DELAY
	_marker.queue_free()
	_marker = null
	start_cooldown()


func _cut(center: Vector3) -> void:
	var radius: float = _get_radius()
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), 4.0)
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


func _get_aim_point() -> Vector3:
	return SkillAim.get_ground_point(player, value("range", 18.0))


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
