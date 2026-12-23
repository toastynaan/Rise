class_name FingerMark
extends Node3D
## Pointing Finger, Shadow Assassin's Epic tier: a shadow that stays on an
## enemy for four seconds. Every archer shoots at it and the giants walk
## toward it, because ArmySim.finger points here.
##
## Made in code with FingerMark.place(). It follows its enemy and ends
## early when that enemy dies.

const _TIME: float = 4.0
## A swarm enemy is found again each tick within this distance, because
## its number may change.
const _FOLLOW_REACH: float = 1.4
const _HEIGHT: float = 2.6

var _army: ArmySim
var _boss: BigEnemy
var _is_boss: bool = false
var _time_left: float = _TIME
var _dagger: MeshInstance3D


## Marks the enemy standing at `target`. `boss` is set when it is one.
static func place(army: ArmySim, target: Vector3, boss: BigEnemy) -> void:
	if army.finger != null:
		army.finger.queue_free()
	var mark: FingerMark = FingerMark.new()
	mark._army = army
	mark._boss = boss
	mark._is_boss = boss != null
	army.finger = mark
	army.add_child(mark)
	mark.global_position = target


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var pieces: MeshPieces = MeshPieces.new()
	pieces.glow = 1.0
	pieces.rod(Vector3(0.0, 0.75, 0.0), Vector3(0.0, 0.0, 0.0), 0.12, SummonLooks.GLOW, 0.0)
	pieces.glow = 0.3
	pieces.rod(Vector3(0.0, 1.1, 0.0), Vector3(0.0, 0.75, 0.0), 0.0, SummonLooks.GLOW, 0.12)
	_dagger = MeshInstance3D.new()
	_dagger.mesh = pieces.commit()
	var glowing: ShaderMaterial = ShaderMaterial.new()
	glowing.shader = preload("res://shaders/bone_prop.gdshader")
	_dagger.material_override = glowing
	_dagger.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dagger)
	# A pool of shadow under the target.
	var disc: MeshInstance3D = MeshInstance3D.new()
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = Vector2.ONE * 3.0
	disc.mesh = sheet
	var dark: ShaderMaterial = ShaderMaterial.new()
	dark.shader = preload("res://shaders/shadow_pool.gdshader")
	disc.material_override = dark
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.position.y = 0.09
	add_child(disc)


func _exit_tree() -> void:
	if _army.finger == self:
		_army.finger = null


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0 or not _follow():
		queue_free()


func _process(_delta: float) -> void:
	_dagger.position.y = _HEIGHT + 0.18 * sin(_time_left * 7.0)
	_dagger.rotation.y = _time_left * 3.0


## Returns false once the enemy is gone.
func _follow() -> bool:
	if _is_boss:
		if not is_instance_valid(_boss) or not _boss.is_alive():
			return false
		global_position = _boss.global_position
		return true
	var index: int = _army.horde.find_nearest(global_position, _FOLLOW_REACH)
	if index == -1:
		return false
	global_position = _army.horde.get_agent_position(index)
	return true
