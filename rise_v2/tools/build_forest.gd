extends "res://tools/scene_builder.gd"
## Builds scenes/floors/forest.tscn, the first world, and the map of its
## worn paths in resources/forest/paths.res.
##
## Run from the project folder:
##   godot --headless -s tools/build_forest.gd
##
## Running it again replaces the scene. Where things can stand is in
## tools/forest_layout.gd, the hills are in tools/forest_hills.gd, the slide
## lines are in tools/forest_lines.gd, and who comes when is in
## tools/forest_run.gd. What breaks is in tools/forest_breakables.gd, and
## bushes are in tools/forest_undergrowth.gd.
##
## The hills, paths and trees are built here with a fixed seed. What stands
## on the spots is dealt out by ForestDeal when a run starts.

const Layout: GDScript = preload("res://tools/forest_layout.gd")
const Lines: GDScript = preload("res://tools/forest_lines.gd")
const Hills: GDScript = preload("res://tools/forest_hills.gd")
const Views: GDScript = preload("res://tools/forest_views.gd")
const RunBuilder: GDScript = preload("res://tools/forest_run.gd")

const OUTPUT_PATH: String = "res://scenes/floors/forest.tscn"
const PATHS_FILE: String = "res://resources/forest/paths.res"
const SPOTS_FILE: String = "res://resources/forest/spots.tres"
const HILLS_FILE: String = "res://resources/forest/hills.res"
const FIRST_MOOD: String = "res://resources/forest/moods/clear_noon.tres"
## A gate that only a key opens. The same as WorldGate.KEY_ONLY, which cannot
## be named here: autoloads do not exist yet when this script is read.
const _KEY_ONLY: int = -1
const CELL: float = 1.5
## Places are warm: light is where to go. They differ in outline, not in hue.
const _SHRINE: Color = Color(1.0, 0.80, 0.42)
const _GRAVE: Color = Color(1.0, 0.70, 0.46)
const _ALTAR: Color = Color(1.0, 0.86, 0.62)
const _FORGE: Color = Color(1.0, 0.46, 0.16)
const _HEART: Color = Color(1.0, 0.56, 0.36)
const HALF: float = 120.0
const _CELLS: int = 160
## One tree stands somewhere in each square of this size, or none does.
const _TREE_GAP: float = 5.0
const _TREE_CHANCE: float = 0.92
## On slopes steeper than this, in meters up for each meter, only this share of
## the trees stands. It opens lanes to slide down.
const _SLOPE: float = 0.38
const _SLOPE_TREES: float = 0.45
const _PATH_WIDTH: float = 3.2
const _MAP_PIXELS: int = 480

## tools/forest_breakables.gd and tools/forest_undergrowth.gd. Loaded late,
## because what they build needs the autoloads, which do not exist yet when
## this script is read.
var _breakables: GDScript
var _undergrowth: GDScript
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _clearings: Array[Vector4] = []
var _rocks: PackedVector3Array = PackedVector3Array()
## The slide lines, as places every half meter.
var _tracks: Array[PackedVector3Array] = []
var _ground: GroundHeights


func _initialize() -> void:
	_build()


func _build() -> void:
	# Wait for startup to finish so autoloads exist when scenes are loaded.
	await process_frame
	_breakables = load("res://tools/forest_breakables.gd")
	_undergrowth = load("res://tools/forest_undergrowth.gd")
	_dice.seed = 20261226
	# Trees grow on the spots too. ForestDeal takes away those it needs.
	_clearings = Layout.get_fixed_clearings()
	for line: Dictionary in Lines.LINES:
		_tracks.append(Lines.get_track(line))
	_ground = Hills.shape()
	ResourceSaver.save(_ground, HILLS_FILE)
	_ground.take_over_path(HILLS_FILE)
	_root = Node3D.new()
	_root.name = "Forest"
	_make_materials(Color(0.24, 0.25, 0.26), Color(0.2, 0.2, 0.2), Color(0.28, 0.28, 0.29))
	_add_deal()
	_add_scripted(Node.new(), "WorldMap", "res://scripts/places/world_map.gd")
	_add_scripted(Node.new(), "WorldPaths", "res://scripts/adventurers/world_paths.gd")
	_add_scripted(Node.new(), "SlideTip", "res://scripts/world/slide_tip.gd")

	_add_air()
	_add_land()
	_add_edge()
	_add_bridges()
	_add_grove()
	_add_rooms()
	_add_open_places()
	_add_tables()
	_add_boulders()
	_breakables.build(_root, _ground)
	_add_rocks("Rocks", _rocks, true)
	_add_trees()
	_add_game()
	_save(OUTPUT_PATH)


## The first node, so that it works before all others. See ForestDeal.
func _add_deal() -> void:
	var spots: ForestSpots = ForestSpots.new()
	spots.large = PackedVector3Array(Layout.LARGE_SPOTS)
	spots.large_width = Layout.LARGE_WIDTH
	spots.small = PackedVector3Array(Layout.SMALL_SPOTS)
	spots.small_width = Layout.SMALL_WIDTH
	spots.rocks = PackedVector3Array(_breakables.ROCK_SITES)
	spots.rock_width = _breakables.ROCK_WIDTH
	spots.boulders = PackedVector3Array(Layout.BOULDERS)
	spots.entries = PackedVector3Array(Layout.ENTRIES)
	spots.rooms = PackedVector3Array(Layout.ROOMS)
	spots.room_gates = PackedInt32Array(Layout.ROOM_GATES)
	spots.room_radius = Layout.ROOM_RADIUS
	ResourceSaver.save(spots, SPOTS_FILE)
	spots.take_over_path(SPOTS_FILE)
	var deal: Node = _add_scripted(Node.new(), "Deal", "res://scripts/forest/forest_deal.gd")
	deal.set("spots", spots)
	deal.set("ground", _ground)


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
	# A cell rises by up to 0.9 m on the steepest slope, and 1.05 at a ramp.
	grid.set("step_height", 1.1)
	_add_scene("Gore", "res://scenes/gore/gore.tscn", Vector3.ZERO)
	_add_scene("Army", "res://scenes/army/army.tscn", Vector3.ZERO)
	_add_scripted(MultiMeshInstance3D.new(), "XpOrbs", "res://scripts/progression/xp_orbs.gd")
	RunBuilder.build(_root, Layout.ENTRIES, _ground.put(Layout.GROVE + Vector3(0.0, 0.0, -13.0)))
	# Turned so that no stone of the circle stands in the first view.
	_place(_add_scripted(Node3D.new(), "Core", "res://scripts/run/arrival_circle.gd"), Layout.ARRIVAL).rotation.y = deg_to_rad(-10.0)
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
	air.set("ground", _ground)
	var growth: Node = _add_scripted(Node3D.new(), "Growth", "res://scripts/forest/forest_growth.gd")
	growth.set("paths", paths)
	growth.set("ground", _ground)


## Red is path, green is trodden ground around a place and blue is a slide
## line. Each is drawn only where it reaches, which keeps the tool quick.
func _draw_paths() -> ImageTexture:
	var pixels: PackedByteArray = PackedByteArray()
	pixels.resize(_MAP_PIXELS * _MAP_PIXELS * 3)
	for path: Array in Layout.PATHS:
		for n in path.size() - 1:
			_draw_stroke(pixels, 0, path[n], path[n + 1], 0.8, _PATH_WIDTH)
	for clearing in _clearings:
		if clearing.w >= 9.0:
			var middle: Vector3 = Vector3(clearing.x, 0.0, clearing.z)
			_draw_stroke(pixels, 1, middle, middle, clearing.w * 0.35, clearing.w * 0.9)
	for track in _tracks:
		for n in range(0, track.size() - 4, 4):
			_draw_stroke(pixels, 2, track[n].slide(Vector3.UP), track[n + 4].slide(Vector3.UP), 1.6, 4.4)
	var texture: ImageTexture = ImageTexture.create_from_image(Image.create_from_data(_MAP_PIXELS, _MAP_PIXELS, false, Image.FORMAT_RGB8, pixels))
	ResourceSaver.save(texture, PATHS_FILE)
	texture.take_over_path(PATHS_FILE)
	return texture


## Draws a line from `from` to `to` into one of the three colours. It is full
## up to `inner` meters from the line and gone at `outer`.
func _draw_stroke(pixels: PackedByteArray, channel: int, from: Vector3, to: Vector3, inner: float, outer: float) -> void:
	var scale: float = _MAP_PIXELS / (HALF * 2.0)
	var low: Vector3 = (from.min(to) + Vector3.ONE * (HALF - outer)) * scale
	var high: Vector3 = (from.max(to) + Vector3.ONE * (HALF + outer)) * scale
	for y in range(maxi(int(low.z), 0), mini(int(high.z), _MAP_PIXELS - 1) + 1):
		for x in range(maxi(int(low.x), 0), mini(int(high.x), _MAP_PIXELS - 1) + 1):
			var place: Vector3 = Vector3(x + 0.5, 0.0, y + 0.5) / scale - Vector3(HALF, 0.0, HALF)
			var gap: float = place.distance_to(Geometry3D.get_closest_point_to_segment(place, from, to))
			var at: int = (y * _MAP_PIXELS + x) * 3 + channel
			pixels[at] = maxi(pixels[at], roundi(255.0 * (1.0 - smoothstep(inner, outer, gap))))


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
		var bridge: Node3D = _add_scripted(StaticBody3D.new(), "Bridge%d" % x, "res://scripts/forest/stone_bridge.gd")
		bridge.position = middle
		bridge.set("size", Vector2(6.0, (RiverLine.HALF_WIDTH + 2.5) * 2.0))
	_add_gate("GreatTree", "tree_crossing", Vector3(Layout.TREE_CROSSING, 0.0, RiverLine.get_middle(Layout.TREE_CROSSING)), "Great Tree", Schools.School.BLADE)
	_add_gate("FrozenRiver", "ice_crossing", Vector3(Layout.ICE_CROSSING, 0.0, RiverLine.get_middle(Layout.ICE_CROSSING)), "Slow Water", Schools.School.FROST)


## The Warden and the way down. Its four stones are in forest_breakables.gd.
func _add_grove() -> void:
	_add_ring(Layout.GROVE, Layout.GROVE_RADIUS, [PI * 0.5], 9.0)
	_add_scene("SealWarden", "res://scenes/enemies/seal_warden.tscn", _ground.put(Layout.GROVE))
	_place(_add_scripted(Node3D.new(), "ExitSeal", "res://scripts/run/exit_seal.gd"), Layout.GROVE + Vector3(0.0, 0.0, -13.0))
	var landmark: Node3D = _place(_add_scripted(Node3D.new(), "Landmark", "res://scripts/forest/forest_landmark.gd"), Layout.LANDMARK)
	landmark.set("way_down", _ground.put(Layout.GROVE + Vector3(0.0, 0.0, -13.0)))
	_place(_add_scripted(Node3D.new(), "KingdomGate", "res://scripts/forest/kingdom_gate.gd"), Layout.GROVE + Vector3(0.0, 0.0, -19.5))
	_add_glow("GroveLight", _ground.put(Layout.GROVE) + Vector3.UP * 7.0, Color(1.0, 0.60, 0.34))


## The four rooms of rock. What is in each, and what shuts it, is dealt out
## by ForestDeal. Here they only get their walls.
func _add_rooms() -> void:
	for room in Layout.ROOMS.size():
		var gate: float = Layout.ROOM_GATES[room] * PI * 0.5
		# The second gap is for the weak wall at the back.
		_add_ring(Layout.ROOMS[room], Layout.ROOM_RADIUS, [gate, gate + PI], 6.0)
	_add_gate("CryptDoor", "seal_gate", Vector3.ZERO, "Crypt", _KEY_ONLY).set("color", Color(0.45, 0.85, 0.95))
	_add_gate("Thorns", "thorn_gate", Vector3.ZERO, "Thorns", Schools.School.FIRE)
	_add_gate("Boulder", "boulder_gate", Vector3.ZERO, "Boulder", Schools.School.FORCE)
	_add_gate("BloodSeal", "seal_gate", Vector3.ZERO, "Blood Seal", Schools.School.BLOOD)
	_add_place("CryptGrave", "master_grave", Vector3.ZERO, "Master's Grave", _GRAVE).set("strength", 1.6)
	_add_place("SchoolAltar", "school_altar", Vector3.ZERO, "School Altar", _ALTAR)
	_add_chest("RoomChest1", Vector3.ZERO)
	_add_chest("RoomChest2", Vector3.ZERO)


## The places in the open. ForestDeal puts them on their spots.
func _add_open_places() -> void:
	for n in 3:
		_add_place("Shrine%d" % (n + 1), "shrine", Vector3.ZERO, "Shrine", _SHRINE)
	_add_place("OpenGrave", "master_grave", Vector3.ZERO, "Master's Grave", _GRAVE)
	_add_place("Forge", "forge", Vector3.ZERO, "Forge", _FORGE)
	var heart: Node = _add_place("HeartTree", "heart_tree", Vector3.ZERO, "Heart Tree", _HEART)
	heart.set("wakes_with", _root.get_node("CryptGrave"))
	for n in 4:
		_add_chest("Chest%d" % (n + 1), Vector3.ZERO)
		_place(_add_scripted(Node3D.new(), "Chest%dArch" % (n + 1), "res://scripts/places/chest_arch.gd"), Vector3.ZERO)


## The best spot on the map, for one great chest.
func _add_tables() -> void:
	var tables: Array[Vector3] = Layout.get_tables()
	for n in tables.size():
		var table: Node3D = _place(_add_scripted(StaticBody3D.new(), "Table%d" % (n + 1), "res://scripts/forest/rock_table.gd"), tables[n])
		table.set("size", Layout.TABLE_SIZE)
	_add_chest("GreatChest", tables[-1])
	(_root.get_node("GreatChest") as Node3D).position.y += Layout.TABLE_SIZE.y
	var arch: Node3D = _place(_add_scripted(Node3D.new(), "GreatChestArch", "res://scripts/places/chest_arch.gd"), tables[-1])
	arch.position.y += Layout.TABLE_SIZE.y
	arch.set("is_great", true)
	# Seen face on by whoever comes over the tables.
	arch.rotation.y = atan2(tables[-2].x - tables[-1].x, tables[-2].z - tables[-1].z)


## ForestDeal puts them on their spots.
func _add_boulders() -> void:
	(_add_scripted(Node3D.new(), "Remains", "res://scripts/forest/forest_remains.gd")).set("ground", _ground)
	for n in ForestDealer.BOULDERS:
		_place(_add_scripted(StaticBody3D.new(), "Boulder%d" % (n + 1), "res://scripts/forest/rolling_boulder.gd"), Vector3.ZERO)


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
			var chance: float = _TREE_CHANCE
			var up: Vector3 = _ground.get_normal(place)
			if up.slide(Vector3.UP).length() > _SLOPE * up.y:
				chance *= _SLOPE_TREES
			if _dice.randf() < chance and _is_free(place):
				places.append(Vector3(place.x, size, place.z))
	places = Views.open(places, _ground)
	var trees: Node = _add_scripted(Node3D.new(), "Trees", "res://scripts/forest/forest_trees.gd")
	trees.set("places", places)
	trees.set("ground", _ground)
	_undergrowth.build(_add_scripted(Node3D.new(), "Bushes", "res://scripts/forest/forest_bushes.gd"), _ground, places, _rocks, _is_open_ground)
	print("Trees: ", places.size(), "  rocks: ", _rocks.size())
	_report_ground()


## Says how steep the ground is. More than 40 degrees is hard to walk up, so
## each such place is listed, for tools/forest_layout.gd to be changed.
func _report_ground() -> void:
	var highest: float = 0.0
	var steepest: float = 0.0
	var too_steep: Dictionary = {}
	for x in range(-117, 118, 2):
		for z in range(-117, 118, 2):
			var place: Vector3 = Vector3(x, 0.0, z)
			if RiverLine.is_in(place, 1.0):
				continue
			var slope: float = rad_to_deg(acos(_ground.get_normal(place).y))
			highest = maxf(highest, _ground.get_height(place))
			steepest = maxf(steepest, slope)
			if slope > 40.0:
				var near: Vector3 = (place / 10.0).round() * 10.0
				too_steep[near] = maxi(too_steep.get(near, 0), roundi(slope))
	print("Ground: up to %.1f m high, at most %.0f degrees" % [highest, steepest])
	if not too_steep.is_empty():
		print("Steeper than 40 degrees near: ", too_steep)


func _is_free(place: Vector3) -> bool:
	if absf(place.x) > HALF - 5.0 or absf(place.z) > HALF - 5.0 or RiverLine.is_in(place, 2.5):
		return false
	if _get_path_gap(place) < _PATH_WIDTH or Layout.hides_landmark(place):
		return false
	for clearing in _clearings:
		if _get_gap(place, clearing) < clearing.w:
			return false
	for boulder in Layout.BOULDERS:
		if place.distance_to(boulder) < Layout.BOULDER_WIDTH:
			return false
	return not _is_on_line(place)


## True where nothing may stand in the way of the eye: on paths, on slide
## lines and in clearings.
func _is_open_ground(place: Vector3) -> bool:
	if _get_path_gap(place) < _PATH_WIDTH - 0.4 or _is_on_line(place):
		return true
	return _clearings.any(func(clearing: Vector4) -> bool: return clearing.w < 24.0 and _get_gap(place, clearing) < clearing.w * 0.8)


## On a slide line, or where it runs out.
func _is_on_line(place: Vector3) -> bool:
	for track in _tracks:
		for n in range(0, track.size(), 3):
			if Vector2(place.x - track[n].x, place.z - track[n].z).length() < Lines.FREE:
				return true
	for line: Dictionary in Lines.LINES:
		var end: Vector3 = line["points"][-1].slide(Vector3.UP)
		var out: Vector3 = end + Lines.get_last_way(line) * Lines.RUN_OUT
		if place.distance_to(Geometry3D.get_closest_point_to_segment(place, end, out)) < Lines.FREE:
			return true
	return false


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
