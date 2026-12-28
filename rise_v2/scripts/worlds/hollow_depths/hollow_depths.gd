class_name HollowDepths
extends WorldFloor
## Floor 3, The Hollow Depths: a cavern so large that its roof is only guessed
## at. The player comes down the sunken stair onto a high ledge in the south.
## Terraces step down to a lake and up again to two bronze doors in the north.
##
## This is the plan: the big shape, the ways, and which piece stands on which
## terrace. The shape of the land is in DepthsShape, the ways in DepthsWays, and
## each kind of piece in a script of its own.
##
## What the seed changes: every edge, which side is which (`_side`), where the
## ramps are, where every piece stands, the light, and what waits on the island.

const _MOODS: String = "res://resources/worlds/hollow_depths/"
const _LAKE_WALK: Vector2 = Vector2(39.5, 30.0)
const _DOORS: Vector2 = Vector2(0.0, -108.5)

var cavern: DepthsShape

var _ways: DepthsWays
var _dealer: DepthsDealer
## 1 or -1: the side of the hard slide line. The rift is on the other.
var _side: float = 1.0
var _mesa: Vector2 = Vector2.INF
var _mine: Vector2 = Vector2.INF
var _grotto: Vector2 = Vector2.INF


func _plan() -> void:
	cavern = DepthsShape.new(luck)
	_ways = DepthsWays.new(self)
	_dealer = DepthsDealer.new(self, cavern)
	mood = load(_MOODS + ["still_water.tres", "worm_light.tres"][dice.randi_range(0, 1)])
	_side = [-1.0, 1.0][dice.randi_range(0, 1)]
	arrival = Vector2(0.0, 95.0)
	guardian_at = Vector2(0.0, -76.0)
	way_down = Vector2(0.0, -98.0)
	shape.fill(cavern.get_height)
	shape.dig(cavern.is_lake)
	_shape_main_line()
	_shape_hard_line()
	_shape_rift()
	_cut_ramps()
	_set_entries()
	_deal_pieces()


## Straight ahead from the stair: down the long slope, over a gap in the
## causeway, across the island and up to the doors.
func _shape_main_line() -> void:
	shape.level(arrival, 10.0, 4.0, DepthsShape.HIGH)
	claim(arrival, 10.0)
	claim_line(arrival, Vector2(0.0, 114.0), 8.0)
	_ways.lay_ramp(Vector2(0.0, 86.0), Vector2(0.0, 29.0), 5.0, DepthsShape.HIGH, DepthsShape.BASIN + 0.6)
	shape.fill_line(Vector2(0.0, 8.0), Vector2(0.0, 30.0), 3.4)
	shape.fill_line(Vector2(0.0, -8.0), Vector2(0.0, -30.0), 3.8)
	shape.dig(func(at: Vector2) -> bool: return absf(at.x) < 5.0 and at.y > 14.0 and at.y < 17.0)
	claim_line(Vector2(0.0, 30.0), Vector2(0.0, -30.0), 5.0)
	# Level first: the ramp must meet the finished edge.
	shape.level(guardian_at, 21.0, 4.0, DepthsShape.LOW)
	shape.level_box(Vector2(0.0, -102.0), Vector2(52.0, 14.0), 4.0, DepthsShape.LOW)
	var climb: PackedVector2Array = _ways.cut_ramp(Vector2(0.0, -30.0), Vector2(0.0, -1.0), 5.0)
	claim(guardian_at, 22.0)
	claim_line(Vector2(-22.0, -102.0), Vector2(22.0, -102.0), 8.0)
	_ways.draw(PackedVector2Array([Vector2(0.0, 84.0), Vector2(0.0, 29.0)]), true)
	_ways.draw(PackedVector2Array([Vector2(0.0, 103.0), Vector2(0.0, 84.0)]), false)
	_ways.draw(PackedVector2Array([Vector2(0.0, 13.0), Vector2(0.0, -30.0), climb[0], climb[1], Vector2(0.0, -96.0)]), true)
	shape.paint_disc(WorldShape.WORN, guardian_at, 13.0, 17.0)


## From the high terrace straight down to the lake, over a crack in the ground,
## and with enough speed over 7 m of water to an islet with the great find. A
## jump from a run is too short for it.
func _shape_hard_line() -> void:
	var top: Vector2 = Vector2(_side * 92.0, 6.0)
	var end: Vector2 = Vector2(_side * 37.5, 2.0)
	_ways.lay_ramp(top, end, 4.0, DepthsShape.MIDDLE, DepthsShape.BASIN + 1.0)
	claim(top, 8.0)
	shape.dig_line(PackedVector2Array([Vector2(_side * 62.0, -10.0), Vector2(_side * 61.0, 17.0)]), 2.3)
	claim_line(Vector2(_side * 62.0, -12.0), Vector2(_side * 61.0, 19.0), 5.0)
	shape.dig_line(PackedVector2Array([Vector2(_side * 32.0, -7.0), Vector2(_side * 32.0, 11.0)]), 3.4)
	shape.fill_disc(Vector2(_side * 20.0, 1.0), 7.6)
	shape.fill_line(Vector2(_side * 20.0, 1.0), Vector2(_side * 8.0, 0.0), 2.4)
	shape.level(Vector2(_side * 20.0, 1.0), 6.6, 3.0, DepthsShape.BASIN + 0.6)


## A crack from the wall down to the lake, with water at its foot. Two rope
## bridges cross it, and solid ground near the lake.
func _shape_rift() -> void:
	var bends: PackedVector2Array = PackedVector2Array([Vector2(28.0, 7.0), Vector2(54.0, 18.0), Vector2(82.0, 21.0), Vector2(120.0, 34.0)])
	for n in bends.size():
		bends[n] = Vector2(-_side * bends[n].x, bends[n].y + dice.randf_range(-2.0, 2.0) * signf(n))
	shape.dig_line(bends, 4.0)
	for part in 3:
		claim_line(bends[part], bends[part + 1], 6.0)
	var ford: Vector2 = bends[0].lerp(bends[1], 0.46)
	shape.fill_disc(ford, 5.2)
	for part: int in [1, 2]:
		var at: Vector2 = bends[part].lerp(bends[part + 1], 0.42)
		stand(RopeBridgePiece.new(), at, -(bends[part + 1] - bends[part]).angle())


func _cut_ramps() -> void:
	# From the ledge down to both sides.
	for side: float in [-1.0, 1.0]:
		_ways.cut_ramp(Vector2(side * 12.0, 98.0), Vector2(side, -0.12).normalized())
	# From the lake up to the first terrace, and from there to the second.
	for degrees: float in [-142.0, -38.0, 38.0, 142.0, 188.0 - 90.0 * (1.0 - _side)]:
		var way: Vector2 = Vector2.from_angle(deg_to_rad(degrees + dice.randf_range(-7.0, 7.0)))
		_ways.cut_ramp(way * 38.0, way)
	for degrees: float in [-12.0, 192.0, 52.0, 128.0]:
		var way: Vector2 = Vector2.from_angle(deg_to_rad(degrees + dice.randf_range(-6.0, 6.0)))
		_ways.cut_ramp(way * 62.0, way)
	var walk: PackedVector2Array = PackedVector2Array()
	for n in 25:
		walk.append(Vector2.from_angle(TAU * n / 24.0 + PI * 0.5) * _LAKE_WALK)
	_ways.draw(walk, true, 0.6, 2.2)


func _set_entries() -> void:
	for degrees: float in [-32.0, 212.0, 24.0, 156.0]:
		var way: Vector2 = Vector2.from_angle(deg_to_rad(degrees))
		var at: Vector2 = way * (cavern.get_wall(way) - 7.0)
		entries.append(at)
		claim(at, 5.0)


## The largest first, because they need the most room.
func _deal_pieces() -> void:
	for at: Vector2 in [Vector2(-43.0, 60.0), Vector2(45.0, 56.0)]:
		stand(PillarPiece.new(4.4), at + Vector2(dice.randf_range(-3.0, 3.0), dice.randf_range(-3.0, 3.0)))
	stand(IslandPiece.new("forge", "Drowned Forge", Color(1.0, 0.55, 0.24)), Vector2.ZERO, PI * 0.5 * (1.0 - _side))
	_dealer.deal(PlacePiece.new("shrine", "Shrine of First Light", Color(1.0, 0.80, 0.42)), DepthsShape.LOW, Vector2(22.0 * _side, 58.0))
	_dealer.deal(CampPiece.new(true), DepthsShape.LOW, Vector2(-22.0 * _side, 58.0))
	_mine = _dealer.deal(MinePiece.new(), DepthsShape.LOW)
	_dealer.deal(StoneHallPiece.new(), [DepthsShape.LOW, DepthsShape.MIDDLE][dice.randi_range(0, 1)])
	_grotto = _dealer.deal(MushroomGrottoPiece.new(), DepthsShape.MIDDLE)
	_mesa = _dealer.deal(SpringMesaPiece.new(), DepthsShape.LOW)
	_dealer.deal(CrystalFieldPiece.new(), DepthsShape.LOW)
	_dealer.deal(CrystalFieldPiece.new(), DepthsShape.MIDDLE)
	_dealer.deal(DepthsVaultPiece.new("seal_gate", "Sealed Hollow", WorldGate.KEY_ONLY), DepthsShape.MIDDLE)
	_dealer.deal(DepthsVaultPiece.new("boulder_gate", "Shut Hollow", Schools.School.FORCE), DepthsShape.LOW)
	_dealer.deal(PlacePiece.new("master_grave", "Grave of the Delver", Color(0.55, 0.90, 1.0)), DepthsShape.MIDDLE)
	_dealer.deal(PlacePiece.new("school_altar", "Altar in the Dark", Color(0.72, 0.62, 1.0)), DepthsShape.LOW)
	_dealer.deal(PlacePiece.new("shrine", "Shrine of the Drip", Color(1.0, 0.80, 0.42)), DepthsShape.MIDDLE)
	_dealer.deal(PlacePiece.new("shrine", "Shrine of the Echo", Color(1.0, 0.80, 0.42)), DepthsShape.LOW)
	_dealer.deal(CampPiece.new(false), DepthsShape.MIDDLE)
	for n in 5:
		_dealer.deal(DepthsSpirePiece.new(), [DepthsShape.LOW, DepthsShape.MIDDLE][n % 2])
	for n in 5:
		_dealer.deal(PillarPiece.new(dice.randf_range(3.0, 5.0)), [DepthsShape.MIDDLE, DepthsShape.LOW][n % 2])


func set_hazard(filling: WorldHazard) -> void:
	filling.material.shader = preload("res://shaders/hollow_depths_water.gdshader")
	filling.material.set_shader_parameter("mist_color", mood.mist_color)
	filling.material.set_shader_parameter("high_color", mood.high_color)


func _fill() -> void:
	DepthsLook.set_mood(mood)
	DepthsDressing.build(self, cavern)
	_ways.light_lamps()
	SunkenStair.build(self, Vector2(0.0, 103.5))
	add_chest(Vector2(_side * 20.0, -0.8))
	add_chest(Vector2(_side * 20.0, 2.8))


func _add_goal() -> void:
	super()
	var doors: BronzeDoors = BronzeDoors.new()
	doors.mood = mood
	put(add(doors, "BronzeDoors"), _DOORS)
	for n in 8:
		add_column(guardian_at + Vector2.from_angle(TAU * (n + 0.5) / 8.0) * 19.6, dice.randf_range(7.0, 11.0), 1.7)


func get_views() -> Dictionary:
	return {
		"arrival": [arrival, 0.0, -9.0],
		"slide": [Vector2(0.0, 66.0), 0.0, -14.0],
		"lake": [Vector2(-_side * 11.0, 24.0), _side * 4.0, -10.0],
		"play": [Vector2(-_side * 36.0, 30.0), -_side * 38.0, -12.0],
		"mine": _look_at(_mine, 16.0),
		"grotto": _look_at(_grotto, 12.0),
		"mesa": _look_at(_mesa, 14.0),
		"goal": [guardian_at + Vector2(0.0, 26.0), 0.0, 8.0],
		"back": [Vector2(0.0, 84.0), 180.0, -4.0]}


## A camera place in front of a piece, on ground as high as the piece itself.
func _look_at(at: Vector2, away: float) -> Array:
	var way: Vector2 = at.direction_to(Vector2.ZERO)
	for n in 12:
		var aside: Vector2 = way.rotated(TAU / 12.0 * ceilf(n * 0.5) * (1.0 - 2.0 * (n % 2)))
		if absf(shape.get_height(at + aside * away) - shape.get_height(at)) < 1.5:
			way = aside
			break
	return [at + way * away, rad_to_deg(-((-way).angle() + PI * 0.5)), -8.0]
