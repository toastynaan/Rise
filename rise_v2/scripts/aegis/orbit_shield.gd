class_name OrbitShield
extends MeshInstance3D
## One of the player's Guardian Shields: where it is, what it has just bashed,
## and how long it needs to grow back after it shattered. Moved by
## guardian_shields.gd.

## Seconds before it can bash the same enemy again.
const _FORGET: float = 0.45

var regrow_left: float = 0.0
## 1 is full size. Satellites are larger.
var size: float = 1.0

var _struck: Dictionary = {}
var _forget: float = 0.0
var _last: Vector3 = Vector3.INF
var _grown: float = 1.0


func _init() -> void:
	mesh = AegisLook.kite()
	material_override = AegisLook.light()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func is_whole() -> bool:
	return regrow_left <= 0.0


func shatter(seconds: float) -> void:
	regrow_left = seconds
	_grown = 0.0
	_last = Vector3.INF


## Puts it at a place, facing `way`. `lean` tips its top forward.
func move_to(place: Vector3, way: Vector3, delta: float, lean: float = 0.0) -> void:
	regrow_left = maxf(regrow_left - delta, 0.0)
	visible = is_whole()
	_grown = minf(_grown + delta * 5.0, 1.0) if is_whole() else 0.0
	var at: Transform3D = SoulLook.aim(place, way, Vector3.ONE * 1.15 * size * maxf(_grown, 0.02))
	at.basis = at.basis * Basis(Vector3.RIGHT, -lean)
	global_transform = at
	AegisLook.clear_view(self, size)


## Everyone it has met since the last call.
func meet(half_width: float, delta: float) -> Array[Foe]:
	_forget -= delta
	if _forget <= 0.0:
		_forget = _FORGET
		_struck.clear()
	var from: Vector3 = _last if _last.is_finite() and _last.distance_to(global_position) < 6.0 else global_position
	_last = global_position
	if not is_whole():
		return []
	return LightningTargets.along(self, from, global_position, half_width, _struck)
