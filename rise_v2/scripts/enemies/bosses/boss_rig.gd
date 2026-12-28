class_name BossRig
extends MannequinDisplay
## The body of a boss: a model on joints that takes poses, walks, breathes and
## drags its cloak behind it. The brain only says which pose, and how fast.
##
##   rig.pose(&"raise", 0.8)     over 0.8 seconds
##   rig.strike(&"slam", 0.12)   the same, but it starts fast: a blow
##
## Attach to the "Body" of a BigEnemy. Everything else is in its BossLook.

const _SHADER: Shader = preload("res://shaders/boss_body.gdshader")
const _IDLE: StringName = &"idle"
const _MOVE: StringName = &"move"
## A blow shakes the chest by this many degrees, and how fast that ends.
const _FLINCH: float = 5.0
const _FLINCH_FADE: float = 9.0

@export var look: BossLook

var joints: Dictionary = {}
## Meters per second it walks at. BigEnemy's velocity if this is below 0.
var walk_speed: float = -1.0
## The pose it stands in between moves.
var stance: StringName = _IDLE

var _materials: Array[ShaderMaterial] = []
var _rest_place: Vector3 = Vector3.ZERO
var _from: Dictionary = {}
var _to: Dictionary = {}
var _now: Dictionary = {}
var _from_move: Vector3 = Vector3.ZERO
var _to_move: Vector3 = Vector3.ZERO
var _move: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _seconds: float = 0.01
var _is_blow: bool = false
var _phase: float = 0.0
var _gait: float = 0.0
var _time: float = 0.0
var _last_yaw: float = 0.0
var _drag: float = 0.0
var _swing: float = 0.0
var _shake: Vector3 = Vector3.ZERO
var _whirl_age: float = 1.0
var _whirl_seconds: float = 1.0
var _whirl_turns: float = 0.0


func _ready() -> void:
	var model: Node3D = look.model.instantiate() as Node3D
	add_child(model)
	_collect(model, Vector3.ZERO)
	_rest_place = (joints[&"pelvis"] as Node3D).position
	for joint in look.hidden:
		show_joint(joint, false)
	for joint: StringName in joints:
		_now[joint] = Quaternion.IDENTITY
	refresh_tint()
	pose(_IDLE, 0.0)
	set_process(true)


func _process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		_paint(&"single_flash", clampf(_flash_left / MannequinSpec.FLASH_TIME, 0.0, 1.0) * _FLASH_STRENGTH)
	delta *= EnemyAttacks.tempo
	_time += delta
	_age += delta
	var share: float = clampf(_age / _seconds, 0.0, 1.0)
	if _is_blow:
		share = 1.0 - pow(1.0 - share, 3.0)
	else:
		share = smoothstep(0.0, 1.0, share)
	_whirl_age = minf(_whirl_age + delta, _whirl_seconds)
	_shake = _shake.lerp(Vector3.ZERO, minf(delta * _FLINCH_FADE, 1.0))
	_step_gait(delta)
	for joint: StringName in joints:
		_now[joint] = (_from[joint] as Quaternion).slerp(_to[joint], share)
		var extra: Vector3 = _get_extra(joint)
		(joints[joint] as Node3D).quaternion = (_now[joint] as Quaternion) * _to_turn(extra)
	_move = _from_move.lerp(_to_move, share)
	var lift: float = absf(sin(_phase)) * look.bob * _gait + sin(_time * 1.6) * 0.006
	(joints[&"pelvis"] as Node3D).position = _rest_place + _move + Vector3.UP * lift


## Takes a pose of its BossLook over some seconds.
func pose(pose_name: StringName, seconds: float) -> void:
	_is_blow = false
	_take(pose_name, seconds)


## The same for a blow: nearly all of the way at once.
func strike(pose_name: StringName, seconds: float) -> void:
	_is_blow = true
	_take(pose_name, seconds)


## Spins the whole body on the spot, on top of its pose. Above 0 is to the left.
func whirl(turns: float, seconds: float) -> void:
	_whirl_turns = turns
	_whirl_seconds = seconds
	_whirl_age = 0.0


## From now on it stands differently, for the second half of a fight.
func change_stance(pose_name: StringName, seconds: float) -> void:
	stance = pose_name
	pose(pose_name, seconds)


func show_joint(joint: StringName, is_shown: bool) -> void:
	(joints[joint] as Node3D).visible = is_shown


## Shows a hidden joint and lets it grow out of the body.
func grow(joint: StringName, seconds: float) -> void:
	show_joint(joint, true)
	var node: Node3D = joints[joint]
	node.scale = Vector3.ONE * 0.05
	node.create_tween().tween_property(node, "scale", Vector3.ONE, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_glow(strength: float, seconds: float) -> void:
	var from: float = _materials[0].get_shader_parameter("glow_strength")
	create_tween().tween_method(func(value: float) -> void: _paint(&"glow_strength", value), from, strength, seconds)


## Where a joint is in the world. For fire that comes out of a mouth.
func get_place(joint: StringName) -> Vector3:
	return (joints[joint] as Node3D).global_position


func flash(school: int = -1) -> void:
	super(school)
	_shake = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _FLINCH


func _paint(property: StringName, value: Variant) -> void:
	for material in _materials:
		material.set_shader_parameter(property, value)


## Every joint of the model, with a material that knows where it sits.
func _collect(node: Node, place: Vector3) -> void:
	for child in node.get_children():
		var joint: Node3D = child as Node3D
		if joint == null:
			continue
		var middle: Vector3 = place + joint.position
		joints[StringName(joint.name)] = joint
		var skin: MeshInstance3D = joint as MeshInstance3D
		if skin != null:
			var material: ShaderMaterial = ShaderMaterial.new()
			material.shader = _SHADER
			material.set_shader_parameter("use_single_tint", true)
			material.set_shader_parameter("piece_origin", middle)
			material.set_shader_parameter("glow_strength", look.glow)
			skin.material_override = material
			skin.lod_bias = 100.0
			_materials.append(material)
		_collect(joint, middle)


func _take(pose_name: StringName, seconds: float) -> void:
	var usual: Dictionary = look.poses[stance]
	var wanted: Dictionary = look.poses[pose_name]
	for joint: StringName in joints:
		_from[joint] = _now[joint]
		_to[joint] = _to_turn(wanted.get(joint, usual.get(joint, Vector3.ZERO)))
	_from_move = _move
	_to_move = wanted.get(_MOVE, usual.get(_MOVE, Vector3.ZERO))
	_age = 0.0
	_seconds = maxf(seconds, 0.001)


## How fast it goes, and what that does to its legs and to loose things.
func _step_gait(delta: float) -> void:
	var speed: float = walk_speed
	if speed < 0.0:
		var body: CharacterBody3D = get_parent() as CharacterBody3D
		speed = 0.0
		if body != null:
			speed = Vector2(body.velocity.x, body.velocity.z).length()
	_gait = move_toward(_gait, clampf(speed / 2.5, 0.0, 1.0), delta * 4.0)
	_phase = fmod(_phase + speed * delta / (look.stride_length * scale.x) * PI, TAU)
	var turned: float = angle_difference(_last_yaw, rotation.y) / maxf(delta, 0.001)
	_last_yaw = rotation.y
	_drag = lerpf(_drag, clampf(speed * 4.0, 0.0, 55.0), minf(delta * 3.0, 1.0))
	_swing = lerpf(_swing, clampf(rad_to_deg(turned) * 0.18, -35.0, 35.0), minf(delta * 4.0, 1.0))


## What walking, breathing and wind add to a joint, in degrees.
func _get_extra(joint: StringName) -> Vector3:
	var extra: Vector3 = Vector3.ZERO
	var step: float = sin(_phase) * _gait
	match joint:
		&"leg_right":
			extra.x = step * look.stride_angle
		&"leg_left":
			extra.x = -step * look.stride_angle
		&"shin_right":
			extra.x = -maxf(cos(_phase), 0.0) * _gait * look.knee_angle
		&"shin_left":
			extra.x = -maxf(-cos(_phase), 0.0) * _gait * look.knee_angle
		&"arm_right":
			extra.x = -step * _get_arm_angle()
		&"arm_left":
			extra.x = step * _get_arm_angle()
		&"fore_right":
			extra.x = _get_front_knee(-1.0)
		&"fore_left":
			extra.x = _get_front_knee(1.0)
		&"chest":
			extra = _shake + Vector3(sin(_time * 1.6) * 1.4, -step * look.sway, 0.0)
		&"pelvis":
			extra.z = cos(_phase) * _gait * look.sway
			extra.y = _get_whirl()
		&"head":
			extra = Vector3(sin(_time * 1.6 + 0.8) * 1.6, sin(_time * 0.7) * 3.0, 0.0) - _shake * 0.6
	if look.loose.has(joint):
		var amount: float = look.loose[joint]
		var wave: float = sin(_time * 2.1 + float(joints.keys().find(joint)) * 0.9)
		extra += Vector3(-_drag + wave * 4.0, 0.0, _swing + wave * 2.0) * amount
	if look.spins.has(joint):
		extra.z += fmod(_time * float(look.spins[joint]), 360.0)
	return extra


## Fast at first, and it runs out softly. A whole turn ends where it began.
func _get_whirl() -> float:
	if _whirl_age >= _whirl_seconds:
		return 0.0
	return (1.0 - pow(1.0 - _whirl_age / _whirl_seconds, 2.2)) * _whirl_turns * 360.0


func _get_arm_angle() -> float:
	if look.on_fours:
		return look.stride_angle
	return look.arm_angle


func _get_front_knee(side: float) -> float:
	if not look.on_fours:
		return 0.0
	return maxf(side * cos(_phase), 0.0) * _gait * look.knee_angle * 0.7


static func _to_turn(degrees: Vector3) -> Quaternion:
	return Quaternion.from_euler(degrees * PI / 180.0)
