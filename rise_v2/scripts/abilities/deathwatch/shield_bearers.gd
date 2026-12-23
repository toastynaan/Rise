class_name ShieldBearers
extends ArmyOrder
## The summons that hold a piece of the broken barrier. Each stands where it
## was planted, behind a tower shield of light, and a ring on the floor shows
## how near the player must be. Made by DeathwatchRule, which decides what a
## caught blow does.
##
##   bearers.plant(summon)
##   bearers.find_near(place, 2.0)    the nearest with a catch left, or null
##   bearers.fall(bearer)             it dies and leaves its grave
##   bearers.clear()                  the pieces are gone

const CATCHES: int = 2
const _SHIELD: float = 1.75
const _FADE: float = 0.2


class Bearer:
	var summon: Summon
	var post: Vector3
	var catches: int = CATCHES
	var flash: float = 0.0
	var age: float = 0.0
	var shield: MeshInstance3D
	var ground: MeshInstance3D


## Holds the shields. DeathwatchRule adds it to the level.
var view: Node3D = Node3D.new()

var _bearers: Array[Bearer] = []


func _init(owner_army: ArmySim) -> void:
	super(owner_army)
	view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func plant(summon: Summon) -> void:
	var one: Bearer = Bearer.new()
	one.summon = summon
	one.post = summon.position
	summon.march_to = Vector3.INF
	one.shield = SoulLook.show(AegisLook.tower(), AegisLook.light())
	one.ground = SoulLook.show(AegisLook.plane(), AegisLook.ground())
	view.add_child(one.shield)
	view.add_child(one.ground)
	_bearers.append(one)


func get_all() -> Array[Bearer]:
	return _bearers


func find_near(place: Vector3, reach: float) -> Bearer:
	var best: Bearer = null
	var nearest: float = reach
	for one in _bearers:
		var distance: float = RiftSpots.flat_distance(one.summon.position, place)
		if one.catches > 0 and one.summon.is_alive() and distance <= nearest:
			nearest = distance
			best = one
	return best


func fall(one: Bearer) -> void:
	var summon: Summon = one.summon
	AegisFx.pieces(army, summon.position + Vector3.UP, 7, Vector3.ZERO)
	# The passing dead leave no grave of their own.
	if summon.is_passing():
		army.graves.add(summon.position, summon.unit)
	summon.health = 0.0
	_drop(one)
	_bearers.erase(one)


func clear() -> void:
	for one in _bearers:
		_drop(one)
	_bearers.clear()


func is_active() -> bool:
	return not _bearers.is_empty()


func is_strict() -> bool:
	return true


func get_place(summon: Summon) -> Vector3:
	for one in _bearers:
		if one.summon == summon:
			return one.post
	return Vector3.INF


func step(delta: float) -> void:
	for n in range(_bearers.size() - 1, -1, -1):
		var one: Bearer = _bearers[n]
		one.age += delta
		one.flash = move_toward(one.flash, 0.0, delta * 4.0)
		one.summon.body.brace = 0.25
		if not one.summon.is_alive() or not army.summons.has(one.summon):
			_drop(one)
			_bearers.remove_at(n)


## Draws the shields where the bearers are now.
func show() -> void:
	for one in _bearers:
		var up: float = clampf(one.age / _FADE, 0.0, 1.0)
		var size: float = _SHIELD * minf(one.summon.size, 1.6) * (1.0 + one.flash * 0.25)
		var way: Vector3 = one.summon.get_forward()
		var place: Vector3 = one.summon.position
		one.shield.global_transform = SoulLook.aim(place + way * 0.62 + Vector3.UP * size * 0.52 * up, way, Vector3.ONE * size * maxf(up, 0.02))
		# One catch left: a thinner shield.
		one.shield.set_instance_shader_parameter("strength", (1.0 if one.catches > 1 else 0.5) + one.flash)
		one.ground.global_transform = Transform3D(Basis.from_scale(Vector3(DeathwatchRule.REACH, 1.0, DeathwatchRule.REACH) * maxf(up, 0.02)), place + Vector3.UP * 0.05)
		var look: ShaderMaterial = one.ground.material_override
		look.set_shader_parameter("radius", DeathwatchRule.REACH)
		look.set_shader_parameter("strength", 0.9 if one.catches > 1 else 0.5)
		look.set_shader_parameter("flare", one.flash)


func _drop(one: Bearer) -> void:
	one.summon.body.brace = 0.0
	one.shield.queue_free()
	one.ground.queue_free()
