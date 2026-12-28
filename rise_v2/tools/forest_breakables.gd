extends RefCounted
## Builds everything in the forest that is there to be broken: ruins, great
## rocks, standing stones, the weak walls of the rooms, and the small things
## that break at a touch. Used by tools/build_forest.gd.
##
## Ruins stand on the large spots that hold no place in a run, and great
## rocks on some of ROCK_SITES. Both are dealt out by ForestDealer. The small
## things always stand where they are.

const Layout: GDScript = preload("res://tools/forest_layout.gd")
const Lines: GDScript = preload("res://tools/forest_lines.gd")

const RUIN_FORCE: float = 14.0
const ROCK_FORCE: float = 24.0
const STONE_FORCE: float = 40.0

## Free, fairly level places close to a path, with room for a great rock.
const ROCK_SITES: Array[Vector3] = [
	Vector3(-87, 0, 57), Vector3(60, 0, 74), Vector3(72, 0, -86), Vector3(-28, 0, -53), Vector3(-96, 0, -59),
	Vector3(38, 0, -6), Vector3(-34, 0, 21), Vector3(98, 0, -7), Vector3(46, 0, 33), Vector3(-30, 0, -99),
	Vector3(56, 0, -42), Vector3(-96, 0, 17), Vector3(60, 0, -65), Vector3(-73, 0, 86), Vector3(21, 0, 26),
	Vector3(-60, 0, 15), Vector3(76, 0, -11), Vector3(-72, 0, -18), Vector3(24, 0, 104), Vector3(-67, 0, -68)]
const ROCK_WIDTH: float = 5.0

## Rings of giant mushrooms.
const _MUSHROOMS: Array[Vector3] = [
	Vector3(62, 0, -12), Vector3(-76, 0, 28), Vector3(-84, 0, 90), Vector3(-81, 0, -63), Vector3(51, 0, 81),
	Vector3(91, 0, -80), Vector3(-11, 0, -10), Vector3(-40, 0, -48), Vector3(54, 0, -60), Vector3(12, 0, 47), Vector3(-14, 0, 58)]
const _CRATES: Array[Vector3] = [
	Vector3(-73, 0, 79), Vector3(94, 0, -16), Vector3(-48, 0, -48), Vector3(71, 0, -58), Vector3(85, 0, -3),
	Vector3(-15, 0, -33), Vector3(-10, 0, 20), Vector3(-91, 0, 16)]
const _GRAVEYARDS: Array[Vector3] = [Vector3(-52, 0, -68), Vector3(23, 0, -30), Vector3(-75, 0, 38), Vector3(12, 0, 66)]
## Fences, each from one end to the other. Some run beside a path. Those
## across the end of a slide line are there to be smashed through.
const _FENCES: Array = [
	[Vector3(-8, 0, 84), Vector3(-10, 0, 72)], [Vector3(8, 0, 40), Vector3(7, 0, 26)], [Vector3(-10, 0, 40), Vector3(-9, 0, 28)],
	[Vector3(-3, 0, -18), Vector3(9, 0, -20)],
	[Vector3(-50, 0, 47), Vector3(-41, 0, 45)],
	[Vector3(-54, 0, -26), Vector3(-44, 0, -27)],
	[Vector3(60, 0, 24), Vector3(70, 0, 27)],
	[Vector3(-48, 0, -60), Vector3(-46, 0, -51)],
	[Vector3(12, 0, -55), Vector3(16, 0, -64)],
	[Vector3(-30, 0, 66), Vector3(-42, 0, 80)], [Vector3(-86, 0, 60), Vector3(-87, 0, 44)], [Vector3(-34, 0, 17), Vector3(-46, 0, 17)],
	[Vector3(30, 0, 17), Vector3(42, 0, 19)], [Vector3(66, 0, 62), Vector3(78, 0, 65)], [Vector3(80, 0, -28), Vector3(82, 0, -40)],
	[Vector3(28, 0, -10), Vector3(40, 0, -8)], [Vector3(-85, 0, -26), Vector3(-85, 0, -42)], [Vector3(-20, 0, -66), Vector3(-34, 0, -64)],
	[Vector3(40, 0, -53), Vector3(48, 0, -47)]]

## Lanterns: where the post stands, and which way its arm points. They follow
## the first path to the river, and mark the bridges.
const _LANTERNS: Array = [
	[Vector3(4.6, 0, 88), Vector3(-1, 0, 0)], [Vector3(-8.6, 0, 68), Vector3(1, 0, 0.2)], [Vector3(2.8, 0, 47), Vector3(-1, 0, 0)],
	[Vector3(-3.4, 0, 22), Vector3(1, 0, 0)], [Vector3(-1.8, 0, -6), Vector3(1, 0, 0)], [Vector3(-13, 0, -40), Vector3(1, 0, 0.3)],
	[Vector3(-5, 0, -57), Vector3(1, 0, 0)], [Vector3(-90.5, 0, 14), Vector3(1, 0, 0)], [Vector3(-80, 0, -13), Vector3(-1, 0, 0)],
	[Vector3(86, 0, 21), Vector3(1, 0, 0)], [Vector3(95.8, 0, -6), Vector3(-1, 0, 0)], [Vector3(-48, 0, 73), Vector3(0.6, 0, 1)],
	[Vector3(47, 0, 62), Vector3(1, 0, 0.4)], [Vector3(59, 0, 32), Vector3(0.6, 0, -1)]]

var _root: Node
var _ground: GroundHeights
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _places: PackedVector3Array = PackedVector3Array()
var _kinds: PackedInt32Array = PackedInt32Array()


static func build(root: Node, ground: GroundHeights) -> void:
	var builder: RefCounted = new()
	builder._root = root
	builder._ground = ground
	builder._dice.seed = 20261228
	builder._add_ruins()
	builder._add_rocks()
	builder._add_pillars()
	builder._add_weak_walls()
	builder._add_props()


## An arch with two rows of columns before it and a piece of wall. ForestDeal
## turns each so that the landmark is seen through the arch.
func _add_ruins() -> void:
	for n in ForestDealer.RUINS:
		var ruin: Node3D = Node3D.new()
		ruin.name = "Ruin%d" % (n + 1)
		_root.add_child(ruin)
		ruin.owner = _root
		_add_rock(ruin, "Arch", BreakableRock.Shape.ARCH, Vector3(6.6, 7.0, 1.5), RUIN_FORCE, 12).position = Vector3(0.0, 0.0, -3.0)
		_add_rock(ruin, "Wall", BreakableRock.Shape.WALL, Vector3(5.0, 4.0, 1.2), RUIN_FORCE, 6).position = Vector3(6.8 * (1.0 - 2.0 * (n % 2)), 0.0, -3.6)
		for index in 4 - n % 2:
			var column: Node3D = _add(ruin, StaticBody3D.new(), "Column%d" % (index + 1), "res://scripts/forest/ruin_column.gd")
			column.set("size", Vector3(1.5, 6.2 - 0.6 * ((index + n) % 3), 1.5))
			column.set("break_force", RUIN_FORCE)
			column.position = Vector3(4.2 * (1.0 - 2.0 * (index % 2)), 0.0, 1.6 + 4.4 * floorf(index * 0.5))


func _add_rocks() -> void:
	for n in ForestDealer.ROCKS:
		var width: float = _dice.randf_range(4.0, 5.2)
		_add_rock(_root, "GreatRock%d" % (n + 1), BreakableRock.Shape.LUMP, Vector3(width, _dice.randf_range(3.8, 4.8), width * 0.86), ROCK_FORCE, 24).rotation.y = _dice.randf() * TAU
	for n in ForestDealer.STONES:
		_add_rock(_root, "Stone%d" % (n + 1), BreakableRock.Shape.STONE, Vector3(2.2, _dice.randf_range(7.0, 9.0), 2.0), STONE_FORCE, 60).rotation.y = _dice.randf() * TAU


## The four stones of the grove. The Warden breaks them when it charges.
func _add_pillars() -> void:
	var corners: Array[Vector3] = [Vector3(-9.0, 0.0, 7.5), Vector3(9.0, 0.0, 7.5), Vector3(-9.0, 0.0, -6.0), Vector3(9.0, 0.0, -6.0)]
	for n in corners.size():
		_add_rock(_root, "GuardianPillar%d" % (n + 1), BreakableRock.Shape.STONE, Vector3(3.2, 6.5, 3.2), ROCK_FORCE, 8).position = _ground.put(Layout.GROVE + corners[n])


## One at the back of each room, across from its gate.
func _add_weak_walls() -> void:
	for room in Layout.ROOMS.size():
		var angle: float = Layout.ROOM_GATES[room] * PI * 0.5
		var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var wall: Node3D = _add_rock(_root, "WeakWall%d" % (room + 1), BreakableRock.Shape.WALL, Vector3(6.6, 4.4, 1.5), ROCK_FORCE, 6, "res://scripts/forest/weak_wall.gd")
		wall.position = _ground.put(Layout.ROOMS[room] - out * Layout.ROOM_RADIUS)
		wall.rotation.y = atan2(out.x, out.z)


func _add_props() -> void:
	for fence: Array in _FENCES:
		var count: int = roundi(fence[0].distance_to(fence[1]) / 2.0)
		var way: Vector3 = (fence[1] - fence[0]).normalized()
		for n in count:
			# A few pieces are missing.
			if _dice.randf() < 0.88:
				_add_prop(ForestProps.Kind.FENCE, fence[0].lerp(fence[1], (n + 0.5) / count), atan2(-way.z, way.x) + _dice.randf_range(-0.07, 0.07))
	for ring in _MUSHROOMS:
		for n in 7:
			_add_prop(ForestProps.Kind.MUSHROOM, ring + Vector3.RIGHT.rotated(Vector3.UP, n * 0.9) * _dice.randf_range(1.6, 3.4), _dice.randf() * TAU)
	for pile in _CRATES:
		for n in 5:
			_add_prop(ForestProps.Kind.CRATE, pile + Vector3(_dice.randf_range(-1.9, 1.9), 0.0, _dice.randf_range(-1.9, 1.9)), _dice.randf() * TAU)
	for yard in _GRAVEYARDS:
		for n in 10:
			_add_prop(ForestProps.Kind.GRAVESTONE, yard + Vector3((n % 4) * 2.1 - 3.2, 0.0, floorf(n / 4.0) * 2.5 - 2.5) + Vector3(_dice.randf_range(-0.4, 0.4), 0.0, _dice.randf_range(-0.4, 0.4)), _dice.randf_range(-0.2, 0.2))
	for lantern: Array in _LANTERNS:
		_places.append(Vector3(lantern[0].x, atan2(-lantern[1].z, lantern[1].x), lantern[0].z))
		_kinds.append(ForestProps.Kind.LANTERN)
	var props: Node3D = _add(_root, Node3D.new(), "Props", "res://scripts/forest/forest_props.gd")
	props.set("places", _places)
	props.set("kinds", _kinds)
	props.set("ground", _ground)
	print("Small things to break: ", _places.size())


## Leaves out what would stand in the river or on a spot for a place.
func _add_prop(kind: ForestProps.Kind, place: Vector3, turn: float) -> void:
	if RiverLine.is_in(place, 0.8):
		return
	for spot in Layout.get_clearings():
		if Vector2(place.x - spot.x, place.z - spot.z).length() < spot.w * 0.8:
			return
	_places.append(Vector3(place.x, turn, place.z))
	_kinds.append(kind)


func _add_rock(parent: Node, node_name: String, shape: BreakableRock.Shape, size: Vector3, force: float, find: int, script: String = "res://scripts/forest/breakable_rock.gd") -> Node3D:
	var rock: Node3D = _add(parent, StaticBody3D.new(), node_name, script)
	rock.set("shape", shape)
	rock.set("size", size)
	rock.set("break_force", force)
	rock.set("find", find)
	return rock


func _add(parent: Node, node: Node3D, node_name: String, script: String) -> Node3D:
	node.name = node_name
	node.set_script(load(script))
	parent.add_child(node)
	node.owner = _root
	return node
