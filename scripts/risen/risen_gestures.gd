class_name RisenGestures
extends Node
## What arms and head do on top of the legs: throwing abilities, flinching,
## and small habits when nothing happens.
##
## A child of RisenBody, named "Gestures". Every gesture is a one-shot in the
## AnimationTree with the name of its clip.

## Schools that cut. They get a flat slash instead of an open palm.
const _CUTTING: Array[int] = [Schools.School.BLADE, Schools.School.SOUL]
## Automatic abilities fire far more often than a person could wave.
const _CAST_GAP: float = 0.75
const _BIG_CAST_TIME: float = 0.8
const _CAST_TIME: float = 0.5
const _HURT_GAP: float = 0.5
## Seconds of standing still before a habit shows.
const _FIDGET_WAIT: Vector2 = Vector2(5.0, 11.0)
const _FIDGETS: Array[StringName] = [&"fidget_neck", &"fidget_hand"]

var _cast_wait: float = 0.0
var _aim_left: float = 0.0
var _hurt_wait: float = 0.0
var _fidget_wait: float = _FIDGET_WAIT.x
var _next_fidget: int = 0
var _uses_right: bool = true
var _was_ready: bool = true

@onready var _body: RisenBody = get_parent() as RisenBody
@onready var _player: PlayerController = _body.player
@onready var _tree: AnimationTree = $"../AnimationTree"


func _ready() -> void:
	set_process(_player != null)
	if _player != null:
		_connect.call_deferred()


func _connect() -> void:
	_player.offense.after_fire.append(_on_ability_fired)
	_player.health.damaged.connect(_on_hurt)


func _process(delta: float) -> void:
	_cast_wait -= delta
	_hurt_wait -= delta
	_aim_left -= delta
	_body.gaze.aim = 1.0 if _aim_left > 0.0 else 0.0
	_watch_skill()
	_watch_idling(delta)


func _on_ability_fired(ability: Ability) -> void:
	if _cast_wait > 0.0 or not _can_wave():
		return
	_cast_wait = _CAST_GAP
	_aim_left = _CAST_TIME * 0.7
	_body.look.flare(0.35)
	if ability.definition.school in _CUTTING:
		_play(&"cast_slash")
		return
	# The hand on the side of the enemy, or else the other one in turn.
	var side: int = _body.gaze.get_side()
	if side != 0:
		_uses_right = side < 0
	_play(&"cast_right" if _uses_right else &"cast_left")
	_uses_right = not _uses_right


## The class skill has no signal, but its cooldown starts when it is used.
func _watch_skill() -> void:
	var skill: ManualSkill = _player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	var is_ready: bool = skill == null or skill.is_ready()
	if _was_ready and not is_ready and _can_wave():
		_cast_wait = _BIG_CAST_TIME
		_aim_left = _BIG_CAST_TIME * 0.7
		_body.look.flare(1.0)
		_play(&"cast_both")
	_was_ready = is_ready


func _can_wave() -> bool:
	match _body.motion.stance:
		RisenMotion.Stance.GROUND, RisenMotion.Stance.AIR:
			return true
	return false


func _on_hurt(_amount: float) -> void:
	_body.look.flash()
	if _hurt_wait > 0.0 or _player.health.is_dead():
		return
	_hurt_wait = _HURT_GAP
	_play(&"hurt")


func _watch_idling(delta: float) -> void:
	var is_calm: bool = _body.motion.is_standing() and _cast_wait < 0.0 and _hurt_wait < 0.0 and not Targeting.found(_body.gaze.target)
	if not is_calm:
		_fidget_wait = randf_range(_FIDGET_WAIT.x, _FIDGET_WAIT.y)
		for fidget in _FIDGETS:
			if _tree.get("parameters/%s/active" % fidget):
				_ask(fidget, AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
		return
	_fidget_wait -= delta
	if _fidget_wait > 0.0:
		return
	_fidget_wait = randf_range(_FIDGET_WAIT.x, _FIDGET_WAIT.y)
	_play(_FIDGETS[_next_fidget])
	_next_fidget = (_next_fidget + 1) % _FIDGETS.size()


func _play(gesture: StringName) -> void:
	_ask(gesture, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func _ask(gesture: StringName, request: int) -> void:
	_tree.set("parameters/%s/request" % gesture, request)
