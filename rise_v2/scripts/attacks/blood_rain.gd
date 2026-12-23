class_name BloodRain
extends Node3D
## Gouts of blood that fly in an arc and splash on the floor. Lit ones burn
## what they land on and leave burning blood. Unlit ones leave wet blood,
## ready to be lit, and wound who stands there.
##
##   var rain: BloodRain = BloodRain.of(self)
##   rain.toss(from, to, 0.6, hit, 1.2)          lit: seconds, hit, reach
##   rain.toss(from, to, 0.6, hit, 1.2, 0.3, false)   unlit
##
## `hit` may be null for a gout that hurts nobody by itself. All of them are
## drawn in two batches.

const _CAPACITY: int = 110
const _GROUP: String = "blood_rain"


class Gout:
	var position: Vector3
	var velocity: Vector3
	var time_left: float
	var hit: HitInfo
	var radius: float
	var size: float
	var is_lit: bool
	var look_seed: float = randf()


## From this far on, in meters, a drop shows at its full size.
const _FULL_SIZE_FROM: float = 7.0

var _gouts: Array[Gout] = []
var _drops: MultiMeshInstance3D
var _flames: FlameCards


static func of(source: Node) -> BloodRain:
	var found: BloodRain = source.get_tree().get_first_node_in_group(_GROUP) as BloodRain
	if found == null:
		found = BloodRain.new()
		Level.of(source).add_child(found)
	return found


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_drops = MultiMeshInstance3D.new()
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops.multimesh = MultiMesh.new()
	_drops.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_drops.multimesh.mesh = BloodLook.get_drop()
	_drops.multimesh.instance_count = _CAPACITY
	_drops.multimesh.visible_instance_count = 0
	_drops.multimesh.custom_aabb = AABB(Vector3(-500.0, -50.0, -500.0), Vector3(1000.0, 100.0, 1000.0))
	_drops.material_override = BloodLook.liquid(0.0, 0.0, 0.5)
	add_child(_drops)
	_flames = FlameCards.make(_CAPACITY * 2)
	HellfireLook.redden(_flames)
	add_child(_flames)


func get_count() -> int:
	return _gouts.size()


## Throws a gout that lands on `to` after `seconds`.
func toss(from: Vector3, to: Vector3, seconds: float, hit: HitInfo, radius: float, size: float = 0.28, is_lit: bool = true) -> void:
	if _gouts.size() >= _CAPACITY:
		return
	var gout: Gout = Gout.new()
	gout.position = from
	gout.velocity = (to - from) / seconds + Vector3.UP * GibSim.GRAVITY * seconds * 0.5
	gout.time_left = seconds
	gout.hit = hit
	gout.radius = radius
	gout.size = size
	gout.is_lit = is_lit
	_gouts.append(gout)


func _physics_process(delta: float) -> void:
	for n in range(_gouts.size() - 1, -1, -1):
		var gout: Gout = _gouts[n]
		gout.velocity.y -= GibSim.GRAVITY * delta
		gout.position += gout.velocity * delta
		gout.time_left -= delta
		if gout.time_left <= 0.0:
			_gouts.remove_at(n)
			_land(gout)


func _land(gout: Gout) -> void:
	if gout.hit != null:
		Hits.circle(self, gout.position, gout.radius, gout.hit)
	if gout.is_lit:
		HellfireRule.pour(self, gout.position, gout.radius * 0.7)
		FireFx.embers(self, gout.position + Vector3.UP * 0.2)
	else:
		SpilledBlood.of(self).spill(gout.position, gout.radius)
	BloodFx.ring(self, gout.position, gout.radius)


func _process(_delta: float) -> void:
	_flames.clear()
	var ahead: float = Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second
	var camera: Camera3D = get_viewport().get_camera_3d()
	var side: Vector3 = Vector3.RIGHT if camera == null else camera.global_basis.x
	for n in _gouts.size():
		var gout: Gout = _gouts[n]
		var place: Vector3 = gout.position + gout.velocity * ahead
		# Close to the camera a drop shrinks away, so it never fills the view.
		var near: float = 1.0
		if camera != null:
			near = smoothstep(1.5, _FULL_SIZE_FROM, camera.global_position.distance_to(place))
		var size: float = maxf(gout.size * near, 0.001)
		# It stretches along the way it flies.
		var stretched: Transform3D = ForceLook.stretch(place - gout.velocity * 0.02 * near - Vector3.UP * 0.01, place + gout.velocity * 0.02 * near, size)
		_drops.multimesh.set_instance_transform(n, stretched)
		if gout.is_lit:
			var lean: float = clampf(-gout.velocity.dot(side) * 0.08, -0.9, 0.9)
			_flames.add(place - Vector3.UP * size, size * 2.6, size * 4.2, gout.look_seed, 1.3, lean)
			_flames.add(place - gout.velocity * 0.04, size * 2.0, size * 3.4, 1.0 - gout.look_seed, 0.9, lean)
	_drops.multimesh.visible_instance_count = _gouts.size()
	_flames.show_cards()
