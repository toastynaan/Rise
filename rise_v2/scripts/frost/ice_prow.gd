class_name IceProw
extends Node3D
## The wedge of ice that Ice Ram pushes ahead of the player. Low, so the
## player sees over it. Visual only.

const _AHEAD: float = 1.25
const _WAKE_GAP: float = 0.8

var size: float = 1.0

var _last_wake: Vector3 = Vector3.INF


func _ready() -> void:
	var material: ShaderMaterial = FrostLook.ice_single(1.5)
	for hand: float in [-1.0, 1.0]:
		for n in 4:
			var spike: MeshInstance3D = MeshInstance3D.new()
			spike.mesh = FrostLook.get_spike()
			spike.material_override = material
			var out: float = n * 0.42
			spike.position = Vector3(hand * out, -0.1, out * 0.55)
			spike.rotation = Vector3(-0.75 + n * 0.08, 0.0, -hand * (0.2 + n * 0.14))
			spike.scale = Vector3(0.75, (1.55 - n * 0.2) * size, 0.75)
			add_child(spike)
	scale = Vector3.ONE * size


func follow(place: Vector3, direction: Vector3) -> void:
	var spot: Vector3 = place + direction * _AHEAD
	look_at_from_position(spot, spot + direction)
	scale = Vector3.ONE * size
	if _last_wake == Vector3.INF:
		reset_physics_interpolation()
	if _last_wake == Vector3.INF or _last_wake.distance_to(place) > _WAKE_GAP:
		_last_wake = place
		var side: Vector3 = direction.cross(Vector3.UP)
		for hand: float in [-1.0, 1.0]:
			IceSpikes.raise(self, place + side * hand * 1.5 * size, 0.8 * size, 0.4, 0.2, side * hand * 0.6)
		FrostFx.mist(self, place + Vector3.UP * 0.2, 0.9)


func shatter() -> void:
	IceShatter.throw(self, global_position + Vector3.UP * 0.7, 14, -global_basis.z * 5.0 + Vector3.UP * 3.0, 0.9)
	FrostFx.chips(self, global_position + Vector3.UP)
	queue_free()
