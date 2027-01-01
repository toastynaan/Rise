class_name RiderCharge
extends Node3D
## One charge of the Pale Rider. Set the values, add it to the level and
## call launch(). It rides straight at its enemy, stops short of it, and
## keeps the lane behind it clear for a while. Frees itself.

const _SPEED: float = 19.0
## It appears this far ahead of the player, or it would hide them.
const _AHEAD: float = 2.0
const _STOP_SHORT: float = 1.4
const _SADDLE: float = 0.62
const _FADE: float = 0.35
const _CLEAR_TICKS: int = 3
const _CLEAR_SPEED: float = 5.0
const _LANE_HEIGHT: float = 0.06

static var _soft_edges: GradientTexture2D

var hit: HitInfo
var half_width: float = 1.2
var lane_time: float = 1.5
## Keys of enemies it does not touch.
var spared: Dictionary = {}

var _foe: Foe
var _way: Vector3 = Vector3.FORWARD
var _from: Vector3
var _at: Vector3
var _before: Vector3
var _age: float = 0.0
## Seconds since it arrived, or -1.
var _arrived: float = -1.0
var _struck: Dictionary = {}
var _horde: HordeSim
var _horses: BoneHorses
var _look: ShaderMaterial
var _rider: Node3D
var _lane: MeshInstance3D


func get_way() -> Vector3:
	return _way


func launch(from: Vector3, foe: Foe) -> void:
	_horde = HordeSim.find(self)
	_foe = foe
	_from = from
	var gap: Vector3 = RiftSpots.flat(foe.get_position() - from)
	if gap.length() > 0.1:
		_way = gap.normalized()
	_at = from
	if gap.length() > _AHEAD + _STOP_SHORT and _horde.nav.is_walkable_at(from + _way * _AHEAD):
		_at = from + _way * _AHEAD
	_before = _at
	_struck = spared.duplicate()
	_build()
	SoulFx.flash(self, _at, 5.0)


func _physics_process(delta: float) -> void:
	_age += delta
	_before = _at
	if _arrived < 0.0:
		_ride(delta)
	else:
		_arrived += delta
	if Engine.get_physics_frames() % _CLEAR_TICKS == 0:
		_keep_clear()
	if _arrived > lane_time:
		queue_free()


func _ride(delta: float) -> void:
	var gap: Vector3 = RiftSpots.flat(_foe.get_position() - _at)
	if gap.length() > 1.0:
		_way = gap.normalized()
	var step: float = minf(_SPEED * delta, maxf(gap.length() - _STOP_SHORT, 0.0))
	var next: Vector3 = _at + _way * step
	if not _horde.nav.is_walkable_at(next) or step < 0.02:
		_arrive()
		return
	next.y = _horde.nav.height_at(next)
	_at = next
	for foe in LightningTargets.along(self, _before - _way * 0.5, _at + _way * 1.2, half_width, _struck):
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - _at)
		var side: Vector3 = _get_side(offset)
		foe.strike(hit, (side + _way * 0.45).normalized())


func _arrive() -> void:
	_arrived = 0.0
	SearingEdgeRule.leave(self, _from + Vector3.UP, _at + Vector3.UP, hit)
	SoulFx.ring(self, _at, 2.2)


## Pushes those who step into the lane back out of it.
func _keep_clear() -> void:
	var agents: HordeAgents = _horde.agents
	for index in _horde.query_circle((_from + _at) * 0.5, _from.distance_to(_at) * 0.5 + half_width):
		if spared.has(agents.serials[index]) or _horde.is_agent_heavy(index) or agents.body_flags[index] & HordeSteering.IN_AIR:
			continue
		if Hits.distance_to_line(agents.positions[index], _from, _at) > half_width:
			continue
		var side: Vector3 = _get_side(agents.positions[index] - _from)
		agents.knock_x[index] = side.x * _CLEAR_SPEED
		agents.knock_z[index] = side.z * _CLEAR_SPEED


func _get_side(offset: Vector3) -> Vector3:
	var side: Vector3 = _way.cross(Vector3.UP)
	return side if offset.dot(side) >= 0.0 else -side


func _build() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_look = SoulLook.ghost_material(true)
	_look.set_shader_parameter("body", 0.3)
	_look.set_shader_parameter("fray", Vector2(-3.0, -2.0))
	_horses = BoneHorses.new()
	_horses.look = _look
	add_child(_horses)
	_rider = Node3D.new()
	add_child(_rider)
	_rider.add_child(SoulLook.show(MannequinMesh.build(MannequinSpec.UPPER_PARTS), _look))
	var blade: MultiMesh = PooledBatch.add_to(_rider, GhostSteel.scythe(), GhostSteel.material(), 1, false)
	blade.visible_instance_count = 1
	blade.set_instance_transform(0, Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.5), Vector3(-0.55, 1.15, -0.5)).scaled_local(Vector3.ONE * 1.35))
	blade.set_instance_color(0, SoulLook.TINT)
	blade.set_instance_custom_data(0, Color(1.0, 0.0, 0.0, 0.0))
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_texture = _get_soft_edges()
	glow.albedo_color = Color(SoulLook.DEEP, 0.3)
	_lane = SoulLook.show(plane, glow)
	_lane.visible = false
	add_child(_lane)


func _process(_delta: float) -> void:
	if _horses == null:
		return
	var place: Vector3 = _before.lerp(_at, Engine.get_physics_interpolation_fraction())
	var strength: float = minf(_age / 0.12, 1.0)
	if _arrived >= 0.0:
		strength = maxf(1.0 - _arrived / _FADE, 0.0)
	_look.set_shader_parameter("single_strength", strength)
	var yaw: float = atan2(-_way.x, -_way.z)
	_horses.clear()
	if strength > 0.0:
		_horses.add(place, yaw, _age * 19.0, 1.05)
	_horses.show_all()
	_rider.visible = strength > 0.3
	_rider.global_position = place + Vector3.UP * (_SADDLE + 0.12 * absf(sin(_age * 9.5)))
	_rider.rotation = Vector3(-0.2, yaw, 0.0)
	var length: float = RiftSpots.flat_distance(_from, place)
	_lane.visible = length > 0.5
	if _lane.visible:
		var left: float = 1.0 if _arrived < 0.0 else clampf((lane_time - _arrived) / 0.5, 0.0, 1.0)
		_lane.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(half_width * 1.6 * left + 0.01, 1.0, length)), (_from + place) * 0.5 + Vector3.UP * _LANE_HEIGHT)


## Bright in the middle of the lane and clear at both sides.
static func _get_soft_edges() -> GradientTexture2D:
	if _soft_edges == null:
		var across: Gradient = Gradient.new()
		across.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
		across.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color.WHITE, Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
		_soft_edges = GradientTexture2D.new()
		_soft_edges.gradient = across
		_soft_edges.width = 64
		_soft_edges.height = 4
	return _soft_edges
