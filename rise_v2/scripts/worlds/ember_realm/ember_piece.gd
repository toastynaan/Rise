class_name EmberPiece
extends WorldPiece
## Base of the pieces of the Ember Realm: what several of them put up. A piece
## can hold a gift, so that the same piece is once worth a shrine and once a
## chest. The plan decides which.

enum Gift { NONE, CHEST, SHRINE, GRAVE, ALTAR }

const _SHRINE: Color = Color(1.0, 0.80, 0.42)
const _GRAVE: Color = Color(0.80, 0.72, 1.0)
const _ALTAR: Color = Color(1.0, 0.56, 0.32)
const _SPILL: float = 2.6

var gift: Gift = Gift.NONE


func add_gift(world: WorldFloor, at: Vector2, yaw: float = 0.0) -> void:
	match gift:
		Gift.CHEST:
			world.add_chest(at)
		Gift.SHRINE:
			world.add_place("shrine", at, "Ember Shrine", _SHRINE, yaw)
		Gift.GRAVE:
			world.add_place("master_grave", at, "Grave of the Ashen Master", _GRAVE, yaw)
		Gift.ALTAR:
			world.add_place("school_altar", at, "Altar of the First Fire", _ALTAR, yaw)


func add_kegs(world: WorldFloor, places: Array[Vector2]) -> void:
	var kegs: PowderKegs = PowderKegs.new()
	for at in places:
		kegs.places.append(_stand(world, at, 1.0))
	world.add(kegs, "Kegs")


## Bowls of coals. They show the way, and spill over who stands by.
static func add_braziers(world: WorldFloor, places: Array[Vector2]) -> void:
	var bowls: SmashField = SmashField.new()
	bowls.mesh = EmberShapes.get_brazier()
	bowls.material = EmberLook.get_iron()
	bowls.glow_mesh = EmberShapes.get_brazier_coals()
	bowls.glow_material = EmberLook.get_coals()
	bowls.dust_color = EmberLook.EMBER
	for at in places:
		bowls.places.append(_stand(world, at, 1.0))
	world.add(bowls, "Braziers")
	bowls.broke.connect(func(place: Vector3) -> void: _spill(bowls, place))


static func add_shards(world: WorldFloor, places: Array[Transform3D]) -> void:
	var shards: SmashField = SmashField.new()
	shards.mesh = EmberShapes.get_shards()
	shards.material = EmberLook.get_obsidian()
	shards.dust_color = Color(0.42, 0.32, 0.55)
	shards.chunks = 4
	shards.chunk_size = 0.3
	shards.places = places
	world.add(shards, "Shards")


static func add_stakes(world: WorldFloor, places: Array[Transform3D]) -> void:
	var stakes: SmashField = SmashField.new()
	stakes.mesh = EmberShapes.get_stakes()
	stakes.material = EmberLook.get_wood()
	stakes.dust_color = EmberLook.SOOT
	stakes.touch = 1.6
	stakes.places = places
	world.add(stakes, "Stakes")


## Something small that stands on the ground, turned by chance.
static func place_small(world: WorldFloor, at: Vector2, dice: RandomNumberGenerator, low: float, high: float) -> Transform3D:
	var size: float = dice.randf_range(low, high)
	return Transform3D(Basis(Vector3.UP, dice.randf() * TAU) * Basis.from_scale(Vector3(size, size * dice.randf_range(0.85, 1.25), size)), world.on_ground(at) + Vector3.DOWN * 0.08)


## A tower of the fortresses, with a crown that falls with it, and fire on top.
func add_burning_tower(world: WorldFloor, at: Vector2, tower_radius: float, height: float, fires: EmberFires) -> void:
	var rows: Array[BreakPiece] = world.mason.add_tower(at, tower_radius, height)
	var top: float = tower_radius * (1.0 - 0.10 * (rows.size() - 1)) * 0.93
	var crown: BreakPiece = world.mason.add_piece(at, Vector3(top * 2.2, height * 0.26, top * 2.2), 0.0, height - 0.3, EmberShapes.make_crown(top, height * 0.30))
	# Everything above a broken part comes down at once, not row after row.
	for n in rows.size():
		crown.rest_on(rows[n])
		for lower in range(0, n - 1):
			rows[n].rest_on(rows[lower])
		if n > 0:
			_light_windows(rows[n])
	var foot: Vector3 = world.on_ground(at)
	for n in 3:
		var out: Vector2 = Vector2.from_angle(TAU * n / 3.0) * top * 0.4
		fires.light(foot + Vector3(out.x, height + 1.0, out.y), top * 1.3, 3.6 + n * 0.9, crown)


## Fire behind the windows. It goes out when that part of the tower breaks.
func _light_windows(part: BreakPiece) -> void:
	var slits: MeshInstance3D = MeshInstance3D.new()
	slits.mesh = EmberShapes.get_slits()
	slits.material_override = EmberLook.get_coals()
	slits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slits.scale = Vector3(part.size.x / 1.8, part.size.y, part.size.x / 1.8)
	part.add_child(slits)
	part.broken.connect(slits.hide)


## The piece of a wall that stands closest to a place.
func find_near(pieces: Array[BreakPiece], at: Vector2) -> BreakPiece:
	var best: BreakPiece = null
	var best_gap: float = INF
	for piece in pieces:
		var gap: float = Vector2(piece.position.x, piece.position.z).distance_to(at)
		if gap < best_gap:
			best_gap = gap
			best = piece
	return best


static func _stand(world: WorldFloor, at: Vector2, size: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, at.x * 2.0 + at.y).scaled(Vector3.ONE * size), world.on_ground(at))


## Coals over the ground: whoever stands there catches fire.
static func _spill(source: Node, place: Vector3) -> void:
	FireFx.burst(source, place + Vector3.UP * 0.6, 1.6)
	var horde: HordeSim = HordeSim.find(source)
	var burn: BurnRules = BurnRules.find(source)
	if horde == null or burn == null:
		return
	for index in horde.query_circle(place, _SPILL):
		burn.ignite(index, 4.0, horde.agents.max_healths[index] * 0.05, &"coals")
