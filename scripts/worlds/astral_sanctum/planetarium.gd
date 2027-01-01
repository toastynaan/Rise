class_name Planetarium
extends BreakableWall
## A model of the heavens: planets on arms of gold that turn around a pillar.
## When the pillar breaks, the planets drop and roll away over the swarm.
##
## Its origin is the middle of the pillar's foot.

const _HIGH: float = 6.4
## How far out each planet rides, how high, how fast, and its colour.
const _PLANETS: Array[Array] = [
	[4.6, 4.6, 0.42, Color(0.80, 0.46, 0.60)], [6.8, 5.6, -0.27, Color(0.42, 0.54, 0.90)], [8.8, 6.6, 0.18, Color(0.40, 0.76, 0.76)]]
const _DROP_SECONDS: float = 0.5
const _ROLL_FORCE: float = 21.0

var _arms: Array[Node3D] = []


func _init() -> void:
	size = Vector3(2.0, _HIGH, 2.0)
	break_force = 11.0


func _build_chunk_meshes() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var pillar: MeshBlocks = MeshBlocks.new()
	pillar.add_drum(Vector3.DOWN * 0.4, 1.35, 1.2, 1.0, 8)
	pillar.add_drum(Vector3.UP * 0.6, 0.72, 0.56, _HIGH - 1.4, 8)
	pillar.add_drum(Vector3.UP * (_HIGH - 0.8), 0.56, 1.0, 0.6, 8)
	_add(self, pillar.make(), AstralLook.get_marble(1.0))
	var sun: SphereMesh = SphereMesh.new()
	sun.radius = 0.95
	sun.height = 1.9
	sun.radial_segments = 14
	sun.rings = 7
	_add(self, sun, AstralLook.get_glow(Color(1.0, 0.78, 0.45), 1.2)).position.y = _HIGH + 0.8
	for n in _PLANETS.size():
		_add_arm(_PLANETS[n], n)


func _process(delta: float) -> void:
	for n in _arms.size():
		_arms[n].rotate_y(_PLANETS[n][2] * delta * RuleShifts.world_pace)


func _get_dust_color() -> Color:
	return AstralLook.DUST


func _throw_pieces(origin: Vector3, force: float) -> void:
	set_process(false)
	for child in get_children():
		if child is MeshInstance3D:
			child.hide()
	RockPieces.throw(self, global_position + Vector3.UP * 2.0, 1.5, 9, (global_position - origin).slide(Vector3.UP).normalized() * force * 0.4, AstralLook.get_marble(1.0))
	ForestRemains.scatter(self, global_position, 4.0, 8)
	for n in _arms.size():
		_let_go(_arms[n], _PLANETS[n])


## The planet falls from where it is, and rolls on when it lands.
func _let_go(arm: Node3D, planet: Array) -> void:
	var ball: Node3D = arm.get_node("Ball")
	var place: Vector3 = ball.global_position
	arm.hide()
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or not horde.nav.is_walkable_at(place):
		return
	var boulder: RollingPlanet = RollingPlanet.new()
	boulder.color = planet[3]
	Level.of(self).add_child(boulder)
	boulder.global_position = place - Vector3.UP * RollingBoulder.RADIUS
	boulder.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var tween: Tween = boulder.create_tween()
	tween.tween_property(boulder, "global_position:y", horde.nav.height_at(place), _DROP_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(boulder.push_from.bind(global_position, _ROLL_FORCE))


func _add_arm(planet: Array, n: int) -> void:
	var arm: Node3D = Node3D.new()
	arm.position.y = planet[1]
	arm.rotation.y = n * 2.2
	add_child(arm)
	var rod: MeshBlocks = MeshBlocks.new()
	rod.add_box(Vector3(planet[0] * 0.5, 0.0, 0.0), Vector3(planet[0], 0.16, 0.16))
	_add(arm, rod.make(), AstralLook.get_gold())
	_add(arm, AstralShapes.make_band(planet[0], 0.09, 0.09, 40, [5, 6, 7, 8, 22, 23]), AstralLook.get_gold()).rotation.x = PI * 0.5
	var ball: MeshInstance3D = _add(arm, RockShapes.get_lump(0.35), _make_planet_look(planet[3]))
	ball.name = "Ball"
	ball.position.x = planet[0]
	ball.scale = Vector3.ONE * RollingBoulder.RADIUS * (1.9 - 0.25 * n)
	if n == 1:
		var band: MeshInstance3D = _add(ball, AstralShapes.make_band(0.78, 0.12, 0.03, 28), AstralLook.get_gold())
		band.rotation.x = 1.2


func _make_planet_look(color: Color) -> ShaderMaterial:
	var look: ShaderMaterial = AstralLook.get_marble(1.0).duplicate()
	look.set_shader_parameter("rock_color", color)
	look.set_shader_parameter("dark_color", color.darkened(0.55))
	return look


func _add(parent: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	parent.add_child(part)
	return part
