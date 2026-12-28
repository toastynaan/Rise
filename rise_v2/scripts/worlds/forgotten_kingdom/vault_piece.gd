class_name VaultPiece
extends WorldPiece
## A building without a door and with a chest inside. There are two kinds.
## HIDDEN has one weak wall, and gold light comes out of its cracks: shoot it
## down. LOCKED is of stone that nearly nothing breaks, and a gate shuts it
## that a school or a key opens.

enum Kind { HIDDEN, LOCKED }

var kind: Kind = Kind.HIDDEN
## For LOCKED: the script of the gate, its title and its school.
var gate_script: String = "seal_gate"
var gate_title: String = "Sealed Treasury"
var gate_school: int = WorldGate.KEY_ONLY


func _init(vault_kind: Kind = Kind.HIDDEN) -> void:
	radius = 9.5
	purpose = Purpose.SECRET
	kind = vault_kind


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level_box(spot.at, Vector2(15.0, 15.0), 3.0, NAN, spot.yaw)


func build(world: WorldFloor, spot: Spot) -> void:
	var mason: KingdomMason = KingdomMason.new(world, spot)
	var props: KingdomProps = (world as ForgottenKingdom).props
	mason.force = 22.0
	if kind == Kind.LOCKED:
		mason.force = 40.0
		mason.stone = KingdomLook.get_firm_stone()
	var walls: Array[KingdomWall] = []
	var weak: int = spot.dice.randi_range(0, 1)
	for n in 2:
		var along: float = (n - 0.5) * 4.5
		walls.append(mason.add_wall(along, 4.5, 0, KingdomShapes.Wall.PLAIN))
		walls.append(mason.add_wall(-4.5, along, 1, KingdomShapes.Wall.PLAIN))
		walls.append(mason.add_wall(4.5, along, 1, KingdomShapes.Wall.PLAIN))
		if kind == Kind.LOCKED:
			walls.append(mason.add_wall((n * 2.0 - 1.0) * 3.75, -4.5, 0, KingdomShapes.Wall.PLAIN, KingdomMason.LOW, -0.4, 1.5))
		elif n == weak:
			walls.append(_add_weak_wall(mason, along))
		else:
			walls.append(mason.add_wall(along, -4.5, 0, KingdomShapes.Wall.PLAIN))
	if kind == Kind.LOCKED:
		world.add_gate(gate_script, spot.out(0.0, -4.5), gate_title, gate_school, spot.yaw)
	_add_roof(mason, walls)
	world.add_chest(spot.out(0.0, 1.2))
	props.add_heap(KingdomProps.Kind.URN, spot.out(-2.4, 1.8), 4, 1.2, spot.dice)
	props.add_heap(KingdomProps.Kind.URN, spot.out(2.6, 1.6), 4, 1.2, spot.dice)
	props.add_heap(KingdomProps.Kind.CRATE, spot.out(7.0, -3.0), 3, 1.3, spot.dice)
	props.add_heap(KingdomProps.Kind.MUSHROOM, spot.out(-6.6, 3.0), 4, 1.4, spot.dice)


func _add_weak_wall(mason: KingdomMason, x: float) -> KingdomWall:
	mason.force = 9.0
	# Nothing may hang over the sign.
	mason.ivy = 0.0
	var wall: KingdomWall = mason.add_wall(x, -4.5, 0, KingdomShapes.Wall.PLAIN)
	mason.force = 22.0
	mason.ivy = 0.28
	# The seams are added when the wall enters the tree, which is later.
	wall.hides = true
	return wall


## A flat roof of four slabs with a low step on it.
func _add_roof(mason: KingdomMason, walls: Array[KingdomWall]) -> void:
	for side: float in [-1.0, 1.0]:
		var blocks: MeshBlocks = MeshBlocks.new()
		var size: Vector3 = Vector3(5.2, 1.5, 10.2)
		blocks.add_box(Vector3(0.0, 0.35, 0.0), Vector3(size.x, 0.7, size.z))
		blocks.add_box(Vector3(-side * 0.5, 0.95, 0.0), Vector3(size.x - 1.2, 0.6, size.z - 2.0))
		var mesh: ArrayMesh = blocks.make()
		mesh.surface_set_material(0, mason.stone)
		var slab: KingdomWall = mason.add_part(mesh, size, side * 2.6, 0.0, 0.0, KingdomMason.LOW - 0.05)
		slab.collision_layer = 0
		for wall in walls:
			slab.rest_on(wall)
