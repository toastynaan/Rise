class_name LowGravity
extends RuleShift
## The world lets go. Jumps carry the player from one island to the next, the
## swarm floats up in handfuls and hangs there helpless, and whatever breaks
## drifts away slowly. A child of RuleShifts.

## Shares of the normal pull, and how much higher a jump goes.
const _PULL: float = 0.36
const _JUMP: float = 2.5
const _DEBRIS_PULL: float = 0.10
## Every so often this many enemies near the player lose the ground.
const _LIFT_EVERY: float = 0.5
const _LIFT_COUNT: int = 7
const _LIFT_REACH: float = 24.0

var _normal_gravity: float = 0.0
var _normal_jump: float = 0.0
var _floating_jump: float = 0.0
var _wait: float = 0.0
## Kept, because it has to be put right while the level is taken away too.
var _space: RID
var _jump: PlayerJump
var _feel: MovementFeel = MovementFeel.get_feel()


func _init() -> void:
	title = "LOW GRAVITY"
	hint = "Leap from island to island"
	color = Color(0.25, 0.95, 0.90)
	shade_color = Color(0.36, 0.66, 0.86)
	moon_color = Color(0.72, 1.0, 0.96)
	seconds = 14.0


func begin() -> void:
	_jump = player.get_node("Jump")
	_space = player.get_world_3d().space
	_normal_gravity = _feel.gravity
	_feel.gravity = _normal_gravity * _PULL
	_raise_jump(_jump.jump_height)
	_set_debris_pull(_DEBRIS_PULL)
	_wait = 0.0


func step(delta: float) -> void:
	# A card picked just now has set the height anew.
	if _jump.jump_height != _floating_jump:
		_raise_jump(_jump.jump_height)
	_wait -= delta
	if _wait <= 0.0:
		_wait = _LIFT_EVERY
		_lift_some()


func end() -> void:
	_feel.gravity = _normal_gravity
	if is_instance_valid(_jump) and _jump.jump_height == _floating_jump:
		_jump.jump_height = _normal_jump
	_set_debris_pull(1.0)


func paint(sky: ShaderMaterial, share: float) -> void:
	sky.set_shader_parameter("lift", share)


func _raise_jump(height: float) -> void:
	_normal_jump = height
	_floating_jump = height * _JUMP
	_jump.jump_height = _floating_jump


## Bodies and rubble are real physics.
func _set_debris_pull(share: float) -> void:
	var normal: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	PhysicsServer3D.area_set_param(_space, PhysicsServer3D.AREA_PARAM_GRAVITY, normal * share)


func _lift_some() -> void:
	var near: PackedInt32Array = horde.query_circle(player.global_position, _LIFT_REACH)
	for n in mini(_LIFT_COUNT, near.size()):
		var index: int = near[randi_range(0, near.size() - 1)]
		if horde.is_agent_heavy(index) or horde.bodies.has(index, HordeBodies.Flag.HELPLESS):
			continue
		horde.bodies.hang(index, randf_range(1.6, 5.0), randf_range(1.6, 3.0))
