extends ManualSkill
## One Stroke, the class skill of the Empty Sword line. The player stands
## with an empty hand at the hip for up to a second and nothing can hurt
## them. The first enemy that strikes sets it off: one cut through everything
## on that side. If nobody strikes, the cut goes where the camera looks, half
## as long. Heavy enemies and bosses take its full damage and are never
## executed.
##
## The swarm really strikes while the player stands so. See HordeStrikes.
##
## Values read from the data file: cooldown, damage, radius, time, force.

const _NAME: StringName = &"one_stroke"
const _GRACE: float = 0.3
const _MISSED_SHARE: float = 0.5
## Whoever stands this close is cut on any side.
const _TOUCHING: float = 1.0
const _CHEST: Vector3 = Vector3(0.0, 1.05, 0.0)
const _MOST_LINES: int = 10
const _RING_COLOR: Color = Color(0.78, 0.86, 1.0, 0.5)

## The way and length of the last cut. For tests.
var last_way: Vector3 = Vector3.ZERO
var last_length: float = 0.0

var _is_standing: bool = false
var _left: float = 0.0
var _horde: HordeSim
var _ring: MeshInstance3D


func is_standing() -> bool:
	return _is_standing


func _on_pressed() -> void:
	_horde = HordeSim.find(self)
	if _is_standing or _horde == null:
		return
	_is_standing = true
	_left = value("time", 1.0)
	_horde.strikes.ask(_NAME, true)
	_horde.strikes.missed.connect(_on_missed)
	_show_ring()
	SteelSparks.glint(self, player.global_position + _CHEST, 1.6, 4.0)
	Sfx.play(&"grasp", -8.0)
	start_cooldown()


func _exit_tree() -> void:
	if _is_standing:
		_stop()


func ignores_crowd() -> bool:
	return _is_standing


func blocks_jump() -> bool:
	return _is_standing


func adjust_velocity(velocity: Vector3, _on_floor: bool, _delta: float) -> Vector3:
	if _is_standing:
		return Vector3(0.0, minf(velocity.y, 0.0), 0.0)
	return velocity


func after_move(_on_floor: bool) -> void:
	if not _is_standing:
		return
	_left -= get_physics_process_delta_time()
	player.health.block_damage_for(_GRACE)
	_ring.global_position = player.global_position + Vector3.UP * 0.1
	if _left <= 0.0:
		_strike(SkillAim.get_flat_direction(player), _MISSED_SHARE)


## A blow has come and hurt nobody.
func _on_missed(foe: Foe) -> void:
	if not _is_standing or foe == null:
		return
	var way: Vector3 = RiftSpots.flat(foe.get_position() - player.global_position)
	if way.length_squared() < 0.001:
		way = player.get_facing_direction()
	_strike(way.normalized(), 1.0)


func _stop() -> void:
	_is_standing = false
	if is_instance_valid(_horde):
		_horde.strikes.ask(_NAME, false)
		_horde.strikes.missed.disconnect(_on_missed)
	if is_instance_valid(_ring):
		_ring.queue_free()


func _strike(way: Vector3, share: float) -> void:
	_stop()
	var radius: float = value("radius", 9.0) * player.stats.get_area_multiplier() * player.offense.cut_length * share
	last_way = way
	last_length = radius
	var here: Vector3 = player.global_position
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), value("force", 6.0))
	hit.cut_height = 0.62
	var level: Node = Level.of(self)
	var lines: int = 0
	for foe in LightningTargets.around(self, here, radius):
		var place: Vector3 = foe.get_position()
		var offset: Vector3 = RiftSpots.flat(place - here)
		if offset.dot(way) < 0.0 and offset.length() > _TOUCHING:
			continue
		foe.strike(hit, offset.normalized() if offset.length() > 0.05 else way)
		if lines < _MOST_LINES:
			lines += 1
			SlashFlash.along(level, place + _CHEST, offset.cross(Vector3.UP) + Vector3.UP * 0.1, 2.0)
	var side: Vector3 = way.cross(Vector3.UP)
	for step: float in [1.0, 0.72, 0.45]:
		BladeArc.spawn(level, here + _CHEST, way, side, radius * step, PI)
	SlashFlash.along(level, here + _CHEST + way * 0.8, side, radius * 1.6, 0.12)
	player.offense.report_cut(way)
	player.health.block_damage_for(_GRACE)
	GameEvents.camera_shake_requested.emit(0.5)
	HitStop.stop(0.07)
	Sfx.play(&"judgement")


## How far the stroke reaches, as a thin ring on the floor.
func _show_ring() -> void:
	var shape: TorusMesh = TorusMesh.new()
	var radius: float = value("radius", 9.0) * player.stats.get_area_multiplier() * player.offense.cut_length
	shape.inner_radius = radius - 0.05
	shape.outer_radius = radius
	shape.rings = 64
	shape.ring_segments = 4
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = _RING_COLOR
	_ring = SoulLook.show(shape, look)
	Level.of(self).add_child(_ring)
	_ring.global_position = player.global_position + Vector3.UP * 0.1
	_ring.scale = Vector3.ONE * 0.2
	_ring.create_tween().tween_property(_ring, "scale", Vector3.ONE, 0.12)
