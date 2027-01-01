class_name StoneGardenPiece
extends WorldPiece
## A garden under floating stones. A lamp stands below each of them. Whoever
## breaks the lamp, by running through it, lets the stone go a moment later:
## on the crowd that follows.

const _STONES: int = 5


func _init() -> void:
	radius = 11.0
	purpose = Purpose.FIGHT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.paint_disc(WorldShape.VEIN, spot.at, 3.0, 9.0)


func build(world: WorldFloor, spot: Spot) -> void:
	var lamps: Array[Vector2] = []
	var crystals: Array[Vector2] = []
	for n in _STONES:
		var angle: float = TAU * (n + spot.dice.randf_range(-0.2, 0.2)) / _STONES
		var at: Vector2 = spot.out(cos(angle) * 6.6, sin(angle) * 6.6)
		var stone: AstralHangingStone = AstralHangingStone.new()
		stone.size = spot.dice.randf_range(4.2, 6.2)
		stone.height = spot.dice.randf_range(7.5, 11.0)
		world.put(world.add(stone, "AstralHangingStone"), at)
		lamps.append(at)
		for side in 2:
			crystals.append(at + Vector2.from_angle(spot.dice.randf() * TAU) * spot.dice.randf_range(1.8, 3.6))
	var field: SmashField = AstralProps.add_lamps(world, lamps)
	var tree_of: Node = world
	field.broke.connect(func(place: Vector3) -> void: _let_go(tree_of, place))
	AstralProps.add_crystals(world, crystals)


static func _let_go(world: Node, place: Vector3) -> void:
	for node in world.get_tree().get_nodes_in_group(BreakableWall.WALL_GROUP):
		var stone: AstralHangingStone = node as AstralHangingStone
		if stone != null and (stone.global_position - place).slide(Vector3.UP).length() < 1.0:
			stone.drop()
