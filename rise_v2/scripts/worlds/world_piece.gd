class_name WorldPiece
extends RefCounted
## One thing that can stand in a world: a house, a mine, a tomb, an island
## with a shrine. A world is a set of pieces and a plan of where they go.
##
## Pieces know nothing about the plan. A piece gets a place, a direction and
## dice, and builds itself inside `radius` meters. So the plan can be dealt by
## hand today and by a generator tomorrow, with the same pieces.
##
##   class_name TombPiece
##   extends WorldPiece
##
##   func _init() -> void:
##       radius = 9.0
##       purpose = Purpose.REWARD
##
##   func shape_ground(shape: WorldShape, spot: Spot) -> void:
##       shape.level(spot.at, radius, 4.0)
##
##   func build(world: WorldFloor, spot: Spot) -> void:
##       world.mason.add_wall(...)
##
## The rules of the game (GAME.md) for a piece: it has a purpose, it can be
## seen for what it is from afar, something in it breaks, and it never stops a
## fast player dead.

## Why a player goes there. A plan deals them out evenly.
enum Purpose { REWARD, FIGHT, MOVEMENT, SECRET, LANDMARK, SCENERY }

## Where a piece stands. `yaw` is the way its front looks: 0 is towards -Z.
class Spot:
	var at: Vector2
	var yaw: float = 0.0
	## Its own dice, so that one piece never changes the luck of the next.
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()

	func _init(place: Vector2, turn: float = 0.0, luck: int = 0) -> void:
		at = place
		yaw = turn
		dice.seed = luck

	## A place given from the middle of the piece, x to the right and z to the
	## back, as a place in the world.
	func out(x: float, z: float) -> Vector2:
		return at + Vector2(x, z).rotated(-yaw)

## The piece stays inside this many meters.
var radius: float = 8.0
var purpose: Purpose = Purpose.SCENERY


## Override. Called for all pieces before the ground is finished: level it,
## dig, paint. The land is smoothed and made walkable before this.
func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, radius * 0.8, radius * 0.6)


## Override. Called when the ground is there. Adds the piece to the world.
func build(_world: WorldFloor, _spot: Spot) -> void:
	pass
