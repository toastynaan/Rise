class_name EternalCrypt
extends WorldFloor
## Floor 4: a buried city of the dead under a dark vault. This is its plan.
##
## The player comes through the bronze doors in the south, stands above a
## monumental stair, and sees the avenue of the kings run down to the vault
## door in the north, cracked, with fire behind it.
##
## What stays the same: the plateau, the stair, the avenue, the canal of souls
## with its island, the court and the vault door. What the seed deals: which
## tomb stands on which plot, what it holds, which flank has the causeway,
## which bridges stand, which statues have fallen, and the light.
##
## The ground is in CryptLand, the deck of pieces in CryptDeck, and what is
## not a piece in CryptCity.

const _MOODS: Array[CryptMood] = [
	preload("res://resources/worlds/eternal_crypt/mist_hour.tres"),
	preload("res://resources/worlds/eternal_crypt/candle_vigil.tres")]
const _GROUND: Shader = preload("res://shaders/eternal_crypt_ground.gdshader")
## Plots for pieces on the flank with the causeway: x, z and how wide the
## piece may be. x counts away from the avenue.
const _PLOTS_HARD: Array[Vector3] = [
	Vector3(43, 63, 13), Vector3(70, 53, 12), Vector3(100, 98, 13), Vector3(33, 28, 12), Vector3(62, 24, 13), Vector3(93, 19, 13)]
const _PLOTS_EASY: Array[Vector3] = [
	Vector3(31, 61, 12), Vector3(75, 60, 13), Vector3(78, 91, 14), Vector3(33, 28, 12), Vector3(72, 15, 13), Vector3(102, 22, 12)]
## Plots on both sides, beyond the canal.
const _PLOTS_NORTH: Array[Vector3] = [
	Vector3(33, -38, 12), Vector3(67, -35, 13), Vector3(98, -36, 14), Vector3(43, -72, 12), Vector3(75, -66, 13), Vector3(104, -67, 11),
	Vector3(43, -102, 11), Vector3(74, -98, 13), Vector3(104, -98, 11)]
const _KING_ROWS: Array[float] = [41.0, 27.0, 13.0, -36.0, -49.0]
const _KING_X: float = 11.0
## Lanes from the avenue to the walls.
const _LANES: Array[float] = [44.0, 2.0, -24.0, -54.0, -84.0]
## Bridges over the canal, on each side.
const _BRIDGES: Array[float] = [33.0, 72.0, 104.0]

var crypt_mood: CryptMood
var land: CryptLand = CryptLand.new()
var props: CryptProps
## Unbreakable blocks of all pieces, drawn together.
var stones: StoneSet = StoneSet.new()
## How many places of each kind there are. See CryptPiece.
var gifts_given: Dictionary = {}


func _plan() -> void:
	floor_time = 560.0
	crypt_mood = _MOODS[dice.randi_range(0, _MOODS.size() - 1)]
	mood = crypt_mood
	props = CryptProps.new(self)
	mason.dust_color = CryptLook.DUST
	arrival = Vector2(0.0, 88.0)
	guardian_at = Vector2(0.0, CryptLand.COURT_Z)
	way_down = Vector2(0.0, -99.0)
	entries = PackedVector2Array([Vector2(-111.0, 2.0), Vector2(111.0, 2.0), Vector2(-58.0, -112.0), Vector2(58.0, -112.0)])
	land.side = [-1.0, 1.0][dice.randi_range(0, 1)]
	land.shape_land(shape, dice)
	_claim_ways()
	_open_bridges()
	_line_avenue()
	_deal_plots()


## The ways that stay open, and their paint.
func _claim_ways() -> void:
	claim_line(Vector2(0.0, 112.0), way_down, CryptLand.AVENUE_HALF)
	claim(guardian_at, 24.0)
	claim(Vector2(0.0, CryptLand.CANAL_Z), CryptLand.MOAT + 1.5)
	claim_line(Vector2(-14.0, 101.0), Vector2(14.0, 101.0), 19.0)
	claim(land.get_treasury(), CryptLand.TREASURY_RADIUS + 3.0)
	claim_line(land.get_treasury(), land.get_treasury_foot(), 5.0)
	for part in land.get_causeway_parts():
		claim_line(Vector2(part[0].x, part[0].z), Vector2(part[1].x, part[1].z), CryptLand.CAUSEWAY_HALF + 2.0)
	for n in CryptLand.RAMP.size() - 1:
		var from: Vector3 = land.to_side(CryptLand.RAMP[n], -land.side)
		var to: Vector3 = land.to_side(CryptLand.RAMP[n + 1], -land.side)
		claim_line(Vector2(from.x, from.z), Vector2(to.x, to.z), CryptLand.RAMP_HALF + 1.5)
		shape.paint_line(WorldShape.PATH, Vector2(from.x, from.z), Vector2(to.x, to.z), 2.4, 4.4)
	var lane: Vector2 = Vector2(-land.side * 50.0, 44.0)
	claim_line(lane, Vector2(lane.x, -24.0), 3.5)
	shape.paint_line(WorldShape.PATH, lane, Vector2(lane.x, -24.0), 1.4, 3.4)
	shape.paint_line(WorldShape.PATH, Vector2(0.0, 108.0), Vector2(0.0, -104.0), 5.0, 6.4)
	shape.paint_disc(WorldShape.PATH, Vector2(0.0, CryptLand.CANAL_Z), 8.0, 10.0)
	shape.paint_disc(WorldShape.PATH, guardian_at, 15.0, 18.0)
	for z: float in _LANES:
		shape.paint_line(WorldShape.PATH, Vector2(-112.0, z), Vector2(112.0, z), 0.9, 2.8)


## On each side of the avenue one bridge has fallen, and leaves a jump.
func _open_bridges() -> void:
	for flank: float in [-1.0, 1.0]:
		var fallen: int = dice.randi_range(0, _BRIDGES.size() - 1)
		for n in _BRIDGES.size():
			if n != fallen:
				land.add_bridge(shape, _BRIDGES[n] * flank, 2.4)
				shape.paint_line(WorldShape.PATH, Vector2(_BRIDGES[n] * flank, 0.0), Vector2(_BRIDGES[n] * flank, -21.0), 1.6, 3.2)


func _line_avenue() -> void:
	for z in _KING_ROWS:
		for flank: float in [-1.0, 1.0]:
			stand(KingPiece.new(), Vector2(flank * _KING_X, z), flank * PI * 0.5)
	for flank: float in [-1.0, 1.0]:
		stand(KingPiece.new().crown(), Vector2(flank * 6.6, CryptLand.CANAL_Z), flank * PI * 0.5)
	# Gates to the quarters on both sides. None stands on the avenue itself, or
	# it would hide the vault door from the arrival.
	for z: float in [44.0, -24.0]:
		for flank: float in [-1.0, 1.0]:
			stand(PortalPiece.new(), Vector2(flank * 19.0, z), flank * PI * 0.5)


func _deal_plots() -> void:
	var plots: Array[Vector3] = []
	for plot in _PLOTS_HARD:
		plots.append(Vector3(plot.x * land.side, plot.y, plot.z))
	for plot in _PLOTS_EASY:
		plots.append(Vector3(plot.x * -land.side, plot.y, plot.z))
	for plot in _PLOTS_NORTH:
		plots.append(plot)
		plots.append(Vector3(-plot.x, plot.y, plot.z))
	var near: Array[Vector3] = [plots[0], plots[_PLOTS_HARD.size()]]
	CryptDeck.new(self).deal(plots, near)


func _finish_shape() -> void:
	land.shape_cliffs(shape)


func _fill() -> void:
	CryptCity.build(self)
	stones.finish(self, "Stones", CryptLook.get_stone())
	props.finish()
	var mist: CryptMist = CryptMist.new()
	mist.ground = ground
	mist.mood = crypt_mood
	mist.share_of = _get_mist
	add(mist, "Mist")


func _add_goal() -> void:
	super()
	VaultGate.build(self)


func set_hazard(filling: WorldHazard) -> void:
	filling.surface = CryptLand.SOULS
	filling.splash_color = CryptLook.SOUL.darkened(0.2)
	filling.material.set_shader_parameter("deep_color", crypt_mood.soul_water.darkened(0.55))
	filling.material.set_shader_parameter("shallow_color", crypt_mood.soul_water)
	filling.material.set_shader_parameter("gleam_color", crypt_mood.soul_gleam)
	filling.material.set_shader_parameter("shine", 0.9)


func set_ground(land_node: WorldGround) -> void:
	land_node.side_material = CryptLook.get_dark()
	land_node.ground_shader = _GROUND


func get_views() -> Dictionary:
	var flank: float = land.side
	return {
		"arrival": [arrival, 0.0, -9.0],
		"behind": [Vector2(0.0, 92.0), 180.0, 8.0],
		"stair": [Vector2(0.0, 58.0), 0.0, -4.0],
		"avenue": [Vector2(3.0, 34.0), 4.0, -4.0],
		"canal": [Vector2(20.0, 2.0), 62.0, -14.0],
		"west": [Vector2(-52.0, 40.0), 28.0, -8.0],
		"east": [Vector2(52.0, -20.0), -60.0, -8.0],
		"causeway": [Vector2(flank * 33.0, 93.6), -flank * 76.0, -10.0],
		"goal": [guardian_at + Vector2(0.0, 26.0), 0.0, 4.0]}


# --- Helpers for the pieces ---


## Something tall that falls the way it is hit. See TombColumn.
func add_tall(mesh: Mesh, size: Vector3, at: Vector2, yaw: float, material: Material, force: float = 12.0, above: float = 0.0, mesh_scale: float = 1.0) -> TombColumn:
	var column: TombColumn = TombColumn.new()
	column.mesh = mesh
	column.size = size
	column.material = material
	column.break_force = force
	column.mesh_scale = mesh_scale
	return put(add(column, "Tall"), at, yaw, above) as TombColumn


func add_lantern(at: Vector2) -> SoulLantern:
	var lantern: SoulLantern = SoulLantern.new()
	lantern.ground = ground
	return put(add(lantern, "SoulLantern"), at) as SoulLantern


## A stone coffin. It breaks at a hard hit.
func add_sarcophagus(at: Vector2, yaw: float, size: Vector3 = Vector3(1.6, 1.35, 3.0)) -> BreakPiece:
	mason.material = CryptLook.get_carved()
	mason.force = 9.0
	return mason.add_piece(at, size, yaw, 0.0, CryptShapes.get_sarcophagus(size))


## Two posts with a pointed arch and a gable over them. Only the posts are
## solid. The top falls when a post breaks.
func add_portal(at: Vector2, width: float, height: float, yaw: float, post: float = 2.0, thickness: float = 2.0) -> Array[BreakPiece]:
	var spot: WorldPiece.Spot = WorldPiece.Spot.new(at, yaw)
	var spring: float = height * 0.56
	mason.material = CryptLook.get_weak_stone()
	mason.force = 14.0
	var size: Vector3 = Vector3(width + post * 2.0, height - spring, thickness)
	var top: BreakPiece = mason.add_piece(at, size, yaw, spring, PortalPiece.get_top(size, post))
	top.collision_layer = 0
	var result: Array[BreakPiece] = [top]
	for side: float in [-1.0, 1.0]:
		var foot: BreakPiece = mason.add_piece(spot.out(side * (width + post) * 0.5, 0.0), Vector3(post, spring + 0.3, thickness), yaw, -0.3)
		top.rest_on(foot)
		result.append(foot)
	return result


## Mist lies on the graves, and thins out on the avenue and in the court.
func _get_mist(at: Vector2) -> float:
	var share: float = lerpf(0.45, 1.0, smoothstep(6.0, 20.0, absf(at.x)))
	share *= lerpf(0.4, 1.0, smoothstep(14.0, 26.0, at.distance_to(guardian_at)))
	if shape.is_pit(at, 1.0):
		return 1.0
	return share
