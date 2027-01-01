extends ColorRect
## The danger colour closes in from the edges of the screen when the player
## is hurt.
##
## Attach to a full-screen ColorRect in the HUD, named "HurtFlash", with
## its mouse filter set to Ignore. It is the first child, so the bars and the
## map stay readable on top of it.

## Damage that gives the strongest flash.
const _FULL_DAMAGE: float = 25.0
const _SHADER: Shader = preload("res://shaders/hurt_edge.gdshader")

## Off for now: the designer found it too much (28 December 2026). The sound,
## the portrait and the health bar still tell of a hit.
@export var shows_edge: bool = false

var _strength: float = 0.0


func _ready() -> void:
	var edge: ShaderMaterial = ShaderMaterial.new()
	edge.shader = _SHADER
	edge.set_shader_parameter("danger", UiKit.DANGER)
	material = edge
	visible = false
	_connect.call_deferred()


func _process(delta: float) -> void:
	_strength = maxf(_strength - delta * 1.8, 0.0)
	visible = shows_edge and _strength > 0.0
	(material as ShaderMaterial).set_shader_parameter("strength", _strength)


func _connect() -> void:
	var player: PlayerController = PlayerController.find(self)
	if player != null:
		player.health.damaged.connect(_on_damaged)


func _on_damaged(amount: float) -> void:
	_strength = clampf(_strength + amount / _FULL_DAMAGE, 0.0, 1.0)
	Sfx.play(&"hurt", -4.0)
