extends "res://tools/scene_builder.gd"
## Builds scenes/floors/forest.tscn, the first world, and the map of its
## worn paths in resources/forest/paths.res.
##
## Run from the project folder:
##   godot --headless -s tools/build_forest.gd
##
## Running it again replaces the scene. Where things stand is in
## tools/forest_layout.gd, the hills are in tools/forest_hills.gd, and who
## comes when is in tools/forest_run.gd.
## The trees are scattered with a fixed seed, so the forest is always the
## same one.

const Layout: GDScript = preload("res://tools/forest_layout.gd")
const Hills: GDScript = preload("res://tools/forest_hills.gd")
const RunBuilder: GDScript = preload("res://tools/forest_run.gd")

const OUTPUT_PATH: String = "res://scenes/floors/forest.tscn"
const PATHS_FILE: String = "res://resources/forest/paths.res"
const HILLS_FILE: String = "res://resources/forest/hills.res"
const FIRST_MOOD: String = "res://resources/forest/moods/teal_mist.tres"
## A gate that only a key opens. The same as WorldGate.KEY_ONLY, which cannot
## be named here: autoloads do not exist yet when this script is read.
const _KEY_ONLY: int = -1
const CELL: float = 1.5
const HALF: float = 120.0
const _CELLS: int = 160
## One tree stands somewhere in each square of this size, or none does.
const _TREE_GAP: float = 5.0
const _TREE_CHANCE: float = 0.62
const _PATH_WIDTH: float = 3.2
const _MAP_PIXELS: int = 480

var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _clearings: Array[Vector4] = []
var _rocks: PackedVector3Array = PackedVector3Array()
var _map: Node
var _ground: GroundHeights


func _initialize() -> void:
	_build()


func _build() -> void:
	# Wait for startup to finish so autoloads exist when scenes are loaded.
	await process_frame
	_dice.seed = 20261226
	_clearings = Layout.get_clearings()
	_ground = Hills.shape()
	ResourceSaver.save(_ground, HILLS_FILE)
	_ground.take_over_path(HILLS_FILE)
	_root = Node3D.new()
	_root.name = "Forest"
	_make_materials(Color(0.24, 0.25, 0.26), Color(0.2, 0.2, 0.2), Color(0.28, 0.28, 0.29))
	_map = _add_scripted(Node.new(), "WorldMap", "res://scripts/places/world_map.gd")
	_add_scripted(Node.new(), "WorldPaths", "res://scripts/adventurers/world_paths.gd")
	_add_scripted(Node.new(), "SlideTip", "res://scripts/world/slide_tip.gd")

	_add_air()
	_add_land()
	_add_edge()
	_add_bridges()
	_add_grove()
	_add_rooms()
	_add_open_places()
	_add_rocks("Rocks", _rocks, true)
	_add_trees()
	_add_game()
	_save(OUTPUT_PATH)


func _add_game() -> void:
	var horde: Node3D = _add_scene("Horde", "res://scenes/horde/horde.tscn", Vector3.ZERO)
	_root.set_editable_instance(horde, true)
	horde.set("flow_reach", 64)
	horde.set("flow_cells_per_tick", 1000)
	horde.set("straggler_range", 62.0)
	var grid: Node = horde.get_node("NavGrid")
	grid.set("origin", Vector3(-HALF, 0.0, -HALF))
	grid.set("width", _CELLS)
	grid.set("depth", _CELLS)
	grid.set("ground", _ground)
	# A cell rises by up to 0.83 m on the steepest slope.
	grid.set("step_height", 1.1)
	_add_scene("Gore", "res://scenes/gore/gore.tscn", Vector3.ZERO)
	_add_scene("Army", "res://scenes/army/army.tscn", Vector3.ZERO)
	_add_scripted(MultiMeshInstance3D.new(), "XpOrbs", "res://scripts/progression/xp_orbs.gd")
	RunBuilder.build(_root, Layout.ENTRIES, _ground.put(Layout.GROVE + Vector3(0.0, 0.0, -13.0)))
	_place(_add_scripted(Node3D.new(), "Core", "res://scripts/run/arrival_circle.gd"), Layout.ARRIVAL)
	_add_scene("Player", "res://scenes/player/player.tscn", _ground.put(Layout.ARRIVAL))
	_add_scene("Hud", "res://scenes/ui/hud.tscn", Vector3.ZERO)
	_add_scene("DebugHud", "res://scenes/ui/debug_hud.tscn", Vector3.ZERO)


## The light and the mist. Their colours come from a ForestMood, which
## ForestWeather puts on when the floor starts.
func _add_air() -> void:
	_add_mood("res://scripts/run/breach_mood.gd")
	var weather: Node = _add_scripted(Node.new(), "Weather", "res://scripts/forest/forest_weather.gd")
	weather.set("mood", load(FIRST_MOOD))
	weather.set("way_down", _ground.put(Layout.LANDMARK))


func _add_land() -> void:
	var paths: ImageTexture = _draw_paths()
	var ground: Node = _add_scripted(StaticBody3D.new(), "Ground", "res://scripts/forest/forest_ground.gd")
	ground.set("paths", paths)
	ground.set("ground", _ground)
	_add_scripted(Node3D.new(), "River", "res://scripts/forest/river.gd")
	var air: Node = _add_scripted(Node3D.new(), "Air", "res://scripts/forest/forest_air.gd")
	air.set("paths", paths)
	air.set("ground", _ground)


## Red is path and green is trodden ground around a place.
func _draw_paths() -> ImageTexture:
	var image: Image = Image.create(_MAP_PIXELS, _MAP_PIXELS, false, Image.FORMAT_RGB8)
	for y in _MAP_PIXELS:
		for x in _MAP_PIXELS:
			var place: Vector3 = Vector3(x + 0.5, 0.0, y + 0.5) * (HALF * 2.0 / _MAP_PIXELS) - Vector3(HALF, 0.0, HALF)
			var path: float = 1.0 - smoothstep(0.8, _PATH_WIDTH, _get_path_gap(place))
			var bare: float = 0.0
			for clearing in _clearings:
				if clearing.w >= 9.0:
					bare = maxf(bare, 1.0 - smoothstep(0.35, 0.9, _get_gap(place, clearing) / clearing.w))
			image.set_pixel(x, y, Color(path, bare, 0.0))
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	ResourceSaver.save(texture, PATHS_FILE)
	texture.take_over_path(PATHS_FILE)
	return texture


## Cliffs all around. The boxes stop everyone and the rocks are for the eye.
func _add_edge() -> void:
	var edge: float = HALF - 1.5
	for side: float in [-1.0, 1.0]:
		_add_blocker("EdgeX%d" % side, Vector3(side * edge, 0.0, 0.0), Vector3(3.0, 40.0, HALF * 2.0))
		_add_blocker("EdgeZ%d" % side, Vector3(0.0, 0.0, side * edge), Vector3(HALF * 2.0, 40.0, 3.0))
	var cliffs: PackedVector3Array = PackedVector3Array()
	var step: float = -HALF
	while step <= HALF:
		for side: float in [-1.0, 1.0]:
			cliffs.append(Vector3(side * (HALF + 0.5), _dice.randf_range(6.0, 8.5), step))
			cliffs.append(Vector3(step, _dice.randf_range(6.0, 8.5), side * (HALF + 0.5)))
		step += 5.5
	_add_rocks("Cliffs", cliffs, false)


func _add_bridges() -> void:
	for x in Layout.BRIDGES:
		var middle: Vector3 = Vector3(x, 0.0, RiverLine.get_middle(x))
		var length: float = (RiverLine.HALF_WIDTH + 2.5) * 2.0
		_add_box("Bridge%d" % x, middle + Vector3.DOWN * 0.3, Vector3(6.0, 0.7, length), _block_material)
		for side: float in [-1.0, 1.0]:
			_add_box("Rail%d_%d" % [x, side], middle + Vector3(side * 3.4, 0.35, 0.0), Vector3(0.7, 1.1, length), _block_material)
	_add_gate("GreatTree", "tree_crossing", Vector3(Layout.TREE_CROSSING, 0.0, RiverLine.get_middle(Layout.TREE_CROSSING)), "Great Tree", Schools.School.BLADE)
	_add_gate("FrozenRiver", "ice_crossing", Vector3(Layout.ICE_CROSSING, 0.0, RiverLine.get_middle(Layout.ICE_CROSSING)), "Slow Water", Schools.School.FROST)


## The Warden, four stones it can break, and the way down.
func _add_grove() -> void:
	_add_ring(Layout.GROVE, Layout.GROVE_RADIUS, [PI * 0.5], 9.0)
	var index: int = 0
	for corner: Vector2 in [Vector2(-9.0, 7.5), Vector2(9.0, 7.5), Vector2(-9.0, -6.0), Vector2(9.0, -6.0)]:
		index += 1
		var pillar: Node3D = _add_scene("GuardianPillar%d" % index, "res://scenes/props/breakable_wall.tscn", _ground.put(Layout.GROVE + Vector3(corner.x, 0.0, corner.y)))
		pillar.set("size", Vector3(3.0, 5.0, 3.0))
		pillar.set("chunks", Vector3i(3, 6, 3))
		pillar.set("break_force", 24.0)
	_add_scene("SealWarden", "res://scenes/enemies/seal_warden.tscn", _ground.put(Layout.GROVE))
	_place(_add_scripted(Node3D.new(), "ExitSeal", "res://scripts/run/exit_seal.gd"), Layout.GROVE + Vector3(0.0, 0.0, -13.0))
	var landmark: Node3D = _place(_add_scripted(Node3D.new(), "Landmark", "res://scripts/forest/forest_landmark.gd"), Layout.LANDMARK)
	landmark.set("way_down", _ground.put(Layout.GROVE + Vector3(0.0, 0.0, -13.0)))
	_add_glow("GroveLight", _ground.put(Layout.GROVE) + Vector3.UP * 7.0, Color(1.0, 0.60, 0.34))


## The four rooms of rock, each behind something a school opens.
func _add_rooms() -> void:
	var south: Vector3 = Vector3(0.0, 0.0, Layout.ROOM_RADIUS)
	_add_ring(Layout.CRYPT, Layout.ROOM_RADIUS, [PI * 0.5], 6.0)
	var crypt: Node = _add_gate("CryptDoor", "seal_gate", Layout.CRYPT + south, "Crypt", _KEY_ONLY)
	crypt.set("color", Color(0.45, 0.85, 0.95))
	_add_place("CryptGrave", "master_grave", Layout.CRYPT, "Master's Grave", Color(0.5, 0.9, 1.0)).set("strength", 1.6)

	_add_ring(Layout.THORN_GLADE, Layout.ROOM_RADIUS, [PI * 0.5], 6.0)
	_add_gate("Thorns", "thorn_gate", Layout.THORN_GLADE + south, "Thorns", Schools.School.FIRE)
	_add_place("SchoolAltar", "school_altar", Layout.THORN_GLADE, "School Altar", Color(0.75, 0.5, 1.0))

	_add_ring(Layout.BOULDER_CAVE, Layout.ROOM_RADIUS, [PI], 6.0)
	var boulder: Node3D = _add_gate("Boulder", "boulder_gate", Layout.BOULDER_CAVE + Vector3(-Layout.ROOM_RADIUS, 0.0, 0.0), "Boulder", Schools.School.FORCE)
	boulder.rotation.y = PI * 0.5
	_add_chest("BoulderChest", Layout.BOULDER_CAVE)

	_add_ring(Layout.BLOOD_CAVE, Layout.ROOM_RADIUS, [0.0], 6.0)
	var seal: Node3D = _add_gate("BloodSeal", "seal_gate", Layout.BLOOD_CAVE + Vector3(Layout.ROOM_RADIUS, 0.0, 0.0), "Blood Seal", Schools.School.BLOOD)
	seal.rotation.y = PI * 0.5
	_add_chest("BloodChest", Layout.BLOOD_CAVE)


func _add_open_places() -> void:
	for n in Layout.SHRINES.size():
		_add_place("Shrine%d" % (n + 1), "shrine", Layout.SHRINES[n], "Shrine", Color(1.0, 0.78, 0.36))
	_add_place("OpenGrave", "master_grave", Layout.OPEN_GRAVE, "Master's Grave", Color(0.5, 0.9, 1.0))
	_add_place("Forge", "forge", Layout.FORGE, "Forge", Color(1.0, 0.42, 0.12))
	var heart: Node = _add_place("HeartTree", "heart_tree", Layout.HEART_TREE, "Heart Tree", Color(1.0, 0.25, 0.38))
	heart.set("wakes_with", _root.get_node("CryptGrave"))
	for n in Layout.CHESTS.size():
		_add_chest("Chest%d" % (n + 1), Layout.CHESTS[n])


func _add_trees() -> void:
	var places: PackedVector3Array = PackedVector3Array()
	var count: int = int(HALF * 2.0 / _TREE_GAP)
	for row in count:
		for column in count:
			var x: float = (column + _dice.randf_range(0.15, 0.85)) * _TREE_GAP - HALF
			var z: float = (row + _dice.randf_range(0.15, 0.85)) * _TREE_GAP - HALF
			var size: float = _dice.randf_range(0.72, 1.25)
			# On the middle of a grid cell, so that it blocks just that one.
			var place: Vector3 = Vector3((floorf(x / CELL) + 0.5) * CELL, 0.0, (floorf(z / CELL) + 0.5) * CELL)
			if _dice.randf() < _TREE_CHANCE and _is_free(place):
				places.append(Vector3(place.x, size, place.z))
	var trees: Node = _add_scripted(Node3D.new(), "Trees", "res://scripts/forest/forest_trees.gd")
	trees.set("places", places)
	trees.set("ground", _ground)
	print("Trees: ", places.size(), "  rocks: ", _rocks.size())
	_report_ground()


func _report_ground() -> void:
	var highest: float = 0.0
	var steepest: float = 1.0
	var sloped: int = 0
	for x in range(-117, 118, 3):
		for z in range(-117, 118, 3):
			var normal: Vector3 = _ground.get_normal(Vector3(x, 0.0, z))
			highest = maxf(highest, _ground.get_height(Vector3(x, 0.0, z)))
			steepest = minf(steepest, normal.y)
			if normal.y < 0.985:
				sloped += 1
	print("Ground: up to %.1f m high, at most %.0f degrees, %d%% steeper than 10 degrees" % [highest, rad_to_deg(acos(steepest)), sloped * 100 / 6241])


func _is_free(place: Vector3) -> bool:
	if absf(place.x) > HALF - 5.0 or absf(place.z) > HALF - 5.0 or RiverLine.is_in(place, 2.5):
		return false
	if _get_path_gap(place) < _PATH_WIDTH or Layout.hides_landmark(place):
		return false
	for clearing in _clearings:
		if _get_gap(place, clearing) < clearing.w:
			return false
	return true


func _get_gap(place: Vector3, clearing: Vector4) -> float:
	return Vector2(place.x - clearing.x, place.z - clearing.z).length()


## How far a place is from the nearest path.
func _get_path_gap(place: Vector3) -> float:
	var best: float = INF
	for path: Array in Layout.PATHS:
		for n in path.size() - 1:
			best = minf(best, place.distance_to(Geometry3D.get_closest_point_to_segment(place, path[n], path[n + 1])))
	return best


## A ring of rocks around `middle`, with a gap at each angle in `gaps`. A
## rock stands right beside each gap, so a gate of that width shuts it.
func _add_ring(middle: Vector3, radius: float, gaps: Array, gap_width: float) -> void:
	var beside: float = gap_width * 0.5 + CELL
	var places: Dictionary = {}
	for gap: float in gaps:
		var out: Vector3 = Vector3(cos(gap), 0.0, sin(gap))
		var along: Vector3 = Vector3(-out.z, 0.0, out.x)
		for side: float in [-1.0, 1.0]:
			places[_snap(middle + out * radius + along * side * beside)] = true
	var count: int = ceili(TAU * radius / 1.5)
	for n in count:
		var angle: float = TAU * n / count
		var place: Vector3 = _snap(middle + Vector3(cos(angle), 0.0, sin(angle)) * radius)
		if not gaps.any(func(gap: float) -> bool: return _is_in_gap(place - middle, gap, beside)):
			places[place] = true
	for place: Vector3 in places:
		_rocks.append(place)


## `offset` is measured from the middle of the ring.
func _is_in_gap(offset: Vector3, gap: float, beside: float) -> bool:
	var out: Vector3 = Vector3(cos(gap), 0.0, sin(gap))
	return offset.dot(out) > 0.0 and absf(offset.dot(Vector3(-out.z, 0.0, out.x))) < beside - 0.1


func _snap(place: Vector3) -> Vector3:
	return Vector3(roundf(place.x / CELL) * CELL, 3.0, roundf(place.z / CELL) * CELL)


func _add_rocks(node_name: String, places: PackedVector3Array, is_solid: bool) -> void:
	var rocks: Node = _add_scripted(StaticBody3D.new(), node_name, "res://scripts/forest/forest_rocks.gd")
	rocks.set("places", places)
	rocks.set("is_solid", is_solid)
	rocks.set("ground", _ground)


func _add_place(node_name: String, script: String, place: Vector3, title: String, color: Color) -> Node3D:
	var node: Node3D = _place(_add_scripted(Node3D.new(), node_name, "res://scripts/places/%s.gd" % script), place)
	node.set("title", title)
	node.set("color", color)
	return node


func _add_gate(node_name: String, script: String, place: Vector3, title: String, school: int) -> Node3D:
	var node: Node3D = _place(_add_scripted(Node3D.new(), node_name, "res://scripts/places/%s.gd" % script), place)
	node.set("title", title)
	node.set("school", school)
	return node


func _add_chest(node_name: String, place: Vector3) -> void:
	_place(_add_scripted(Node3D.new(), node_name, "res://scripts/run/chest.gd"), place)


func _add_glow(node_name: String, place: Vector3, color: Color) -> void:
	var light: OmniLight3D = OmniLight3D.new()
	light.name = node_name
	light.light_color = color
	light.light_energy = 1.6
	light.omni_range = 24.0
	_own(light)
	light.position = place


## A wall nobody sees.
func _add_blocker(node_name: String, base: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = _add_box(node_name, base + Vector3.UP * size.y * 0.5, size, _wall_material)
	body.get_node("Mesh").free()


## Puts a node on the ground.
func _place(node: Node, place: Vector3) -> Node3D:
	(node as Node3D).position = _ground.put(place)
	return node as Node3D
