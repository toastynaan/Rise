class_name SpringMesaPiece
extends WorldPiece
## A table of rock with a chest on it. A mint bud at its foot throws you up
## there at once. The swarm has to take the ramp that winds around it.

const _RISE: float = 7.0
const _TOP: float = 4.4
const _RAMP_OUT: float = 7.6
const _RAMP_HALF: float = 2.1
const _STEPS: int = 7
## How far the ramp goes around, in radians.
const _TURN: float = 2.2


func _init() -> void:
	radius = 11.5
	purpose = Purpose.REWARD


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, radius * 0.95, 2.5)
	var foot: float = shape.get_height(spot.at)
	for n in _STEPS:
		shape.ramp(_get_ramp(spot, n, foot), _get_ramp(spot, n + 1, foot), _RAMP_HALF, 0.8)
	shape.level(spot.at, _TOP, 1.5, foot + _RISE)
	var end: Vector3 = _get_ramp(spot, _STEPS, foot)
	shape.ramp(end, Vector3(spot.at.x, foot + _RISE, spot.at.y), _RAMP_HALF, 0.6)


func build(world: WorldFloor, spot: Spot) -> void:
	world.add_chest(spot.at)
	var props: DepthsProps = DepthsProps.of(world)
	for n in 3:
		var out: Vector2 = Vector2.from_angle(TAU * n / 3.0 + 0.6) * 3.3
		props.put(DepthsProps.Kind.LAMP, spot.out(out.x, out.y), -out.angle())
	SpringCrystal.stand(world, spot.out(0.0, -_TOP - 4.0), spot.yaw + PI, _RISE + 2.2, 4.6)
	props.strew(DepthsProps.Kind.SHARD, spot.out(0.0, -_TOP - 4.0), 2.4, 4.6, 8, spot.dice)


## The ramp begins beside the front and climbs to the back.
func _get_ramp(spot: Spot, step: int, foot: float) -> Vector3:
	var share: float = float(step) / _STEPS
	var out: Vector2 = Vector2.from_angle(-PI * 0.5 + 0.85 + _TURN * share) * _RAMP_OUT
	var at: Vector2 = spot.out(out.x, out.y)
	return Vector3(at.x, foot + _RISE * share, at.y)
