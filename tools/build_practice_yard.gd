extends "res://tools/scene_builder.gd"
## Builds scenes/arenas/practice_yard.tscn, the place to try out one move at a
## time. See scripts/world/practice_yard.gd.
##
## Run from the project folder:
##   godot --headless -s tools/build_practice_yard.gd
##
## Running it again replaces the scene, the shape of its ground and its map of
## worn earth. Seen from above (north is -z), all places from the middle:
##
##            hill, with enemies on the slope
##       line      one       behind the wall
##       line     (lane)     group
##               START
##
## It is a piece of the forest: same ground, grass, light and river, so a move
## looks here as it does on the first floor. The river runs past in the south.

const OUTPUT_PATH: String = "res://scenes/arenas/practice_yard.tscn"
const GROUND_FILE: String = "res://resources/arenas/practice_yard_ground.res"
const PATHS_FILE: String = "res://resources/arenas/practice_yard_paths.res"
const DAY: String = "res://resources/forest/moods/clear_noon.tres"
const NIGHT: String = "res://resources/arenas/practice_night.tres"

## North of the river. HALF is half the width of the yard.
const MIDDLE: Vector3 = Vector3(0.0, 0.0, -66.0)
const HALF: float = 36.0
const NAV_CELL: float = 1.5
const START: Vector3 = Vector3(0.0, 0.0, 16.0)

## The slope: from here to there, and how high.
const HILL_FROM: float = -12.0
const HILL_TO: float = -30.0
const HILL_HEIGHT: float = 5.0

const WALL: Vector3 = Vector3(15.0, 0.0, -3.0)
## The lane with the meters from the start written beside it.
const LANE_LENGTH: float = 25.0
const _MAP_PIXELS: int = 512
## As wide as ForestGround.SIZE. Do not name that class here: it would load the
## game's scripts before the autoloads exist, and the scene would lose them.
const _MAP_SIZE: float = 240.0
const _PALE: Color = Color("ece6d6")

var _ground: GroundHeights
var _spots: PackedVector3Array = PackedVector3Array()
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


func _initialize() -> void:
	_build()


func _build() -> void:
	# Wait for startup to finish so autoloads exist when scenes are loaded.
	await process_frame
	_dice.seed = 4
	_ground = _shape()
	ResourceSaver.save(_ground, GROUND_FILE, ResourceSaver.FLAG_COMPRESS)
	_ground.take_over_path(GROUND_FILE)
	_root = Node3D.new()
	_root.name = "PracticeYard"
	_root.set_script(load("res://scripts/world/practice_yard.gd"))
	_root.set("start", _put(START))
	_root.set("day", load(DAY))
	_root.set("night", load(NIGHT))
	_make_materials(Color(0.62, 0.55, 0.44), Color(0.5, 0.45, 0.36), Color(0.55, 0.5, 0.4))
	_add_air()
	_add_land()
	_add_edge()
	_add_wall("Wall", _put(WALL), Vector3(7.5, 4.0, 1.5))
	_add_signs()
	_add_game()
	_add_targets()
	_save(OUTPUT_PATH)


## A place in the yard, on the ground.
func _put(place: Vector3) -> Vector3:
	return _ground.put(MIDDLE + place)


## Level around the targets, one even slope in the north, low hills outside.
func _shape() -> GroundHeights:
	var ground: GroundHeights = GroundHeights.new()
	var heights: PackedFloat32Array = PackedFloat32Array()
	var half: float = (ground.points - 1) * 0.5
	for z in ground.points:
		for x in ground.points:
			var place: Vector3 = Vector3(x - half, 0.0, z - half) * ground.cell - MIDDLE
			var slope: float = clampf((HILL_FROM - place.z) / (HILL_FROM - HILL_TO), 0.0, 1.0)
			var outside: float = maxf(absf(place.x), -place.z) - HALF
			var rolling: float = smoothstep(0.0, 24.0, outside) * (5.0 + 2.5 * sin(place.x * 0.09) * cos(place.z * 0.07))
			heights.append(slope * HILL_HEIGHT + rolling)
	ground.heights = heights
	return ground


func _add_air() -> void:
	_add_mood()
	var weather: Node = _add_scripted(Node.new(), "Weather", "res://scripts/forest/forest_weather.gd")
	weather.set("mood", load(DAY))


func _add_land() -> void:
	var paths: ImageTexture = _draw_paths()
	var ground: Node = _add_scripted(StaticBody3D.new(), "Ground", "res://scripts/forest/forest_ground.gd")
	ground.set("paths", paths)
	ground.set("ground", _ground)
	_add_scripted(Node3D.new(), "River", "res://scripts/forest/river.gd")
	var growth: Node = _add_scripted(Node3D.new(), "Growth", "res://scripts/forest/forest_growth.gd")
	growth.set("paths", paths)
	growth.set("ground", _ground)


## Red is a sandy path: the lane from the start, and nothing else.
func _draw_paths() -> ImageTexture:
	var image: Image = Image.create_empty(_MAP_PIXELS, _MAP_PIXELS, false, Image.FORMAT_RGB8)
	var from: Vector3 = MIDDLE + START
	var to: Vector3 = from + Vector3.FORWARD * LANE_LENGTH
	for y in _MAP_PIXELS:
		for x in _MAP_PIXELS:
			var place: Vector3 = Vector3(x + 0.5, 0.0, y + 0.5) * _MAP_SIZE / _MAP_PIXELS - Vector3(_MAP_SIZE, 0.0, _MAP_SIZE) * 0.5
			var gap: float = place.distance_to(Geometry3D.get_closest_point_to_segment(place, from, to))
			if gap < 2.4:
				image.set_pixel(x, y, Color(1.0 - smoothstep(0.7, 2.4, gap), 0.0, 0.0))
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	ResourceSaver.save(texture, PATHS_FILE)
	texture.take_over_path(PATHS_FILE)
	return texture


## Rocks all around. The boxes stop everyone and the rocks are for the eye.
func _add_edge() -> void:
	for side: float in [-1.0, 1.0]:
		_add_blocker("EdgeX%d" % side, Vector3(side * (HALF + 1.5), 0.0, 0.0), Vector3(3.0, 40.0, HALF * 2.0 + 6.0))
		_add_blocker("EdgeZ%d" % side, Vector3(0.0, 0.0, side * (HALF + 1.5)), Vector3(HALF * 2.0 + 6.0, 40.0, 3.0))
	var places: PackedVector3Array = PackedVector3Array()
	var step: float = -HALF
	while step <= HALF:
		for side: float in [-1.0, 1.0]:
			places.append(MIDDLE + Vector3(side * (HALF + 1.5), _dice.randf_range(2.6, 4.6), step))
		# The south stays open to the river, and low in the north.
		places.append(MIDDLE + Vector3(step, _dice.randf_range(2.2, 3.4), -HALF - 1.5))
		step += 4.5
	var rocks: Node = _add_scripted(StaticBody3D.new(), "Rocks", "res://scripts/forest/forest_rocks.gd")
	rocks.set("places", places)
	rocks.set("is_solid", false)
	rocks.set("ground", _ground)


func _add_blocker(node_name: String, base: Vector3, size: Vector3) -> void:
	_add_box(node_name, MIDDLE + base + Vector3.UP * size.y * 0.5, size, _wall_material).get_node("Mesh").free()


## The meters from the start, standing beside the lane.
func _add_signs() -> void:
	for meters in range(5, int(LANE_LENGTH) + 1, 5):
		var label: Label3D = Label3D.new()
		label.name = "Meters%d" % meters
		label.text = "%d" % meters
		label.font = load("res://resources/ui/hud_font.tres")
		label.font_size = 120
		label.pixel_size = 0.9 / 120.0
		label.modulate = _PALE
		label.outline_modulate = Color("0a101b")
		label.outline_size = 22
		label.double_sided = false
		label.position = _put(START + Vector3(-2.6, 0.0, -meters)) + Vector3.UP * 0.6
		_own(label)


func _add_game() -> void:
	_add_scripted(Node.new(), "WorldMap", "res://scripts/places/world_map.gd")
	var horde: Node3D = _add_scene("Horde", "res://scenes/horde/horde.tscn", Vector3.ZERO)
	_root.set_editable_instance(horde, true)
	var spawner: Node = horde.get_node("Spawner")
	spawner.set("target_count", 0)
	spawner.set("min_distance", 15.0)
	spawner.set("max_distance", 30.0)
	var grid: Node = horde.get_node("NavGrid")
	var cells: int = roundi(HALF * 2.0 / NAV_CELL)
	grid.set("origin", MIDDLE - Vector3(HALF, 0.0, HALF))
	grid.set("width", cells)
	grid.set("depth", cells)
	grid.set("ground", _ground)
	grid.set("step_height", 1.1)
	_add_scene("Gore", "res://scenes/gore/gore.tscn", Vector3.ZERO)
	_add_scene("Army", "res://scenes/army/army.tscn", Vector3.ZERO)
	# Asleep, so that nobody gains a level here.
	var orbs: Node = _add_scripted(MultiMeshInstance3D.new(), "XpOrbs", "res://scripts/progression/xp_orbs.gd")
	orbs.process_mode = Node.PROCESS_MODE_DISABLED
	_add_scene("Player", "res://scenes/player/player.tscn", _put(START))
	_add_scene("Hud", "res://scenes/ui/hud.tscn", Vector3.ZERO)
	_add_scene("DebugHud", "res://scenes/ui/debug_hud.tscn", Vector3.ZERO)
	_add_scripted(CanvasLayer.new(), "TrainingMenu", "res://scripts/ui/training_menu.gd")
	_add_scripted(Node.new(), "Moves", "res://scripts/world/practice_moves.gd")
	_add_scripted(CanvasLayer.new(), "Panel", "res://scripts/ui/practice_panel.gd")


func _add_targets() -> void:
	# One alone on the lane, where a single shot can be judged.
	_spots.append(_put(Vector3(0.0, 0.0, 6.0)))
	# One behind the other, for what goes through.
	for n in 7:
		_spots.append(_put(Vector3(-7.0, 0.0, 8.0 - n * 1.8)))
	_add_block(Vector3(7.5, 0.0, 6.0), Vector2i(4, 4), 1.5)
	# On the slope, where a shot must not ride up the ground.
	_add_block(Vector3(0.0, 0.0, -21.0), Vector2i(5, 3), 1.8)
	# Behind a wall, where a shot must not get through.
	_add_block(WALL + Vector3(0.0, 0.0, -3.5), Vector2i(3, 1), 1.6)
	var targets: Node = _add_scripted(Node.new(), "Targets", "res://scripts/world/practice_targets.gd")
	targets.set("spots", _spots)
	targets.set("looks_at", _put(START))


func _add_block(middle: Vector3, count: Vector2i, gap: float) -> void:
	for row in count.y:
		for column in count.x:
			var offset: Vector3 = Vector3(column - (count.x - 1) * 0.5, 0.0, row - (count.y - 1) * 0.5) * gap
			_spots.append(_put(middle + offset + Vector3(_dice.randf_range(-0.2, 0.2), 0.0, _dice.randf_range(-0.2, 0.2))))
