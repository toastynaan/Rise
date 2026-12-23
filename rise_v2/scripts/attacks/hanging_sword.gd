class_name HangingSword
extends Node3D
## The Heaven Sword: a sword as long as a house, held over the player by
## nobody. A jump raises it. When the player lands it falls edge first along
## the floor in front of them, parts the crowd and breaks marked walls. If
## the player never jumps, it falls once when its time is up.
##
## Made in code by heaven_sword.gd: set the values below, then add it to the
## level. It frees itself.

enum State { HANGING, RAISED, FALLING, STUCK, LEAVING }

## Upward speed that counts as a jump, in m/s.
const _JUMP_SPEED: float = 3.0
const _FALL_TIME: float = 0.11
const _STUCK_TIME: float = 0.32
const _LEAVE_TIME: float = 0.35
const _HANG_HEIGHT: float = 4.3
const _RAISED_HEIGHT: float = 3.6
## How far the point is tilted up, in radians.
const _HANG_TILT: float = 0.12
const _RAISED_TILT: float = 0.85
## While it hangs it lies across the view, turned this far aside and with
## its flat toward the floor. It turns onto its edge as it falls.
const _HANG_TURN: float = 0.75
const _RAISED_TURN: float = 0.2
const _STEEL: Color = Color(0.46, 0.48, 0.55)
const _GOLD: Color = Color(1.0, 0.68, 0.3)
const _FOLLOW: float = 7.0
## The pommel lands this far in front of the player.
const _GAP: float = 0.7
## The mesh is 1.25 m long with its pommel at +0.4. See SwordMesh.
const _MESH_LENGTH: float = 1.25
const _MESH_POMMEL: float = 0.4
const _WALL_STEP: float = 2.0
const _WALL_REACH: float = 1.6
const _DUST: Color = Color(0.5, 0.47, 0.42)
const _FALL_SHAKE: float = 0.55
## The glowing scar it leaves in the floor.
const _SCAR_WIDTH: float = 0.2
const _SCAR_TIME: float = 1.1

var player: PlayerController
var length: float = 10.0
var half_width: float = 1.2
var falls_left: int = 4
var time_left: float = 8.0
var wall_force: float = 24.0
## Makes a finished HitInfo for one fall.
var make_cut: Callable
## Falls so far.
var fall_count: int = 0

var _state: State = State.HANGING
var _state_time: float = 0.0
var _direction: Vector3 = Vector3.FORWARD
var _from: Transform3D
var _sword: MeshInstance3D
## A thin line on the floor where it is going to fall.
var _mark: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_direction = player.get_facing_direction()
	_sword = SwordMesh.make_steel()
	var steel: StandardMaterial3D = StandardMaterial3D.new()
	steel.albedo_color = _STEEL
	steel.metallic = 0.2
	steel.roughness = 0.5
	steel.emission_enabled = true
	steel.emission = _GOLD
	steel.emission_energy_multiplier = 0.22
	_sword.material_override = steel
	var size: float = length / _MESH_LENGTH
	_sword.position.z = -_MESH_POMMEL * size
	add_child(_sword)
	_sword.scale = Vector3.ONE * 0.05
	create_tween().tween_property(_sword, "scale", Vector3.ONE * size, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_mark = ForceLook.make_visual(SlashFlash.get_line_mesh(), ForceLook.glow(0.5))
	_mark.top_level = true
	add_child(_mark)
	global_transform = _get_pose(_HANG_HEIGHT + 3.0, _HANG_TILT, _HANG_TURN)
	SteelSparks.glint(self, global_position, 1.5, 9.0)
	Sfx.play(&"well", -4.0)


func _physics_process(delta: float) -> void:
	time_left -= delta
	_state_time += delta
	match _state:
		State.HANGING:
			_glide(_HANG_HEIGHT, _HANG_TILT, _HANG_TURN, delta)
			if not player.is_on_floor() and player.velocity.y > _JUMP_SPEED and falls_left > 0:
				_enter(State.RAISED)
			elif time_left <= 0.0:
				if fall_count == 0:
					_start_fall()
				else:
					_enter(State.LEAVING)
		State.RAISED:
			_glide(_RAISED_HEIGHT, _RAISED_TILT, _RAISED_TURN, delta * 1.8)
			if player.is_on_floor():
				_start_fall()
		State.FALLING:
			var share: float = minf(_state_time / _FALL_TIME, 1.0)
			global_transform = _from.interpolate_with(_get_floor_pose(), share * share)
			if share >= 1.0:
				_land()
		State.STUCK:
			if _state_time >= _STUCK_TIME:
				_enter(State.LEAVING if time_left <= 0.0 or falls_left <= 0 else State.HANGING)
		State.LEAVING:
			_sword.scale = _sword.scale.lerp(Vector3(0.02, 0.02, _sword.scale.z), minf(12.0 * delta, 1.0))
			global_position += Vector3.UP * 4.0 * delta
			if _state_time >= _LEAVE_TIME:
				queue_free()
	_show_mark()


func _enter(state: State) -> void:
	_state = state
	_state_time = 0.0


func _glide(height: float, tilt: float, turn: float, delta: float) -> void:
	_direction = player.get_facing_direction()
	global_transform = global_transform.interpolate_with(_get_pose(height, tilt, turn), 1.0 - exp(-_FOLLOW * delta))


func _start_fall() -> void:
	_direction = player.get_facing_direction()
	_from = global_transform
	falls_left -= 1
	fall_count += 1
	_enter(State.FALLING)
	player.offense.report_cut(_direction)
	Sfx.play(&"slash")


func _land() -> void:
	_enter(State.STUCK)
	var start: Vector3 = _get_floor_pose().origin
	var end: Vector3 = start + _direction * length
	_cut(start, end)
	SearingEdgeRule.leave(self, start + Vector3.UP, end + Vector3.UP, make_cut.call())
	var walls: int = 0
	for n in ceili(length / _WALL_STEP) + 1:
		var place: Vector3 = start + _direction * minf(n * _WALL_STEP, length)
		walls += Destruction.blast(get_tree(), place, _WALL_REACH, wall_force)
		if n % 2 == 1:
			DustClouds.puff(self, place + Vector3.UP * 0.2, 1.1, _DUST)
			SteelSparks.fire(self, place + Vector3.UP * 0.2, Vector3.UP)
	SlashFlash.along(Level.of(self), (start + end) * 0.5 + Vector3.UP * 0.12, _direction, length * 1.1, 0.22)
	BladeArc.spawn(Level.of(self), start, _direction, Vector3.UP, length, 1.8)
	_leave_scar(start, end)
	SteelSparks.glint(self, (start + end) * 0.5 + Vector3.UP * 2.0, 3.5, 11.0)
	GameEvents.camera_shake_requested.emit(_FALL_SHAKE)
	Sfx.play(&"judgement", -3.0)
	Sfx.play(&"blast", -8.0)


func _leave_scar(start: Vector3, end: Vector3) -> void:
	var scar: MeshInstance3D = ForceLook.make_visual(SlashFlash.get_line_mesh(), ForceLook.glow(0.5))
	Level.of(self).add_child(scar)
	scar.global_transform = Transform3D(Basis.looking_at(_direction).scaled_local(Vector3(_SCAR_WIDTH, 0.03, length * 1.05)), (start + end) * 0.5 - Vector3.UP * 0.08)
	var tween: Tween = scar.create_tween()
	tween.tween_property(scar.material_override, "albedo_color:a", 0.0, _SCAR_TIME)
	tween.tween_callback(scar.queue_free)


## Cuts everyone along the edge and pushes them to the side they stand on.
func _cut(start: Vector3, end: Vector3) -> void:
	var hit: HitInfo = make_cut.call()
	var side: Vector3 = _direction.cross(Vector3.UP).normalized()
	var middle: Vector3 = (start + end) * 0.5
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		for index in horde.query_circle(middle, length * 0.5 + half_width):
			var place: Vector3 = horde.get_agent_position(index)
			if Hits.distance_to_line(place, start, end) <= half_width:
				horde.damage_agent(index, hit, side * _get_side(place, start, side))
	for enemy in Hits.get_big_enemies(self):
		if Hits.distance_to_line(enemy.global_position, start, end) <= half_width + enemy.radius:
			enemy.take_hit(hit, side * _get_side(enemy.global_position, start, side))


func _get_side(place: Vector3, start: Vector3, side: Vector3) -> float:
	return 1.0 if (place - start).dot(side) >= 0.0 else -1.0


## Over the player, with the point tilted up and turned aside. The origin
## is the pommel.
func _get_pose(height: float, tilt: float, turn: float) -> Transform3D:
	var flat: Vector3 = _direction.rotated(Vector3.UP, turn)
	var way: Vector3 = flat.rotated(flat.cross(Vector3.UP).normalized(), tilt)
	# The middle of the sword is over the player while it lies across.
	var back: float = length * 0.45 * turn / _HANG_TURN
	return Transform3D(Basis.looking_at(way), player.global_position + _direction * 1.4 - flat * back + Vector3.UP * height)


func _get_floor_pose() -> Transform3D:
	# On its edge: the mesh is widest along its own X axis.
	return Transform3D(Basis.looking_at(_direction, _direction.cross(Vector3.UP)), player.global_position + _direction * _GAP + Vector3.UP * 0.15)


func _show_mark() -> void:
	_mark.visible = _state == State.HANGING or _state == State.RAISED
	if not _mark.visible:
		return
	var middle: Vector3 = player.global_position + _direction * (_GAP + length * 0.5)
	middle.y = HordeSim.find(self).nav.height_at(player.global_position) + 0.06
	_mark.global_transform = Transform3D(Basis.looking_at(_direction).scaled_local(Vector3(0.09, 0.02, length)), middle)
