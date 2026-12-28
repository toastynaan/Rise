class_name DepthsProps
extends Node
## The small things of The Hollow Depths that break at a touch. Every piece
## puts its own into this one node, which then draws each kind with one draw
## call for the whole world.
##
##   DepthsProps.of(world).put(DepthsProps.Kind.LAMP, at, yaw)
##
## A lamp also throws a pool of warm light on the ground. The pool goes out
## when the lamp breaks. Pools are decals, which cost far less than lights.

enum Kind { SHARD, CAP, LAMP, CRATE, BARREL, STUB }

const _NAME: String = "DepthsProps"
const _POOL_WIDTH: float = 10.0
const _POOL_PIXELS: int = 128
## The layer that lamp light falls on: the ground, never the player.
const _LIT_LAYER: int = 1 << 9
const _LIT_GROUND: Color = Color(0.60, 0.40, 0.20)

## Where a pool is, and how bright it is.
static var _pool_mask: ImageTexture
static var _pool_light: ImageTexture

var _world: WorldFloor
var _places: Dictionary = {}
var _pools: Array[Decal] = []


## The one of this world. Made when it is first asked for.
static func of(world: WorldFloor) -> DepthsProps:
	var props: DepthsProps = world.get_node_or_null(_NAME) as DepthsProps
	if props == null:
		props = DepthsProps.new()
		props._world = world
		world.add(props, _NAME)
	return props


## Puts one thing on the ground. `above` lifts it, for a thing on a scaffold.
func put(kind: Kind, at: Vector2, yaw: float = 0.0, size: float = 1.0, above: float = 0.0) -> void:
	if _world.shape.is_pit(at, 0.6):
		return
	var place: Transform3D = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), _world.on_ground(at) + Vector3.UP * above)
	_places.get_or_add(kind, [] as Array[Transform3D]).append(place)


## `count` things around a place, between two distances from it.
func strew(kind: Kind, at: Vector2, inner: float, outer: float, count: int, dice: RandomNumberGenerator, least: float = 0.7, most: float = 1.3) -> void:
	for n in count:
		var out: Vector2 = Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(inner, outer)
		put(kind, at + out, dice.randf() * TAU, dice.randf_range(least, most))


## Everything has been put down by now: this runs after all pieces are built.
func _ready() -> void:
	for kind: Kind in _places:
		var field: SmashField = _make_field(kind)
		field.places = _places[kind]
		field.name = Kind.keys()[kind].to_pascal_case()
		add_child(field)
		if kind == Kind.LAMP:
			field.broke.connect(_put_out)
			for place: Transform3D in _places[kind]:
				_add_pool(place)
			for part in _world.get_node("Ground").get_children():
				if part is VisualInstance3D:
					(part as VisualInstance3D).layers |= _LIT_LAYER


func _make_field(kind: Kind) -> SmashField:
	var field: SmashField = SmashField.new()
	match kind:
		Kind.SHARD:
			field.mesh = CaveShapes.get_crystals(5, 5, 1.1)
			field.material = DepthsLook.get_shard_crystal()
			field.dust_color = DepthsLook.TEAL
			field.chunk_size = 0.22
		Kind.CAP:
			field.mesh = PropShapes.make_mushroom_stem()
			field.material = ForestLook.get_flat(Color(0.55, 0.66, 0.66))
			field.glow_mesh = PropShapes.make_mushroom_cap()
			field.glow_material = ForestLook.make_glow(Color(0.10, 0.42, 0.42), 0.5)
			field.dust_color = DepthsLook.MINT
		Kind.LAMP:
			field.mesh = PropShapes.make_lantern_post()
			field.material = DepthsLook.get_wood()
			field.glow_mesh = PropShapes.make_lantern_light()
			field.glow_material = DepthsLook.get_lamp_light()
			field.dust_color = DepthsLook.AMBER
		Kind.CRATE:
			field.mesh = PropShapes.make_crate()
			field.material = DepthsLook.get_wood()
			field.dust_color = Color(0.5, 0.38, 0.26)
			field.chunks = 5
			field.touch = 1.2
		Kind.BARREL:
			field.mesh = MineShapes.get_barrel()
			field.material = DepthsLook.get_wood()
			field.dust_color = Color(0.5, 0.38, 0.26)
			field.chunks = 5
			field.touch = 1.1
		Kind.STUB:
			field.mesh = CaveShapes.get_stub(0)
			field.material = ForestLook.get_rock()
			field.dust_color = Color(0.34, 0.40, 0.46)
	return field


func _add_pool(place: Transform3D) -> void:
	var pool: Decal = Decal.new()
	_draw_pool()
	pool.texture_albedo = _pool_mask
	pool.texture_emission = _pool_light
	pool.modulate = _LIT_GROUND
	pool.emission_energy = 0.34
	pool.albedo_mix = 0.75
	pool.cull_mask = _LIT_LAYER
	pool.size = Vector3(_POOL_WIDTH, 7.0, _POOL_WIDTH)
	# Under the lantern, which hangs beside its post.
	pool.position = place * Vector3(0.88, 0.0, 0.0)
	pool.upper_fade = 0.3
	pool.lower_fade = 0.3
	pool.distance_fade_enabled = true
	pool.distance_fade_begin = 90.0
	pool.distance_fade_length = 20.0
	add_child(pool)
	_pools.append(pool)


func _put_out(place: Vector3) -> void:
	for pool in _pools:
		if pool.position.distance_to(place) < 1.6:
			_pools.erase(pool)
			pool.queue_free()
			return


## Three rings of light with hard, uneven edges.
static func _draw_pool() -> void:
	if _pool_mask != null:
		return
	var mask: Image = Image.create_empty(_POOL_PIXELS, _POOL_PIXELS, true, Image.FORMAT_RGBA8)
	var picture: Image = Image.create_empty(_POOL_PIXELS, _POOL_PIXELS, true, Image.FORMAT_RGBA8)
	var middle: Vector2 = Vector2.ONE * (_POOL_PIXELS - 1) * 0.5
	for y in _POOL_PIXELS:
		for x in _POOL_PIXELS:
			var out: Vector2 = (Vector2(x, y) - middle) / middle.x
			var away: float = out.length() * (1.0 + 0.06 * sin(out.angle() * 5.0) + 0.04 * sin(out.angle() * 9.0 + 1.0))
			var light: float = 0.0
			for ring: Vector2 in [Vector2(0.94, 0.20), Vector2(0.64, 0.25), Vector2(0.34, 0.35)]:
				light += ring.y * (1.0 - smoothstep(ring.x - 0.025, ring.x, away))
			mask.set_pixel(x, y, Color(1.0, 1.0, 1.0, light))
			picture.set_pixel(x, y, Color(light, light, light, 1.0))
	mask.generate_mipmaps()
	picture.generate_mipmaps()
	_pool_mask = ImageTexture.create_from_image(mask)
	_pool_light = ImageTexture.create_from_image(picture)
