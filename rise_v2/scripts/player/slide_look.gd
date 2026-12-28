class_name SlideLook
extends Node
## What a slide looks like: the body leans back and dust flies up. There is no
## dust on ice.
##
## Add to player_tech.tscn as a child of Tech, named "SlideLook". The sounds
## are in MoveHum and MoveSteps.

const _DUST_EVERY_TICKS: int = 5
const _DUST_COLOR: Color = Color(0.2, 0.17, 0.12)
## How far the body leans back, in radians.
const _LEAN: float = 0.95

@onready var _player: PlayerController = $"../.." as PlayerController
@onready var _slide: PlayerSlide = _player.get_node("Slide")
@onready var _walk: PlayerWalk = _player.get_node("Walk")
@onready var _schools: SchoolSlides = $"../SchoolSlides"
@onready var _look: Node3D = _player.get_node("VisualRoot")


func _process(delta: float) -> void:
	var lean: float = 0.0
	if _slide.is_sliding:
		lean = _LEAN
	_look.rotation.x = lerpf(_look.rotation.x, lean, 1.0 - exp(-14.0 * delta))


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % _DUST_EVERY_TICKS != 0:
		return
	if not _slide.is_sliding or _schools.get_loss_share() < 1.0 or not _player.is_on_floor():
		return
	var speed: float = _slide.get_speed()
	if speed > _walk.run_speed:
		DustClouds.puff(self, _player.global_position + Vector3.UP * 0.15, 0.35 + speed * 0.02, _DUST_COLOR)
