class_name WorldFloor
extends Node3D
## Base script of every floor below the forest. The whole world is built from
## a seed when the floor loads, so each run gets another one.
##
## A world's scene is one Node3D with a script that extends this one. It
## overrides:
##
##   _plan()   Decides everything and shapes the ground. It sets `mood`,
##             `arrival`, `way_down`, `entries`, calls stand(piece, spot) for
##             each piece, and works on `shape`. Nothing exists yet.
##   _fill()   Adds what is not a piece: the backdrop, scattered props, air.
##
## Take all luck from `dice` (or a Spot's dice), never from randf(), so the
## same seed always gives the same world. The seed is printed. To get a world
## again, start the game with "-- seed=1234 floor=3".
##
## What it makes, in this order:
##
##   <World> (Node3D)       <- the world's script
##   ├── WorldMap, WorldPaths, SlideTip
##   ├── Moon, WorldEnvironment, Weather
##   ├── Ground, Hazard, Remains
##   ├── pieces, and whatever _fill() adds
##   ├── SealWarden, ExitSeal
##   ├── Horde, Gore, Army, XpOrbs
##   ├── Run (Pacing, Parties, LurkerPacks, Elites)
##   └── Core, Player, Hud, DebugHud
##
## Children are added while this node enters the tree. They all become ready
## afterwards, in this order, as if they had been saved in the scene.

const HALF: float = WorldShape.HALF
const CELL: float = WorldShape.CELL
const _WARDEN: String = "res://scenes/enemies/seal_warden.tscn"
const _MOST_LUCK: int = 999999

## The seed of the next world, or -1 for any.
static var next_seed: int = -1

var luck: int = 0
var dice: RandomNumberGenerator = RandomNumberGenerator.new()
var shape: WorldShape = WorldShape.new()
var ground: GroundHeights
var mason: WorldMason

# What _plan() decides. Places are x and z.
var mood: WorldMood = WorldMood.new()
var arrival: Vector2 = Vector2(0.0, 98.0)
## Which way the player looks on arrival, in degrees. 0 is towards -Z.
var arrival_yaw: float = 0.0
## The seal, and where its guardian sleeps. The guardian needs 18 m of open,
## level ground around it.
var way_down: Vector2 = Vector2(0.0, -100.0)
var guardian_at: Vector2 = Vector2(0.0, -84.0)
## Where rival parties come in.
var entries: PackedVector2Array = PackedVector2Array()
var floor_time: float = 540.0
var hazard: WorldHazard.Kind = WorldHazard.Kind.WATER
## True for land that hangs in the air.
var is_floating: bool = false
## Places that are taken: x, z and a radius. See is_free().
var claims: Array[Vector3] = []

var _pieces: Array[Array] = []
var _is_built: bool = false
var _names: Dictionary = {}


static func find(node: Node) -> WorldFloor:
	return Level.of(node) as WorldFloor


func _enter_tree() -> void:
	if _is_built:
		return
	_is_built = true
	luck = _pick_luck()
	dice.seed = luck
	print("World seed: ", luck)
	mason = WorldMason.new(self)
	_plan()
	for entry in _pieces:
		(entry[0] as WorldPiece).shape_ground(shape, entry[1])
	_finish_shape()
	ground = shape.make_ground()
	WorldParts.add_world(self)
	for entry in _pieces:
		(entry[0] as WorldPiece).build(self, entry[1])
	_fill()
	_add_goal()
	WorldParts.add_game(self)


# --- What a world overrides ---


func _plan() -> void:
	pass


## The last changes to the ground, after every piece has shaped its own.
func _finish_shape() -> void:
	pass


func _fill() -> void:
	pass


## The way down. Override to build something around the seal.
func _add_goal() -> void:
	put(add_scene("SealWarden", _WARDEN), guardian_at)
	put(add(ExitSeal.new(), "ExitSeal"), way_down)


## Places for tests/run_floor_views.sh: a name to where the player stands
## (x, z), which way the camera looks and how far it tilts, in degrees.
func get_views() -> Dictionary:
	return {
		"arrival": [arrival, arrival_yaw, -10.0],
		"goal": [guardian_at + Vector2(0.0, 26.0), 0.0, 2.0]}


# --- Planning ---


## Puts a piece into the plan and takes its ground.
func stand(piece: WorldPiece, at: Vector2, yaw: float = 0.0) -> void:
	_pieces.append([piece, WorldPiece.Spot.new(at, yaw, dice.randi())])
	claim(at, piece.radius)


func claim(at: Vector2, radius: float) -> void:
	claims.append(Vector3(at.x, at.y, radius))


## Keeps a way open, for example a path or a slide line.
func claim_line(from: Vector2, to: Vector2, half_width: float) -> void:
	var steps: int = maxi(ceili(from.distance_to(to) / half_width), 1)
	for n in steps + 1:
		claim(from.lerp(to, float(n) / steps), half_width)


## True if nothing has claimed the ground within `radius`, it is on the map
## and there is no pit.
func is_free(at: Vector2, radius: float) -> bool:
	if absf(at.x) > HALF - 5.0 - radius or absf(at.y) > HALF - 5.0 - radius or shape.is_pit(at, radius):
		return false
	for taken in claims:
		if Vector2(taken.x, taken.y).distance_to(at) < taken.z + radius:
			return false
	return true


## Up to `count` free places, spread out evenly, at least `gap` apart. With
## `fits` only those it says yes to. They are not claimed.
func scatter(count: int, gap: float, radius: float = 0.8, fits: Callable = Callable()) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	var squares: Dictionary = {}
	for attempt in count * 12:
		if result.size() >= count:
			break
		var at: Vector2 = Vector2(dice.randf_range(-HALF + 6.0, HALF - 6.0), dice.randf_range(-HALF + 6.0, HALF - 6.0))
		var square: Vector2i = Vector2i((at / gap).floor())
		if _has_near(squares, square, at, gap) or not is_free(at, radius):
			continue
		if fits.is_valid() and not fits.call(at):
			continue
		result.append(at)
		squares.get_or_add(square, PackedVector2Array())
		squares[square].append(at)
	return result


## The list in a random order that follows the seed.
func shuffled(list: Array) -> Array:
	var result: Array = []
	for item in list:
		result.insert(dice.randi_range(0, result.size()), item)
	return result


# --- Building ---


func add(node: Node, node_name: String) -> Node:
	node.name = _get_free_name(node_name)
	add_child(node)
	return node


func add_scene(node_name: String, path: String) -> Node:
	return add((load(path) as PackedScene).instantiate(), node_name)


## Puts a node on the ground. `yaw` is in radians.
func put(node: Node, at: Vector2, yaw: float = 0.0, above: float = 0.0) -> Node3D:
	var spatial: Node3D = node as Node3D
	spatial.position = on_ground(at) + Vector3.UP * above
	spatial.rotation.y = yaw
	return spatial


func on_ground(at: Vector2) -> Vector3:
	return Vector3(at.x, shape.get_height(at), at.y)


## A place that gives something once: "shrine", "master_grave", "forge",
## "school_altar", "heart_tree", or one of the world's own (a full path).
func add_place(script: String, at: Vector2, title: String, color: Color, yaw: float = 0.0) -> WorldPlace:
	var place: WorldPlace = (load(_get_place_path(script)) as GDScript).new()
	place.title = title
	place.color = color
	put(add(place, title.to_pascal_case()), at, yaw)
	return place


## Something in the way that a school or a key opens: "seal_gate",
## "thorn_gate", "boulder_gate". Its front looks along `yaw`. Use
## WorldGate.KEY_ONLY as the school for a key.
func add_gate(script: String, at: Vector2, title: String, school: int, yaw: float = 0.0) -> WorldGate:
	var gate: WorldGate = (load(_get_place_path(script)) as GDScript).new()
	gate.title = title
	gate.school = school
	put(add(gate, title.to_pascal_case()), at, yaw)
	return gate


func add_chest(at: Vector2, above: float = 0.0) -> Chest:
	return put(add(Chest.new(), "Chest"), at, 0.0, above) as Chest


## Force or a fast slide sets it rolling.
func add_boulder(at: Vector2) -> void:
	put(add(RollingBoulder.new(), "Boulder"), at)


## A column that falls the way it is hit and breaks what it lands on.
func add_column(at: Vector2, height: float = 6.0, width: float = 1.4) -> RuinColumn:
	var column: RuinColumn = RuinColumn.new()
	column.size = Vector3(width, height, width)
	return put(add(column, "Column"), at) as RuinColumn


## A solid box nobody sees. `size.y` is up from the ground.
func add_blocker(at: Vector2, size: Vector3, yaw: float = 0.0) -> StaticBody3D:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = box
	collider.position.y = size.y * 0.5
	var body: StaticBody3D = StaticBody3D.new()
	body.add_child(collider)
	return put(add(body, "Blocker"), at, yaw) as StaticBody3D


## Something to look at that nobody bumps into.
func add_mesh(mesh: Mesh, material: Material, place: Vector3, turn: Vector3 = Vector3.ZERO, casts_shadow: bool = true) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = place
	node.rotation = turn
	if not casts_shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return add(node, "Mesh") as MeshInstance3D


## Many of the same mesh in one draw call.
func add_batch(mesh: Mesh, material: Material, transforms: Array[Transform3D], casts_shadow: bool = true) -> MultiMeshInstance3D:
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for n in transforms.size():
		batch.set_instance_transform(n, transforms[n])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = material
	if not casts_shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return add(node, "Batch") as MultiMeshInstance3D


## Lights are dear: keep to about 25 in a world, and give each a short reach.
func add_light(place: Vector3, color: Color, energy: float = 2.0, reach: float = 12.0) -> OmniLight3D:
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = place
	light.distance_fade_enabled = true
	light.distance_fade_begin = 55.0
	light.distance_fade_length = 15.0
	return add(light, "Light") as OmniLight3D


# --- The parts every world has ---


## Override to change the ground's node before it is drawn.
func set_ground(_land: WorldGround) -> void:
	pass


## Override to set the surface, the harm and the colours of the liquid.
func set_hazard(_filling: WorldHazard) -> void:
	pass


func _pick_luck() -> int:
	var luck_now: int = next_seed
	next_seed = -1
	if luck_now >= 0:
		return luck_now
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("seed="):
			return int(argument.trim_prefix("seed="))
	return randi_range(0, _MOST_LUCK)


func _has_near(squares: Dictionary, square: Vector2i, at: Vector2, gap: float) -> bool:
	for x in range(-1, 2):
		for z in range(-1, 2):
			for other: Vector2 in squares.get(square + Vector2i(x, z), PackedVector2Array()):
				if other.distance_to(at) < gap:
					return true
	return false


func _get_place_path(script: String) -> String:
	if script.begins_with("res://"):
		return script
	return "res://scripts/places/%s.gd" % script


## Add_child would rename a second "Chest" to something unreadable.
func _get_free_name(wanted: String) -> String:
	var count: int = _names.get(wanted, 0) + 1
	_names[wanted] = count
	if count == 1:
		return wanted
	return "%s%d" % [wanted, count]
