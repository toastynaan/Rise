class_name AnsweringSword
extends Node3D
## The sword that was behind a Guardian Shield. Sword and Shield, with the
## Shatterguard Fusion: it flies at whoever struck the shield and takes the arm
## that did it. A tough enemy loses armor on that side.
##
##   AnsweringSword.fly(self, from, foe, hit)

const _SPEED: float = 30.0
const _LONGEST: float = 1.0
const _REST: float = 0.35

var foe: Foe
var hit: HitInfo

var _age: float = 0.0
var _way: Vector3 = Vector3.FORWARD
var _is_done: bool = false


static func fly(source: Node, from: Vector3, at: Foe, blow: HitInfo) -> AnsweringSword:
	var sword: AnsweringSword = AnsweringSword.new()
	sword.foe = at
	sword.hit = blow
	Level.of(source).add_child(sword)
	sword.global_position = from
	return sword


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var blade: MeshInstance3D = BarrierSteel.make_sword()
	blade.scale = Vector3.ONE * 1.4
	add_child(blade)
	Sfx.play(&"slash", -12.0)


func _physics_process(delta: float) -> void:
	_age += delta
	if _is_done:
		if _age > _REST:
			queue_free()
		return
	var goal: Vector3 = foe.get_position() + Vector3.UP * 1.1
	var gap: Vector3 = goal - global_position
	if gap.length() > 0.05:
		_way = gap.normalized()
		global_transform = StormSteel.aim(_way, global_position, 1.0)
	if gap.length() > _SPEED * delta and _age < _LONGEST:
		global_position += _way * _SPEED * delta
		return
	global_position = goal
	_is_done = true
	_age = 0.0
	var flat: Vector3 = RiftSpots.flat(_way).normalized()
	foe.strike(hit, flat)
	SlashFlash.along(Level.of(self), goal, flat + Vector3.DOWN * 0.6, 2.2, SlashFlash.THICKNESS, Schools.School.AEGIS)
	SteelSparks.glint(self, goal, 0.7, 3.0)
