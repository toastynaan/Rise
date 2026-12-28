class_name RisenLook
extends Node
## How the Risen looks from moment to moment: the fire in his eyes, the glow
## on his edges and the white flash of a hit. The clothes never change. The
## fire alone shows how strong he has become.
##
## A child of RisenBody, named "Look".

const BODY_SHADER: Shader = preload("res://shaders/the_risen.gdshader")
const EYE_SHADER: Shader = preload("res://shaders/risen_eyes.gdshader")

const _FLASH_STRENGTH: float = 0.55
## The share of his power he shows before he has any class.
const _LEAST_POWER: float = 0.08
const _BLINK_TIME: float = 0.13
const _BLINK_WAIT: Vector2 = Vector2(2.2, 6.0)
## Seconds the fire takes to go out when he dies, after he has fallen.
const _DEATH_WAIT: float = 1.1
const _DEATH_FADE: float = 0.9

## 0 on a fresh run, 1 as a Mythic class.
var power: float = _LEAST_POWER

var _flash_left: float = 0.0
var _flare: float = 0.0
var _blink: float = 0.0
var _blink_wait: float = _BLINK_WAIT.x
var _dead_time: float = 0.0
var _body_material: ShaderMaterial = ShaderMaterial.new()
var _eye_material: ShaderMaterial = ShaderMaterial.new()

@onready var _body: RisenBody = get_parent() as RisenBody
@onready var _player: PlayerController = _body.player


func _ready() -> void:
	_body_material.shader = BODY_SHADER
	_eye_material.shader = EYE_SHADER
	(_body.skeleton.get_node("Body") as MeshInstance3D).material_override = _body_material
	(_body.skeleton.get_node("Eyes") as MeshInstance3D).material_override = _eye_material
	if _player != null:
		_connect.call_deferred()


func _connect() -> void:
	_player.experience.leveled_up.connect(_on_leveled_up)
	_player.classes.changed.connect(_on_class_changed)


## A white flash, for a hit he took.
func flash() -> void:
	_flash_left = MannequinSpec.FLASH_TIME


## The eyes burn up for a moment. 1 is a strong one.
func flare(strength: float) -> void:
	_flare = maxf(_flare, strength)


## How bright the eyes are now, flares and blinks included.
func get_glow() -> float:
	return (power + _flare * 0.5) * _get_lit()


func _process(delta: float) -> void:
	_flash_left = maxf(_flash_left - delta, 0.0)
	_flare = move_toward(_flare, 0.0, delta * 1.8)
	_step_blink(delta)
	if _player != null:
		power = lerpf(power, _get_wanted_power(), 1.0 - exp(-2.0 * delta))
		_dead_time = _dead_time + delta if _player.health.is_dead() else 0.0
	_body_material.set_shader_parameter("flash", _flash_left / MannequinSpec.FLASH_TIME * _FLASH_STRENGTH)
	_body_material.set_shader_parameter("fire_strength", (power * power * 0.9 + _flare * 0.35) * _get_lit())
	_eye_material.set_shader_parameter("power", power)
	_eye_material.set_shader_parameter("flare", _flare)
	_eye_material.set_shader_parameter("lit", _get_lit())


## Each class tier is a clear step. Levels fill in a little between them.
func _get_wanted_power() -> float:
	var steps: float = _player.classes.tier + 1.0
	var level_share: float = 1.0 - exp(-_player.experience.level / 60.0)
	return clampf(_LEAST_POWER + steps / AbilityTier.COUNT * 0.74 + level_share * 0.18, 0.0, 1.0)


func _get_lit() -> float:
	var alive: float = 1.0 - clampf((_dead_time - _DEATH_WAIT) / _DEATH_FADE, 0.0, 1.0)
	return alive * (1.0 - 0.92 * sin(PI * clampf(_blink / _BLINK_TIME, 0.0, 1.0)))


func _step_blink(delta: float) -> void:
	_blink = maxf(_blink - delta, 0.0)
	_blink_wait -= delta
	if _blink_wait <= 0.0:
		_blink = _BLINK_TIME
		_blink_wait = randf_range(_BLINK_WAIT.x, _BLINK_WAIT.y)


func _on_leveled_up(_level: int) -> void:
	flare(1.0)


func _on_class_changed() -> void:
	flare(1.6)
