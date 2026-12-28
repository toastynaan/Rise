class_name EmberRealm
extends WorldFloor
## Floor 5, the Ember Realm: black plates of basalt between rivers of lava, a
## burning fortress in the middle, and an old gateway full of stars. This is
## the plan. The land is made in EmberLand, the edge of the world in EmberEdge,
## what lies around in EmberProps, and every place is a piece of its own.
##
## What it adds to play is danger from the ground: the lava tide floods low
## places (LavaTide, SurgeBasin), geysers throw everyone (Geyser), and thin
## crust drops into the lava (CrustPlate).
##
## What the seed changes: which hand the world has, which piece stands where
## and which way it looks, the weather, and everything inside the pieces. What
## it never changes: the high shelf at the start, the road through the
## fortress, the gateway at its end, and that a shrine and a chest are close.

const _MOODS: Array[String] = ["red_dusk", "ash_night"]
const _MOOD_PATH: String = "res://resources/worlds/ember_realm/%s.tres"
const _FORTRESS: Vector2 = Vector2(0, -2)
const _GATEWAY: Vector2 = Vector2(0, -107)
const _HILLTOP: Vector2 = Vector2(82, -8)
const _HILLTOP_YAW: float = 117.0
## Where pieces can stand. The two first ones are seen from the first path.
const _FIRST_SPOTS: Array[Vector2] = [Vector2(-28, 58), Vector2(28, 58)]
const _EARLY_SPOTS: Array[Vector2] = [Vector2(-64, 62), Vector2(62, 63)]
const _WIDE_SPOTS: Array[Vector2] = [Vector2(-72, 8), Vector2(-66, -19), Vector2(-42, -74), Vector2(-80, -74), Vector2(47, -84), Vector2(82, -80)]
const _SMALL_SPOTS: Array[Vector2] = [Vector2(-98, -16), Vector2(57, 5), Vector2(-60, -101), Vector2(66, -105)]
const _ROAD: Array[Vector2] = [Vector2(0, 100), Vector2(0, 70), Vector2(0, 42), Vector2(0, 20), Vector2(0, -26), Vector2(-4, -38), Vector2(-4, -58), Vector2(0, -74)]
const _SIDE_ROADS: Array[Array] = [
	[Vector2(0, 45), Vector2(-40, 43), Vector2(-60, 40), Vector2(-60, 20), Vector2(-52, 6), Vector2(-28, 6)],
	[Vector2(0, 45), Vector2(42, 44), Vector2(60, 38), Vector2(60, 18), Vector2(49, 5)],
	[Vector2(-4, -60), Vector2(-34, -58), Vector2(-62, -58)],
	[Vector2(0, -62), Vector2(48, -66), Vector2(88, -63), Vector2(88, -44), Vector2(78, -30)]]
const _ENTRIES: Array[Vector2] = [Vector2(-106, 24), Vector2(-104, -62), Vector2(104, -68), Vector2(98, -104), Vector2(-28, -108)]

var _land: EmberLand
var _side: float = 1.0
var _spots: Dictionary = {}


func _plan() -> void:
	_side = 1.0 - 2.0 * dice.randi_range(0, 1)
	_land = EmberLand.new(shape, _side)
	mood = (load(_MOOD_PATH % _MOODS[dice.randi_range(0, 1)]) as WorldMood).duplicate()
	mood.sun_turn *= _side
	hazard = WorldHazard.Kind.LAVA
	EmberLook.lava_mist = mood.mist_color
	arrival = Vector2(0, 101)
	guardian_at = Vector2(0, -78)
	way_down = Vector2(0, -99)
	for entry in _ENTRIES:
		entries.append(_land.at(entry))
	_land.add_hills(luck)
	_land.dig()
	shape.level(guardian_at, 21.0, 9.0, 1.4)
	shape.level(way_down, 9.0, 6.0, 1.4)
	_add_roads()
	_claim_ways()
	_deal()


func _finish_shape() -> void:
	_land.finish()


func _fill() -> void:
	EmberEdge.new(self, _land).build()
	EmberProps.new(self, _land).build(_get_road())
	put(add(VaultDoor.new(), "VaultDoor"), Vector2(0, 111.5))
	var gateway: GatewayRing = GatewayRing.new()
	gateway.way_down = on_ground(way_down)
	put(add(gateway, "Gateway"), _GATEWAY)
	add(LavaTide.new(), "LavaTide")
	var isle: Vector2 = _land.at(Vector2(EmberLand.ISLE.x, EmberLand.ISLE.z))
	add_chest(isle)
	var arch: ChestArch = ChestArch.new()
	arch.is_great = true
	put(add(arch, "GreatArch"), isle)
	for place: Vector2 in [Vector2(-9, 31), Vector2(-39, 16), Vector2(38, -12), Vector2(-62, -41)]:
		var at: Vector2 = _land.at(place)
		add_light(Vector3(at.x, 3.0, at.y), EmberLook.EMBER, 2.4, 19.0)
	add(WorldMotes.make(Color(1.0, 0.46, 0.14), 70, Vector3(0.5, 1.3, 0.2), 0.055, 2.6, 0.9), "Embers")
	add(WorldMotes.make(Color(0.46, 0.38, 0.48), 90, Vector3(0.7, -0.7, 0.3), 0.075, 0.2, 0.5), "Ash")


func set_hazard(filling: WorldHazard) -> void:
	filling.surface = EmberLook.LAVA_LEVEL
	filling.harm_share = 0.09
	filling.splash_color = EmberLook.EMBER
	EmberLook.paint_lava(filling.material)
	mason.material = EmberLook.get_fort_stone()
	mason.dust_color = EmberLook.ASH_DUST


func set_ground(land: WorldGround) -> void:
	land.side_material = EmberLook.get_bank()


func _ready() -> void:
	var weather: WorldWeather = get_node("Weather")
	weather.sky.set_shader_parameter("volcano_way", Vector2(-0.56 * _side, -0.83))


func get_views() -> Dictionary:
	var forge: WorldPiece.Spot = _spots["GiantForgePiece"]
	var geysers: WorldPiece.Spot = _spots["GeyserFieldPiece"]
	var yard: WorldPiece.Spot = _spots["SiegeYardPiece"]
	var crust: WorldPiece.Spot = _spots["CrustFieldPiece"]
	var basin: WorldPiece.Spot = _spots["SurgeBasinPiece"]
	return {
		"arrival": [arrival, 0.0, -10.0],
		"vault": [Vector2(4, 97), 172.0, 2.0],
		"rim": [Vector2(0, 92), 0.0, -14.0],
		"bridge": [Vector2(2, 44), 0.0, -9.0],
		"fortress": [Vector2(-1.5, 10), -8.0 * _side, 2.0],
		"forge": [forge.out(0.0, -12.0), rad_to_deg(forge.yaw) + 180.0, -2.0],
		"yard": [yard.out(1.0, -13.0), rad_to_deg(yard.yaw) + 180.0, -4.0],
		"geysers": [geysers.out(3.0, 13.0), rad_to_deg(geysers.yaw), -8.0],
		"crust": [crust.out(0.0, -14.0), rad_to_deg(crust.yaw) + 180.0, -14.0],
		"basin": [basin.out(0.0, -13.0), rad_to_deg(basin.yaw) + 180.0, -14.0],
		"hill": [_land.at(Vector2(74, -10)), 62.0 * _side, -14.0],
		"goal": [guardian_at + Vector2(3, 25), 0.0, 4.0]}


# --- The plan ---


## Which piece stands where. The first two spots always hold a shrine and a
## chest, the next two something to play with.
func _deal() -> void:
	const HOLDS: Dictionary = EmberPiece.Gift
	_stand_at(FortressPiece.new(), _FORTRESS, PI * dice.randi_range(0, 1))
	_stand_at(BridgePiece.new(), Vector2(0, 30.5), 0.0)
	_stand_at(BasaltStepsPiece.new(), Vector2(39, 5), PI * 0.5)
	_stand_at(BasaltStepsPiece.new(), Vector2(-63, -41.5), 0.0)
	_stand_at(ObsidianGardenPiece.new(HOLDS.ALTAR), _HILLTOP, deg_to_rad(_HILLTOP_YAW) * _side)
	_deal_over(_FIRST_SPOTS, [ObsidianGardenPiece.new(HOLDS.SHRINE), SurgeBasinPiece.new(HOLDS.CHEST)])
	_deal_over(_EARLY_SPOTS, [GeyserFieldPiece.new(), SiegeYardPiece.new(HOLDS.CHEST)])
	_deal_over(_WIDE_SPOTS, [GiantForgePiece.new(), SiegeYardPiece.new(), CrustFieldPiece.new(HOLDS.CHEST), CrustFieldPiece.new(HOLDS.SHRINE),
		SurgeBasinPiece.new(HOLDS.GRAVE), SurgeBasinPiece.new(HOLDS.SHRINE)])
	var opens_to: int = [Schools.School.FROST, Schools.School.FORCE, Schools.School.BLOOD][dice.randi_range(0, 2)]
	_deal_over(_SMALL_SPOTS, [SealedCourtPiece.new(HOLDS.CHEST), SealedCourtPiece.new(HOLDS.CHEST, opens_to), ObsidianGardenPiece.new(HOLDS.NONE), GeyserFieldPiece.new()])


func _deal_over(places: Array[Vector2], pieces: Array) -> void:
	var order: Array = shuffled(pieces)
	for n in places.size():
		var at: Vector2 = _land.at(places[n])
		var road: Vector2 = _get_nearest_road(at)
		shape.paint_line(WorldShape.PATH, at, road, 1.0, 2.7)
		# The front looks to the road, more or less.
		_stand_at(order[n], places[n], atan2(at.x - road.x, at.y - road.y) + dice.randf_range(-0.35, 0.35))


func _stand_at(piece: WorldPiece, place: Vector2, yaw: float) -> void:
	stand(piece, _land.at(place), yaw)
	var kind: String = (piece.get_script() as Script).get_global_name()
	if not _spots.has(kind):
		_spots[kind] = _pieces[-1][1]


func _get_road() -> PackedVector2Array:
	var road: PackedVector2Array = PackedVector2Array()
	for place in _ROAD:
		road.append(_land.at(place))
	return road


func _add_roads() -> void:
	var road: PackedVector2Array = _get_road()
	for n in road.size() - 1:
		shape.paint_line(WorldShape.PATH, road[n], road[n + 1], 1.6, 3.8)
	for way: Array in _SIDE_ROADS:
		for n in way.size() - 1:
			shape.paint_line(WorldShape.PATH, _land.at(way[n]), _land.at(way[n + 1]), 1.0, 2.7)
	shape.paint_disc(WorldShape.PATH, guardian_at, 13.0, 17.0)
	shape.paint_disc(WorldShape.PATH, arrival, 5.0, 8.5)


func _get_nearest_road(at: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	for way: Array in _SIDE_ROADS + [_ROAD]:
		for n in way.size() - 1:
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(at, _land.at(way[n]), _land.at(way[n + 1]))
			if near.distance_to(at) < best.distance_to(at):
				best = near
	return best


## Nothing is scattered over the roads, the slide lines and the arena.
func _claim_ways() -> void:
	claim(arrival, 11.0)
	claim(guardian_at, 21.0)
	claim(way_down, 9.0)
	for entry in entries:
		claim(entry, 4.0)
	for way: Array in _SIDE_ROADS + [_ROAD]:
		for n in way.size() - 1:
			claim_line(_land.at(way[n]), _land.at(way[n + 1]), 3.4)
	for line: Array[Vector3] in [EmberLand.FIRST_RUN, EmberLand.CLIFF_RUN, EmberLand.STAR_RUN, EmberLand.SEA_LEAP]:
		for n in line.size() - 1:
			claim_line(_land.at(Vector2(line[n].x, line[n].z)), _land.at(Vector2(line[n + 1].x, line[n + 1].z)), 5.5)
	claim(_land.at(Vector2(-90, 2)), 8.0)
