class_name PlacePiece
extends WorldPiece
## A place that gives something once, with a setting around it: a worn floor,
## two lamps and a few shards. The plan says which place.
##
##   PlacePiece.new("shrine", "Shrine of the Deep", color)

var _script: String
var _title: String
var _color: Color


func _init(script: String, title: String, color: Color) -> void:
	radius = 8.5
	purpose = Purpose.REWARD
	_script = script
	_title = title
	_color = color


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, radius * 0.85, 3.0)
	shape.paint_disc(WorldShape.WORN, spot.at, radius * 0.6, radius * 0.95)


func build(world: WorldFloor, spot: Spot) -> void:
	world.add_place(_script, spot.at, _title, _color, spot.yaw)
	var props: DepthsProps = DepthsProps.of(world)
	for side: float in [-1.0, 1.0]:
		props.put(DepthsProps.Kind.LAMP, spot.out(side * 5.4, -5.4), spot.yaw + PI * 0.5 * (1.0 - side))
	props.strew(DepthsProps.Kind.SHARD, spot.at, radius * 0.86, radius, 7, spot.dice)
	props.strew(DepthsProps.Kind.STUB, spot.at, radius * 0.86, radius, 5, spot.dice, 0.8, 2.0)
