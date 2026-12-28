class_name CryptProps
extends RefCounted
## The small things of the crypt that break at a touch: gravestones, urns,
## skulls, fences, candles. Every piece hands its own to this script while it
## builds, and in the end finish() makes one SmashField of each kind for the
## whole world. So a thousand of them are a handful of draw calls.
##
##   crypt.props.add(CryptProps.Kind.URN, crypt.on_ground(at), yaw)
##   crypt.props.add_candles(at)

enum Kind { STONE, CROSS, NEEDLE, URN, SKULLS, BONES, FENCE, MOUND }

const _TILT: float = 0.10
## Candles this close to each other go out together.
const _GROUP: float = 7.0

var _world: EternalCrypt
var _places: Array[Array] = []
var _candles: Array[Transform3D] = []


func _init(world: EternalCrypt) -> void:
	_world = world
	for kind in Kind.size():
		_places.append([])


## `yaw` is the way its front looks. With `dice` it leans a little and gets a
## size of its own.
func add(kind: Kind, at: Vector2, yaw: float = 0.0, dice: RandomNumberGenerator = null, scale: float = 1.0) -> void:
	var turn: Basis = Basis(Vector3.UP, yaw)
	if dice != null:
		turn = Basis.from_euler(Vector3(dice.randf_range(-_TILT, _TILT), yaw + dice.randf_range(-_TILT, _TILT), dice.randf_range(-_TILT, _TILT)))
		scale *= dice.randf_range(0.85, 1.2)
	_places[kind].append(Transform3D(turn * Basis.from_scale(Vector3.ONE * scale), _world.on_ground(at)))


## A cluster of candles, and warm ground around it. They mark where to go.
func add_candles(at: Vector2, scale: float = 1.0, above: float = 0.0) -> void:
	var turn: Basis = Basis(Vector3.UP, at.x * 3.1 + at.y) * Basis.from_scale(Vector3.ONE * scale)
	_candles.append(Transform3D(turn, _world.on_ground(at) + Vector3.UP * above))
	_world.shape.paint_disc(WorldShape.WORN, at, 0.9 * scale, 2.6 * scale)


## Makes the fields. Call once, after all pieces have been built.
func finish() -> void:
	_add_field(Kind.STONE, "Gravestones", CryptShapes.get_gravestone(), CryptLook.get_carved(), CryptLook.DUST)
	_add_field(Kind.CROSS, "Crosses", CryptShapes.get_cross(), CryptLook.get_carved(), CryptLook.DUST)
	_add_field(Kind.NEEDLE, "Needles", CryptShapes.get_needle(), CryptLook.get_carved(), CryptLook.DUST)
	_add_field(Kind.URN, "Urns", CryptShapes.get_urn(), CryptLook.get_bronze(), CryptLook.DUST)
	_add_field(Kind.BONES, "Bones", OssuaryShapes.get_bones(), CryptLook.get_bone(), CryptLook.BONE_DUST)
	var fences: SmashField = _add_field(Kind.FENCE, "Fences", CryptShapes.get_fence(), CryptLook.get_iron(), CryptLook.DUST)
	if fences != null:
		fences.touch = 1.4
		fences.chunk_size = 0.22
	var skulls: SmashField = _add_field(Kind.SKULLS, "Skulls", OssuaryShapes.get_skulls(), CryptLook.get_bone(), CryptLook.BONE_DUST)
	if skulls != null:
		skulls.glow_mesh = OssuaryShapes.get_skull_eyes()
		skulls.glow_material = CryptLook.get_iron()
		skulls.chunks = 4
	var mounds: Array[Transform3D] = []
	mounds.assign(_places[Kind.MOUND])
	if not mounds.is_empty():
		_world.add_batch(CryptShapes.get_mound(), CryptLook.get_soil(), mounds)
	_add_candle_field()


func _add_field(kind: Kind, field_name: String, mesh: Mesh, material: Material, dust: Color) -> SmashField:
	if _places[kind].is_empty():
		return null
	var field: SmashField = SmashField.new()
	field.mesh = mesh
	field.material = material
	field.places.assign(_places[kind])
	field.dust_color = dust
	return _world.add(field, field_name) as SmashField


func _add_candle_field() -> void:
	if _candles.is_empty():
		return
	var field: CryptCandles = CryptCandles.new()
	field.mesh = CryptShapes.get_candles()
	field.material = CryptLook.get_wax()
	field.glow_mesh = CryptShapes.get_flames()
	field.glow_material = CryptLook.get_flame()
	field.places = _candles
	field.reach = _GROUP
	_world.add(field, "Candles")
