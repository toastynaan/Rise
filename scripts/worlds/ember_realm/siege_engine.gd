class_name SiegeEngine
extends BreakableWall
## A catapult that is still loaded. Hit it, and it throws its burning stone
## into the thickest crowd around, then falls apart. A gold ring shows where
## the stone comes down.
##
## Its origin is the middle of its foot. It looks along -Z.

const _BEAM: Vector3 = Vector3(0.42, 0.42, 5.2)
const _SWING_SECONDS: float = 0.30
const _FLIGHT_SECONDS: float = 1.15
const _ARC: float = 13.0
const _NEAR: float = 7.0
const _FAR: float = 42.0
const _REACH: float = 5.5
const _SHARE: float = 1.0
const _BLAST: float = 22.0
const _RING: Color = Color(1.0, 0.80, 0.36)

var _arm: Node3D
var _stone: MeshInstance3D
var _from: Vector3
var _to: Vector3


func _init() -> void:
	size = Vector3(2.8, 3.0, 5.0)
	break_force = 9.0


## The frame and the arm, instead of a grid of chunks.
func _build_chunk_meshes() -> void:
	var frame: MeshBlocks = MeshBlocks.new()
	for side: float in [-1.0, 1.0]:
		frame.add_box(Vector3(side * 1.15, 0.45, 0.0), Vector3(0.38, 0.42, 5.0))
		frame.add_limb(Vector3(side * 1.15, 0.5, -1.5), Vector3(side * 1.0, 2.9, -0.2), 0.20, 0.17, 5)
		frame.add_limb(Vector3(side * 1.15, 0.5, 1.2), Vector3(side * 1.0, 2.9, -0.2), 0.20, 0.17, 5)
		for end: float in [-1.8, 1.8]:
			frame.add_limb(Vector3(side * 1.32, 0.55, end), Vector3(side * 1.62, 0.55, end), 0.60, 0.60, 9)
	frame.add_box(Vector3(0.0, 2.85, -0.2), Vector3(2.5, 0.38, 0.38))
	frame.add_box(Vector3(0.0, 0.5, 2.1), Vector3(2.4, 0.34, 0.34))
	_add(self, frame.make(), EmberLook.get_wood(), Vector3.ZERO)
	_arm = Node3D.new()
	_arm.position = Vector3(0.0, 1.25, -0.5)
	add_child(_arm)
	var arm: MeshBlocks = MeshBlocks.new()
	arm.add_box(Vector3(0.0, 0.0, _BEAM.z * 0.36), _BEAM)
	arm.add_drum(Vector3(0.0, 0.12, _BEAM.z * 0.80), 0.42, 0.72, 0.36, 7)
	_add(_arm, arm.make(), EmberLook.get_iron(), Vector3.ZERO)
	_stone = _add(_arm, RockShapes.get_lump(0.6), EmberLook.get_coals(), Vector3(0.0, 0.85, _BEAM.z * 0.80))
	_stone.scale = Vector3.ONE * 1.35


func _throw_pieces(_origin: Vector3, _force: float) -> void:
	_from = _stone.global_position
	_to = _find_target()
	Telegraph.circle(Level.of(self), _to, _REACH, _SWING_SECONDS + _FLIGHT_SECONDS, _RING)
	var tween: Tween = create_tween()
	tween.tween_property(_arm, "rotation:x", deg_to_rad(105.0), _SWING_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(_let_fly)
	tween.tween_method(_fly, 0.0, 1.0, _FLIGHT_SECONDS)
	tween.tween_callback(_strike)


func _get_dust_color() -> Color:
	return EmberLook.SOOT


func _find_target() -> Vector3:
	var horde: HordeSim = HordeSim.find(self)
	var target: Vector3 = Vector3.INF
	if horde != null and horde.is_running():
		target = horde.bodies.force.find_group(global_position, _NEAR, _FAR)
	if not target.is_finite():
		target = global_position - global_basis.z * _FAR * 0.55
		var player: PlayerController = PlayerController.find(self)
		# Nobody is there to be hit, so it is only a show. Not onto the player.
		if player != null and player.global_position.distance_to(target) < _REACH:
			target -= global_basis.x * _REACH * 2.0
		if horde != null and horde.nav.is_built:
			target.y = maxf(horde.nav.height_at(target), EmberLook.LAVA_LEVEL)
	return target


## The stone leaves the arm, and the frame bursts.
func _let_fly() -> void:
	_from = _stone.global_position
	_stone.reparent(self)
	_stone.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Sfx.play(&"dash", -2.0)
	GameEvents.camera_shake_requested.emit(0.2)
	for child in get_children():
		if child is MeshInstance3D and child != _stone:
			child.hide()
	_arm.hide()
	for n in 9:
		var beam: BoxMesh = BoxMesh.new()
		beam.size = Vector3(0.35, 0.35, randf_range(0.9, 2.0))
		var piece: MeshInstance3D = MeshInstance3D.new()
		piece.mesh = beam
		piece.material_override = EmberLook.get_wood()
		add_child(piece)
		piece.position = Vector3(randf_range(-1.2, 1.2), randf_range(0.4, 2.8), randf_range(-2.2, 2.2))
		piece.rotation.y = randf() * TAU
		WallChunk.launch(piece, global_position, 6.0, chunk_damage)


func _fly(share: float) -> void:
	_stone.global_position = _from.lerp(_to, share) + Vector3.UP * sin(share * PI) * _ARC
	_stone.rotation = Vector3(share * 9.0, share * 4.0, 0.0)


func _strike() -> void:
	_stone.hide()
	FireFx.burst(self, _to + Vector3.UP * 0.6, _REACH)
	DustClouds.puff(self, _to + Vector3.UP, 2.4, EmberLook.ASH_DUST)
	Sfx.play(&"blast")
	GameEvents.camera_shake_requested.emit(0.45)
	Crush.line(self, _to, _to + Vector3.RIGHT * 0.1, _REACH, _SHARE, &"siege_engine", {}, 16.0)
	Destruction.blast(get_tree(), _to + Vector3.UP, _REACH * 0.8, _BLAST)


func _add(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node
