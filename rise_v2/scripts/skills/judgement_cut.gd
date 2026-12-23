extends ManualSkill
## Judgement Cut, the Blade class skill. Hold the button to mark a zone
## where the camera looks. Release to fill the zone with cuts. It slices
## normal enemies, hurts bosses and cuts through breakable walls.
##
## Values read from the data file: cooldown, damage, radius, range, force.
##
## With the "verdict" trait it also cuts every Maimed enemy in view, inside
## the zone or not.

## Seconds between releasing the button and the cuts landing.
const _DELAY: float = 0.12
const _FLASH_COUNT: int = 14
## How many of its cuts hang in the air with Searing Edge.
const _LINES_LEFT: int = 5
const _VERDICT_RANGE: float = 40.0
const _VERDICT_FLASHES: int = 30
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
	if player.traits.has(&"verdict"):
		_cut_maimed_in_view(center, radius, hit)
	Hits.circle(self, center, radius, hit)
	Destruction.blast(get_tree(), center, radius, value("force", 20.0))
	for n in _FLASH_COUNT:
		var spot: Vector2 = Vector2.from_angle(randf() * TAU) * randf() * radius * 0.7
		SlashFlash.spawn(Level.of(self), center + Vector3(spot.x, randf_range(0.5, 1.7), spot.y), radius * randf_range(1.2, 1.8))
	for n in _LINES_LEFT:
		var arm: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, PI * (n + randf() * 0.6) / _LINES_LEFT) * radius
		SearingEdgeRule.leave(self, center - arm + Vector3.UP, center + arm + Vector3.UP, hit)
	SteelSparks.glint(self, center + Vector3.UP * 1.6, 4.0, radius * 2.0)
	GameEvents.camera_shake_requested.emit(0.6)
	Sfx.play(&"judgement")
	HitStop.stop(_HIT_STOP)


## Cuts the Maimed enemies the camera sees that the zone does not reach.
## For a boss, open armor counts as Maimed.
func _cut_maimed_in_view(center: Vector3, radius: float, hit: HitInfo) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var horde: HordeSim = HordeSim.find(self)
	if camera == null or horde == null:
		return
	var flashes: int = 0
	var level: Node = Level.of(self)
	for index in horde.query_circle(player.global_position, _VERDICT_RANGE):
		var place: Vector3 = horde.get_agent_position(index)
		var is_maimed: bool = horde.bodies.has(index, HordeBodies.Flag.MAIMED) or horde.agents.openings[index] != 0
		if not is_maimed or not _is_seen(camera, horde, place, center, radius):
			continue
		if flashes < _VERDICT_FLASHES:
			flashes += 1
			SlashFlash.spawn(level, place + Vector3.UP * 0.9, 2.6)
		horde.damage_agent(index, hit, (place - player.global_position).slide(Vector3.UP).normalized())
	for boss in Hits.get_big_enemies(self):
		if boss.openings != 0 and _is_seen(camera, horde, boss.global_position, center, radius + boss.radius):
			SlashFlash.spawn(level, boss.global_position + Vector3.UP * 1.4, 4.0)
			boss.take_hit(hit, (boss.global_position - player.global_position).slide(Vector3.UP).normalized())


func _is_seen(camera: Camera3D, horde: HordeSim, place: Vector3, center: Vector3, radius: float) -> bool:
	if Vector2(place.x - center.x, place.z - center.z).length() <= radius:
		return false
	return camera.is_position_in_frustum(place + Vector3.UP) and horde.nav.has_clear_line(player.global_position, place)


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
