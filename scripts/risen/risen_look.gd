class_name RisenLook
extends Node
## How the Risen looks from moment to moment: the glow on his edges and the
## white flash of a hit. The clothes never change. The glow alone shows how
## strong he has become. His eye sockets are always empty and dark.
##
## A child of RisenBody, named "Look".

const BODY_SHADER: Shader = preload("res://shaders/the_risen.gdshader")

## The inside of the eye sockets. No light reaches it.
const _SOCKET_COLOR: Color = Color(0.020, 0.014, 0.018)
const _FLASH_STRENGTH: float = 0.55
## The share of his power he shows before he has any class.
const _LEAST_POWER: float = 0.08
## Seconds the glow takes to go out when he dies, after he has fallen.
const _DEATH_WAIT: float = 1.1
const _DEATH_FADE: float = 0.9

## 0 on a fresh run, 1 as a Mythic class.
var power: float = _LEAST_POWER

var _flash_left: float = 0.0
var _flare: float = 0.0
var _dead_time: float = 0.0
var _body_material: ShaderMaterial = ShaderMaterial.new()
var _socket_material: StandardMaterial3D = StandardMaterial3D.new()

@onready var _body: RisenBody = get_parent() as RisenBody
@onready var _player: PlayerController = _body.player


func _ready() -> void:
	_dress()
	if _player != null:
		_connect.call_deferred()


## Gives the model its materials. Another character has others: see KindledLook.
func _dress() -> void:
	_body_material.shader = BODY_SHADER
	_socket_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_socket_material.albedo_color = _SOCKET_COLOR
	(_body.skeleton.get_node("Body") as MeshInstance3D).material_override = _body_material
	(_body.skeleton.get_node("Eyes") as MeshInstance3D).material_override = _socket_material


## Dresses the copy of him in the portrait. It wears the very same materials, so
## it flashes and glows with him.
func dress_portrait(skeleton: Skeleton3D) -> void:
	for part: String in ["Body", "Eyes"]:
		var worn: MeshInstance3D = _body.skeleton.get_node(part) as MeshInstance3D
		(skeleton.get_node(part) as MeshInstance3D).material_override = worn.material_override


func _connect() -> void:
	_player.experience.leveled_up.connect(_on_leveled_up)
	_player.classes.changed.connect(_on_class_changed)


## A white flash, for a hit he took.
func flash() -> void:
	_flash_left = MannequinSpec.FLASH_TIME


## The glow flares up for a moment. 1 is a strong one.
func flare(strength: float) -> void:
	_flare = maxf(_flare, strength)


## How strongly his edges glow now, flares included.
func get_glow() -> float:
	return (power * power * 0.9 + _flare * 0.35) * _get_alive()


func _process(delta: float) -> void:
	_flash_left = maxf(_flash_left - delta, 0.0)
	_flare = move_toward(_flare, 0.0, delta * 1.8)
	if _player != null:
		power = lerpf(power, _get_wanted_power(), 1.0 - exp(-2.0 * delta))
		_dead_time = _dead_time + delta if _player.health.is_dead() else 0.0
	_body_material.set_shader_parameter("flash", _flash_left / MannequinSpec.FLASH_TIME * _FLASH_STRENGTH)
	_body_material.set_shader_parameter("fire_strength", get_glow())


## Each class tier is a clear step. Levels fill in a little between them.
func _get_wanted_power() -> float:
	var steps: float = _player.classes.tier + 1.0
	var level_share: float = 1.0 - exp(-_player.experience.level / 60.0)
	return clampf(_LEAST_POWER + steps / AbilityTier.COUNT * 0.74 + level_share * 0.18, 0.0, 1.0)


## 1, and down to 0 after he has died.
func _get_alive() -> float:
	return 1.0 - clampf((_dead_time - _DEATH_WAIT) / _DEATH_FADE, 0.0, 1.0)


func _on_leveled_up(_level: int) -> void:
	flare(1.0)


func _on_class_changed() -> void:
	flare(1.6)
