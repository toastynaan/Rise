class_name FallingStar
extends Node3D
## One star that falls: a mark on the ground, a streak of light, a blow that
## hurts everyone in the circle and breaks what stands there. It leaves
## stardust, which is experience. Made with FallingStar.drop().

const _WARNING: float = 1.35
const _FALL: float = 0.42
const _RADIUS: float = 3.0
const _FROM: Vector3 = Vector3(9.0, 44.0, -15.0)
## Before the floor's own scale for bosses.
const _DAMAGE: float = 9.0
const _CRUSH_SHARE: float = 0.75
const _BREAK_FORCE: float = 16.0
const _DUST: int = 5

static var _trail: Mesh

var _star: Node3D
var _left: float = _WARNING


static func drop(level: Node, place: Vector3) -> void:
	var star: FallingStar = FallingStar.new()
	level.add_child(star)
	star.global_position = place
	Telegraph.circle(level, place, _RADIUS, _WARNING)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_star = Node3D.new()
	_star.position = _FROM
	_star.visible = false
	add_child(_star)
	_add_part(AstralShapes.get_star(), AstralLook.get_glow(Color(1.0, 0.90, 0.78), 2.2)).scale = Vector3.ONE * 2.4
	var tail: MeshInstance3D = _add_part(_get_trail(), AstralLook.get_glow(Color(0.86, 0.70, 1.0), 1.5))
	tail.basis = Basis(Quaternion(Vector3.UP, _FROM.normalized()))


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left < _FALL:
		_star.visible = true
		_star.position = _FROM * clampf(_left / _FALL, 0.0, 1.0)
	if _left <= 0.0:
		_strike()
		queue_free()


func _strike() -> void:
	var place: Vector3 = global_position
	EnemyAttacks.hit_circle(self, place, _RADIUS, _DAMAGE, 2.5)
	Crush.line(self, place, place, _RADIUS, _CRUSH_SHARE, &"falling_star", {}, 12.0)
	Destruction.blast(get_tree(), place + Vector3.UP * 0.5, _RADIUS, _BREAK_FORCE)
	RockPieces.throw(self, place + Vector3.UP * 0.6, 0.9, 4, Vector3.ZERO, AstralLook.get_crystal())
	BlastRing.spawn(Level.of(self), place, _RADIUS * 1.4, Color(0.86, 0.80, 1.0))
	DustClouds.puff(self, place + Vector3.UP * 0.5, 1.6, AstralLook.DUST)
	GameEvents.camera_shake_requested.emit(0.16)
	Sfx.play(&"blast", -10.0)
	var orbs: XpOrbs = get_tree().get_first_node_in_group(XpOrbs.GROUP) as XpOrbs
	if orbs != null:
		orbs.add_burst(place, _DUST, 2)


func _add_part(mesh: Mesh, material: Material) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_star.add_child(part)
	return part


static func _get_trail() -> Mesh:
	if _trail == null:
		var blocks: MeshBlocks = MeshBlocks.new()
		blocks.add_drum(Vector3.ZERO, 0.42, 0.02, 15.0, 6)
		_trail = blocks.make()
	return _trail
