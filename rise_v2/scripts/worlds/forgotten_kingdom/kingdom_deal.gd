class_name KingdomDeal
extends RefCounted
## Deals the pieces of the city over its spots. This is the plan a generator
## will replace one day. What has to be there is dealt evenly over the four
## quarters, so that rewards are spread over the map. Houses fill the rest.
##
##   KingdomDeal.deal(world)

## Spots by quarter: south-west, south-east, north-west, north-east.
const _ROWS_SOUTH: Array[float] = [57.0, 12.0, -15.0]
const _ROWS_NORTH: Array[float] = [-42.0, -70.0, -97.0]
const _INNER: float = 25.0
const _MIDDLE: float = 68.0
const _OUTER: float = 95.0
const _SHRINES: Array[String] = ["Shrine of the Sun", "Shrine of the Crown", "Shrine of the Oath"]
const _GOLD: Color = Color(1.0, 0.78, 0.36)


static func deal(world: ForgottenKingdom) -> void:
	_deal_near(world)
	var quarters: Array[Array] = _get_quarters(world)
	var number: int = world.dice.randi_range(0, 3)
	for piece: WorldPiece in world.shuffled(_get_needed(world)):
		_put(world, piece, quarters[number % 4])
		number += 1
	for quarter in quarters:
		_put(world, WatchtowerPiece.new(), quarter)
		_put(world, PlotPiece.new(), quarter)
	for piece: WorldPiece in [MarketPiece.new(), MarketPiece.new(), SinkholePiece.new(5.4), TemplePiece.new()]:
		_put(world, piece, quarters[number % 4])
		number += 1
	for quarter in quarters:
		while not quarter.is_empty():
			var house: HousePiece = HousePiece.new()
			house.ruin = world.dice.randf_range(0.14, 0.46)
			_put(world, house, quarter)


## A shrine and a chest wait on the terrace below the rim, one on each side of
## the first path.
static func _deal_near(world: ForgottenKingdom) -> void:
	var side: float = 1.0 - 2.0 * world.dice.randi_range(0, 1)
	var temple: TemplePiece = TemplePiece.new()
	temple.shrine = _SHRINES[0]
	world.stand(temple, Vector2(side * 21.0, 56.0), PI * 0.5 * side)
	var house: HousePiece = HousePiece.new()
	house.has_chest = true
	house.ruin = 0.34
	world.stand(house, Vector2(side * -22.0, 56.0), -PI * 0.5 * side)


## What every run has.
static func _get_needed(world: ForgottenKingdom) -> Array:
	var second: TemplePiece = TemplePiece.new()
	second.shrine = _SHRINES[1]
	var third: TemplePiece = TemplePiece.new()
	third.shrine = _SHRINES[2]
	var sealed: VaultPiece = VaultPiece.new(VaultPiece.Kind.LOCKED)
	var guarded: VaultPiece = VaultPiece.new(VaultPiece.Kind.LOCKED)
	var gates: Array = [
		["thorn_gate", "Overgrown Treasury", Schools.School.FIRE], ["boulder_gate", "Buried Treasury", Schools.School.FORCE],
		["seal_gate", "Blood Treasury", Schools.School.BLOOD]]
	var gate: Array = gates[world.dice.randi_range(0, gates.size() - 1)]
	guarded.gate_script = gate[0]
	guarded.gate_title = gate[1]
	guarded.gate_school = gate[2]
	var plain_lane: TrapLanePiece = TrapLanePiece.new()
	plain_lane.has_chest = false
	return [
		second, third, BarracksPiece.new(), GardenPiece.new(), SmithyPiece.new(), sealed, guarded,
		VaultPiece.new(VaultPiece.Kind.HIDDEN), CellarPiece.new(), TrapLanePiece.new(), plain_lane]


static func _get_quarters(world: ForgottenKingdom) -> Array[Array]:
	var quarters: Array[Array] = []
	for rows: Array[float] in [_ROWS_SOUTH, _ROWS_NORTH]:
		for side: float in [-1.0, 1.0]:
			var spots: Array = []
			for z in rows:
				for x: float in [_INNER, _MIDDLE, _OUTER]:
					# The terrace holds the first two places, and the court
					# of the palace reaches far out.
					if x == _INNER and z > 50.0:
						continue
					if x == _INNER and z < -60.0:
						x = 41.0
					spots.append(Vector2(x * side, z))
			quarters.append(world.shuffled(spots))
	return quarters


static func _put(world: ForgottenKingdom, piece: WorldPiece, spots: Array) -> void:
	if spots.is_empty():
		return
	var at: Vector2 = spots.pop_back()
	# Most look to one of the four sides, but nothing stands quite straight.
	var yaw: float = PI * 0.5 * world.dice.randi_range(0, 3) + world.dice.randf_range(-0.07, 0.07)
	world.stand(piece, at, yaw)
