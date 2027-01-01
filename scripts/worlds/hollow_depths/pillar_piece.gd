class_name PillarPiece
extends WorldPiece
## One of the giant pillars that hold the roof of the cavern. It gives cover,
## and the swarm has to come around it.

const HEIGHT: float = 84.0

var _waist: float


func _init(waist: float = 4.0) -> void:
	_waist = waist
	radius = waist * 1.9
	purpose = Purpose.LANDMARK


func shape_ground(_shape: WorldShape, _spot: Spot) -> void:
	pass


func build(world: WorldFloor, spot: Spot) -> void:
	CaveRocks.add_pillar(world, spot.at, _waist, HEIGHT, spot.dice.randi_range(0, 3), spot.dice.randf() * TAU)
	DepthsProps.of(world).strew(DepthsProps.Kind.STUB, spot.at, _waist * 1.7, _waist * 2.1, 7, spot.dice, 0.8, 2.4)
	DepthsProps.of(world).strew(DepthsProps.Kind.CAP, spot.at, _waist * 1.7, _waist * 2.0, 6, spot.dice, 0.3, 0.8)
