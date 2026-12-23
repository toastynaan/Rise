class_name PortalLook
extends Node3D
## Draws the two mouths of a portal. The near one has a bright rim, the far
## one a thin dark one. Both open and shut like an eye. Visual only. Made by
## Portals.

const _OPEN_TIME: float = 0.22
const _SHUT_TIME: float = 0.16
const _MIDDLE: float = 1.15
## Even a very wide gate is no taller than this, or it hides the room.
const _TALLEST: float = 1.7
## One that rides on the player must not hide them.
const _CARRIED_DARKNESS: float = 0.22
const _CARRY_SPEED: float = 30.0

var portal: Portal

var _near: MeshInstance3D
var _far: MeshInstance3D
var _light: OmniLight3D
var _carried_at: Vector3
var _open: float = 0.0
var _is_shut: bool = false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_near = VoidLook.make_mouth(true)
	_far = VoidLook.make_mouth(false)
	add_child(_near)
	add_child(_far)
	_place(_near, portal.near, portal.near_way, portal.is_flat, 0.07)
	_place(_far, portal.far, portal.far_way, portal.height > 0.0, maxf(portal.height, 0.07))
	_far.visible = portal.far_look >= 0.0
	if portal.far_look > 0.0:
		_far.scale *= portal.far_look / portal.width
	# One looks through a wide gate. It must not hide the crowd behind it.
	VoidLook.set_value(_near, &"darkness", 0.62 if portal.is_flat else 0.42)
	if portal.width > 5.0:
		VoidLook.set_value(_near, &"darkness", 0.24)
		VoidLook.set_value(_far, &"darkness", 0.5)
	if portal.is_carried:
		VoidLook.set_value(_near, &"darkness", _CARRIED_DARKNESS)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = VoidLook.TINT
	light.light_energy = 0.9
	light.omni_range = 3.0 + portal.width * 0.5
	light.light_specular = 0.2
	add_child(light)
	light.global_position = portal.near + Vector3.UP * 1.3
	_light = light
	_apply()


func shut() -> void:
	_is_shut = true
	if portal.snap_hit != null:
		for mouth: Vector3 in [portal.near, portal.far]:
			VoidFx.implode(self, mouth, portal.width * 0.8)


func _process(delta: float) -> void:
	if _is_shut:
		_open -= delta / _SHUT_TIME
		if _open <= 0.0:
			queue_free()
			return
	else:
		_open = minf(_open + delta / _OPEN_TIME, 1.0)
	if portal.is_carried:
		_carry(delta)
	_apply()


func _carry(delta: float) -> void:
	if _carried_at == Vector3.ZERO:
		_carried_at = portal.near
	_carried_at = _carried_at.lerp(portal.near, 1.0 - exp(-_CARRY_SPEED * delta))
	_place(_near, _carried_at, portal.near_way, false, 0.0)
	_light.position = _carried_at + Vector3.UP * 1.3


func _apply() -> void:
	VoidLook.set_value(_near, &"open", _open)
	VoidLook.set_value(_far, &"open", _open)


func _place(mouth: MeshInstance3D, at: Vector3, way: Vector3, lies_flat: bool, height: float) -> void:
	var half: float = portal.width * 0.5
	if lies_flat:
		mouth.basis = Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3(half, 1.0, half))
		mouth.position = at + Vector3.UP * height
		return
	var tall: float = clampf(half, 1.1, _TALLEST)
	mouth.basis = Basis.looking_at(way, Vector3.UP) * Basis.from_scale(Vector3(half, tall, 1.0))
	mouth.position = at + Vector3.UP * maxf(_MIDDLE, tall + 0.05)
