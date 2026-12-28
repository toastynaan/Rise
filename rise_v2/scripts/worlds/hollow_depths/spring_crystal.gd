class_name SpringCrystal
extends Node3D
## A mint bud of crystal in the ground. Whoever steps on it is thrown up: the
## player onto the ledge above, enemies into the air. It works again at once.
##
## Its -Z side looks to where it throws. `height` is how high the player goes,
## `carry` the speed it adds that way, in m/s.
##
##   SpringCrystal.stand(world, at, yaw, 9.0)

const _REACH: float = 1.7
const _REST: float = 0.7
const _CROWD_REACH: float = 2.8
const _CROWD_DAMAGE: float = 30.0

var height: float = 8.0
var carry: float = 4.0

var _rest_left: float = 0.0
var _player: PlayerController
var _bud: MeshInstance3D


static func stand(world: WorldFloor, at: Vector2, yaw: float, wanted_height: float, wanted_carry: float = 4.0) -> SpringCrystal:
	var spring: SpringCrystal = SpringCrystal.new()
	spring.height = wanted_height
	spring.carry = wanted_carry
	return world.put(world.add(spring, "SpringCrystal"), at, yaw) as SpringCrystal


func _ready() -> void:
	_bud = MeshInstance3D.new()
	_bud.mesh = CaveShapes.get_bud()
	_bud.material_override = DepthsLook.get_spring_crystal()
	add_child(_bud)


func _physics_process(delta: float) -> void:
	_rest_left -= delta
	if _player == null:
		_player = PlayerController.find(self)
		return
	if _rest_left > 0.0:
		return
	var gap: Vector3 = _player.global_position - global_position
	if gap.slide(Vector3.UP).length() < _REACH and gap.y > -0.6 and gap.y < 0.9:
		_throw()


func _throw() -> void:
	_rest_left = _REST
	var up: float = sqrt(2.0 * MovementFeel.get_feel().gravity * height)
	_player.launch(Vector3.UP * up - global_basis.z * carry)
	var hit: HitInfo = HitInfo.new()
	hit.damage = _CROWD_DAMAGE
	hit.force = 12.0
	hit.lift = 2.0
	hit.throws = true
	hit.is_secondary = true
	hit.source = &"spring_crystal"
	Hits.circle(self, global_position, _CROWD_REACH, hit)
	BlastRing.spawn(Level.of(self), global_position, 3.0, DepthsLook.MINT)
	DustClouds.puff(self, global_position + Vector3.UP * 0.4, 1.2, DepthsLook.MINT)
	GameEvents.camera_shake_requested.emit(0.1)
	Sfx.play(&"air_jump")
	var tween: Tween = create_tween()
	tween.tween_property(_bud, "scale", Vector3(0.8, 1.9, 0.8), 0.06)
	tween.tween_property(_bud, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
