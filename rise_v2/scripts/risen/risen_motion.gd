class_name RisenMotion
extends Node
## Chooses what the body does as a whole: stand, run, fall, slide, dash, ride
## or die. It also matches the speed of the steps to the speed of the player.
##
## A child of RisenBody, named "Motion". It only reads the player. It writes
## the parameters of the AnimationTree. See tools/build_risen.gd.

signal jumped
## `speed` is how fast he fell, in m/s.
signal landed(speed: float)

enum Stance { GROUND, AIR, SLIDE, DASH, SURF, DEATH }

const _NAMES: Array[StringName] = [&"ground", &"air", &"slide", &"dash", &"surf", &"death"]
## Movement skills he stands on something for.
const _RIDES: Array[StringName] = [&"shield_surf", &"winter_ride", &"ice_slide", &"cloud_walk"]
## Below this speed a carrying skill does not look like a dash.
const _DASH_SPEED: float = 10.0
## How far one full cycle of two steps carries him, in meters.
const _JOG_STRIDE: float = 2.36
const _RUN_STRIDE: float = 4.15
const _JOG_SPEED: float = 3.5
const _RUN_SPEED: float = 7.5
## Seconds a step cycle takes in the clips.
const _CLIP_TIME: float = 0.6
## Small bumps shorter than this do not count as a fall.
const _BUMP_TIME: float = 0.07
const _LANDING_SPEED: float = 3.0

var stance: Stance = Stance.GROUND
## His speed over the ground, smoothed, in m/s.
var speed: float = 0.0

var _air_time: float = 0.0
var _fall_speed: float = 0.0

@onready var _body: RisenBody = get_parent() as RisenBody
@onready var _player: PlayerController = _body.player
@onready var _tree: AnimationTree = $"../AnimationTree"


func _ready() -> void:
	set_process(_player != null)
	set_physics_process(_player != null)
	# Until the first request the tree has no stance and shows the bare model.
	_tree.set("parameters/stance/transition_request", _NAMES[stance])
	if _player != null:
		(_player.get_node("Jump") as PlayerJump).jumped.connect(jumped.emit)


func is_standing() -> bool:
	return stance == Stance.GROUND and speed < 0.4


## True while his feet should find the ground by themselves.
func is_on_feet() -> bool:
	return stance == Stance.GROUND or stance == Stance.SURF


func _physics_process(delta: float) -> void:
	if _player.is_on_floor():
		if _fall_speed > _LANDING_SPEED:
			landed.emit(_fall_speed)
		_air_time = 0.0
		_fall_speed = 0.0
		return
	_air_time += delta
	_fall_speed = maxf(-_player.velocity.y, 0.0)


func _process(delta: float) -> void:
	speed = lerpf(speed, _player.get_horizontal_speed(), 1.0 - exp(-16.0 * delta))
	var next: Stance = _find_stance()
	if next != stance:
		stance = next
		_tree.set("parameters/stance/transition_request", _NAMES[stance])
	_set_steps(delta)
	var rise: float = clampf(_player.velocity.y / 7.0, -1.0, 1.0)
	var blend: float = _tree.get("parameters/air/blend_position")
	_tree.set("parameters/air/blend_position", lerpf(blend, rise, 1.0 - exp(-14.0 * delta)))


func _find_stance() -> Stance:
	if _player.health.is_dead():
		return Stance.DEATH
	if _is_riding():
		return Stance.SURF
	if _player.skills.ignores_crowd() and _player.velocity.length() > _DASH_SPEED:
		return Stance.DASH
	if _air_time > _BUMP_TIME or _player.velocity.y > 4.0 and not _player.is_on_floor():
		return Stance.AIR
	if _player.slide.is_sliding:
		return Stance.SLIDE
	return Stance.GROUND


func _is_riding() -> bool:
	var skill: ManualSkill = _player.skills.get_skill(SkillSlots.Slot.MOVEMENT)
	return skill != null and skill.ignores_crowd() and skill.definition.id in _RIDES


## Feet that slide over the ground look wrong at once, so the clips play
## exactly as fast as he moves. Above running speed the strides grow too.
func _set_steps(delta: float) -> void:
	var share: float = clampf(inverse_lerp(_JOG_SPEED, _RUN_SPEED, speed), 0.0, 1.0)
	var stride: float = lerpf(_JOG_STRIDE, _RUN_STRIDE, share) * sqrt(maxf(speed / _RUN_SPEED, 1.0))
	_tree.set("parameters/move/blend_position", share)
	_tree.set("parameters/pace/scale", maxf(speed, 1.5) / stride * _CLIP_TIME)
	var goes: float = smoothstep(0.4, 2.6, speed)
	var blend: float = _tree.get("parameters/ground/blend_amount")
	_tree.set("parameters/ground/blend_amount", move_toward(blend, goes, delta * 9.0))
