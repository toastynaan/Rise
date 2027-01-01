class_name FistPlates
extends Node3D
## The plates of light around the player's fists (Broken Guard), four to each
## hand. One goes out with each that is sent. Visual only.
##
##   close()     the pieces of the barrier fly in from all around

const _CLOSE_TIME: float = 0.22
const _HANDS: Array[Vector3] = [Vector3(0.42, 1.05, -0.42), Vector3(-0.42, 1.05, -0.42)]
const _AROUND: float = 0.21
const _SIZE: float = 0.36

var rule: BrokenGuardRule

var _plates: Array[MeshInstance3D] = []
var _time: float = 10.0
var _turn: float = 0.0
var _root: Node3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_root = rule.player.get_node("VisualRoot") as Node3D
	for n in BrokenGuardRule.FULL:
		# A material of its own look: these stay close to the camera.
		var look: ShaderMaterial = AegisLook.light().duplicate() as ShaderMaterial
		look.set_shader_parameter("near_fade", Vector2(0.5, 2.0))
		look.set_shader_parameter("body", 0.5)
		var plate: MeshInstance3D = SoulLook.show(AegisLook.kite(), look)
		plate.hide()
		add_child(plate)
		_plates.append(plate)


func close() -> void:
	_time = 0.0


func _process(delta: float) -> void:
	_time += delta
	_turn += delta * 2.5
	var home: Transform3D = _root.get_global_transform_interpolated()
	var share: float = clampf(_time / _CLOSE_TIME, 0.0, 1.0)
	share *= share
	for n in _plates.size():
		_plates[n].visible = n < rule.plates and _root.visible
		if not _plates[n].visible:
			continue
		var angle: float = _turn + TAU * floorf(n * 0.5) / 4.0
		var around: Vector3 = Vector3(cos(angle), sin(angle), 0.0)
		var place: Vector3 = _HANDS[n % 2] + around * _AROUND
		var far: Vector3 = Vector3(0.0, 1.1, 0.0) + Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _plates.size()) * 3.0
		var shape: Transform3D = SoulLook.aim(far.lerp(place, share), Vector3.FORWARD * 1.4 + around, Vector3.ONE * lerpf(0.9, _SIZE, share))
		_plates[n].global_transform = home * shape
