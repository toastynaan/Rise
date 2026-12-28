class_name EmberProps
extends RefCounted
## What stands around between the pieces of the Ember Realm: burnt trees,
## obsidian, rocks of basalt, old columns, loose boulders, and bowls of coals
## along the road. Nearly all of it breaks.
##
##   EmberProps.new(world, land).build(road)

const _TREES: int = 66
const _SHARDS: int = 46
const _ROCKS: int = 17
const _COLUMNS: int = 9
const _GREAT_ROCKS: int = 6
const _ARENA_COLUMNS: int = 9
## Boulders wait on the slopes above the first path and on the hill.
const _BOULDERS: Array[Vector2] = [Vector2(-13, 84), Vector2(17, 80), Vector2(-32, 78), Vector2(62, -2), Vector2(88, -26), Vector2(68, 14)]
const _BOWL_GAP: float = 13.0

var _world: WorldFloor
var _land: EmberLand


func _init(world: WorldFloor, land: EmberLand) -> void:
	_world = world
	_land = land


func build(road: PackedVector2Array) -> void:
	_add_bowls(road)
	_add_arena()
	_add_rocks()
	for place in _BOULDERS:
		_world.add_boulder(_land.at(place))
	for at in _world.scatter(_COLUMNS, 22.0, 1.8):
		_world.add_column(at, _world.dice.randf_range(4.5, 7.0), 1.4)
	for at in _world.scatter(_GREAT_ROCKS, 40.0, 3.0):
		_add_great_rock(at)
	_add_trees()
	var shards: Array[Transform3D] = []
	for at in _world.scatter(_SHARDS, 4.0, 0.9):
		shards.append(EmberPiece.place_small(_world, at, _world.dice, 0.7, 1.7))
	EmberPiece.add_shards(_world, shards)


## Warm light leads down the road, on both sides by turns.
func _add_bowls(road: PackedVector2Array) -> void:
	var bowls: Array[Vector2] = []
	var side: float = 1.0
	for n in road.size() - 1:
		var way: Vector2 = (road[n + 1] - road[n]).normalized()
		for step in int(road[n].distance_to(road[n + 1]) / _BOWL_GAP):
			var at: Vector2 = road[n] + way * _BOWL_GAP * (step + 0.5) + way.orthogonal() * side * 3.9
			side = -side
			if not _world.shape.is_pit(at, 2.0) and at.distance_to(_world.arrival) > 9.0 and at.distance_to(_world.guardian_at) > 16.0:
				bowls.append(at)
	EmberPiece.add_braziers(_world, bowls)


## Old columns around the place of the guardian, to be broken in the fight.
func _add_arena() -> void:
	var turn: float = _world.dice.randf() * TAU
	for n in _ARENA_COLUMNS:
		var at: Vector2 = _world.guardian_at + Vector2.from_angle(turn + TAU * n / _ARENA_COLUMNS) * _world.dice.randf_range(18.6, 20.4)
		if absf(at.x) > 6.0:
			_world.add_column(at, _world.dice.randf_range(5.0, 8.0), 1.7)


## Low groups of basalt columns. Solid, but everyone gets around them.
func _add_rocks() -> void:
	var dice: RandomNumberGenerator = _world.dice
	var columns: Array[Transform3D] = []
	# The first view stays free.
	var is_open: Callable = func(at: Vector2) -> bool: return at.distance_to(_world.arrival) > 34.0
	for at in _world.scatter(_ROCKS, 17.0, 3.0, is_open):
		_world.claim(at, 3.2)
		var tall: float = dice.randf_range(1.6, 5.0)
		for n in 6:
			var place: Vector2 = at + Vector2.from_angle(TAU * n / 5.0) * 1.55 * minf(n, 1.0)
			var top: float = tall * dice.randf_range(0.35, 1.0)
			columns.append(Transform3D(Basis.from_scale(Vector3(1.0, top + 2.0, 1.0)), _world.on_ground(place) + Vector3.DOWN * 2.0))
		_world.add_blocker(at, Vector3(3.6, tall * 0.8, 3.6), dice.randf())
	_world.add_batch(EmberShapes.get_hex(), EmberLook.get_bank(), columns)


func _add_great_rock(at: Vector2) -> void:
	var rock: BreakableRock = BreakableRock.new()
	rock.size = Vector3(4.2, 3.4, 3.8) * _world.dice.randf_range(0.9, 1.3)
	rock.break_force = 24.0
	rock.find = 14
	_world.put(_world.add(rock, "GreatRock"), at, _world.dice.randf() * TAU)


func _add_trees() -> void:
	var places: PackedVector2Array = _world.scatter(_TREES, 5.5, 1.0)
	for kind in 3:
		var trees: SmashField = SmashField.new()
		trees.mesh = EmberShapes.get_burnt_tree(kind)
		trees.material = EmberLook.get_wood()
		trees.dust_color = EmberLook.SOOT
		trees.chunk_size = 0.42
		trees.touch = 0.8
		for n in range(kind, places.size(), 3):
			trees.places.append(EmberPiece.place_small(_world, places[n], _world.dice, 0.75, 1.35))
		_world.add(trees, "BurntTrees")
