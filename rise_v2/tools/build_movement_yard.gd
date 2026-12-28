extends "res://tools/movement_yard_parts.gd"
## Builds scenes/arenas/movement_yard.tscn, the place to play with movement:
## no enemies that hunt, no upgrades, one lap that never has to stop.
##
## Run from the project folder:
##   godot --headless -s tools/build_movement_yard.gd
##
## Running it again replaces the scene and the shape of its ground. The hills,
## the gaps and a map of the lap are in tools/movement_yard_shape.gd. This
## file puts things on top: trunks, ledges, marks, lamps and the crowd. How
## each of them is made is in tools/movement_yard_parts.gd.

const Shape: GDScript = preload("res://tools/movement_yard_shape.gd")

const OUTPUT_PATH: String = "res://scenes/arenas/movement_yard.tscn"
const GROUND_FILE: String = "res://resources/arenas/movement_yard_ground.res"
const NAV_CELL: float = 1.5

## The ledges beside the climb, each this much higher than the last. The
## first two are a plain jump, the next two need more.
const LEDGES: Array[float] = [1.2, 1.5, 2.6, 3.2, 1.2, 1.5, 2.6, 3.2]
const LEDGE_NORTH: float = 41.0
## Two walls that face each other: the side of the ledges, and this one.
const WALL_GAP: float = 4.0
const WALL_TALL: float = 7.0

## The trunks stand in a row between these two, a step to the left and a step
## to the right.
const TRUNKS_FROM: Vector3 = Vector3(0.0, 0.0, -34.0)
const TRUNKS_TO: Vector3 = Vector3(18.0, 0.0, 30.0)
const TRUNK_COUNT: int = 11
const TRUNK_SIDE: float = 1.3

## The long flat: where the marks begin, one every ten meters.
const FLAT_FROM: Vector3 = Vector3(34.0, 0.0, -30.0)
const FLAT_MARKS: int = 7

const COLD: Color = Color("7fb8c9")
const WARM: Color = Color("f4c566")


func _initialize() -> void:
	_build()


func _build() -> void:
	# Wait for startup to finish so autoloads exist when scenes are loaded.
	await process_frame
	_ground = Shape.shape()
	ResourceSaver.save(_ground, GROUND_FILE, ResourceSaver.FLAG_COMPRESS)
	_ground.take_over_path(GROUND_FILE)
	_root = Node3D.new()
	_root.name = "MovementYard"
	_root.set_script(load("res://scripts/world/movement_yard.gd"))
	_root.set("start", _ground.put(Shape.START))
	_make_materials(Color(0.21, 0.23, 0.29), Color(0.17, 0.2, 0.23), Color(0.29, 0.30, 0.32))

	_add_light()
	_add_ground()
	_add_gap_marks()
	_add_flat_marks()
	_add_ledges()
	_add_trunks()
	_add_lamps()
	_add_game()
	_add_crowd()
	_save(OUTPUT_PATH)


func _add_ground() -> void:
	var ground: Node = _add_scripted(StaticBody3D.new(), "Ground", "res://scripts/world/yard_ground.gd")
	ground.set("ground", _ground)
	var widest: float = Shape.LANES[-1].z
	ground.set("pits", AABB(Vector3(-Shape.HALF.x, 0.0, Shape.FAR_EDGE), Vector3(Shape.HALF.x + Shape.LINE_EAST, Shape.TERRACE - 0.05, widest)))


## The numbers and the edges of the gaps. Pale is where you leave the ground,
## warm is where you land.
func _add_gap_marks() -> void:
	for lane: Vector3 in Shape.LANES:
		var middle: float = (lane.x + lane.y) * 0.5
		var edge: float = Shape.FAR_EDGE + lane.z
		_add_strip(Vector3(middle, Shape.TERRACE, edge + 0.2), Vector2(lane.y - lane.x - 0.4, 0.4), PALE)
		_add_strip(Vector3(middle, Shape.TERRACE, Shape.FAR_EDGE - 0.35), Vector2(lane.y - lane.x - 0.4, 0.7), WARM)
		_add_text("%d" % int(lane.z), Vector3(middle, Shape.TERRACE + 0.05, edge + 2.4), Vector3(-90.0, 0.0, 0.0), 3.4)


## A line and a number every ten meters along the flat.
func _add_flat_marks() -> void:
	for n in FLAT_MARKS:
		var place: Vector3 = FLAT_FROM + Vector3(0.0, 0.0, n * 10.0)
		_add_strip(place, Vector2(14.0, 0.2), COLD)
		_add_text("%d" % (n * 10), place + Vector3(-7.5, 1.3, 0.0), Vector3(0.0, 180.0, 0.0), 2.4)


## Steps up the side of the climb. Each one meets the climb halfway along its
## top, so the way on is never more than a few steps to the left.
func _add_ledges() -> void:
	var depth: float = Shape.CLIMB_EDGE - LEDGE_NORTH
	var top: float = 0.0
	var fronts: Array[float] = []
	for rise in LEDGES:
		fronts.append(_find_climb(top + rise * 0.5))
		top += rise
	fronts.append(Shape.LINE_EAST)
	top = 0.0
	for n in LEDGES.size():
		top += LEDGES[n]
		var length: float = fronts[n] - fronts[n + 1]
		var middle: Vector3 = Vector3(fronts[n] - length * 0.5, top * 0.5, LEDGE_NORTH + depth * 0.5)
		_add_box("Ledge%d" % (n + 1), middle, Vector3(length, top, depth), _block_material)
		_add_strip(Vector3(fronts[n] - 0.15, top, middle.z), Vector2(0.3, depth), PALE)
		_add_text("%.1f" % LEDGES[n], Vector3(fronts[n] + 0.02, top - LEDGES[n] * 0.5, middle.z), Vector3(0.0, 90.0, 0.0), minf(LEDGES[n] * 0.7, 1.6))
	var wall_length: float = fronts[2]
	_add_wall("KickWall", Vector3(wall_length * 0.5, 0.0, LEDGE_NORTH - WALL_GAP - 0.5), Vector3(wall_length, WALL_TALL, 1.0))


## Where the climb is this high.
func _find_climb(height: float) -> float:
	var x: float = Shape.CLIMB_FROM
	while Shape.get_climb(x) < height:
		x -= 0.05
	return x


func _add_trunks() -> void:
	var bark: ShaderMaterial = ShaderMaterial.new()
	bark.shader = load("res://shaders/bark.gdshader")
	var way: Vector3 = (TRUNKS_TO - TRUNKS_FROM).normalized()
	var side: Vector3 = way.cross(Vector3.UP) * TRUNK_SIDE
	for n in TRUNK_COUNT:
		var foot: Vector3 = TRUNKS_FROM.lerp(TRUNKS_TO, float(n) / (TRUNK_COUNT - 1))
		_add_trunk("Trunk%02d" % (n + 1), foot + side, bark)
		side = -side


## Warm light stands where the line goes on.
func _add_lamps() -> void:
	for place: Vector2 in [
		Vector2(-41.0, 54.0), Vector2(-19.0, 54.0), Vector2(-43.0, -2.0), Vector2(-19.0, -2.0),
		Vector2(-17.0, -37.0), Vector2(11.0, -59.0), Vector2(11.0, -46.0), Vector2(25.0, -43.0), Vector2(43.0, -43.0),
		Vector2(25.0, 10.0), Vector2(43.0, 10.0), Vector2(25.0, 52.0), Vector2(16.0, 36.0)]:
		_add_lamp(_ground.put(Vector3(place.x, 0.0, place.y)))


func _add_game() -> void:
	_add_scripted(Node.new(), "WorldMap", "res://scripts/places/world_map.gd")
	_add_scripted(Node.new(), "SlideTip", "res://scripts/world/slide_tip.gd")
	var horde: Node3D = _add_scene("Horde", "res://scenes/horde/horde.tscn", Vector3.ZERO)
	_root.set_editable_instance(horde, true)
	horde.get_node("Spawner").set("target_count", 0)
	var grid: Node = horde.get_node("NavGrid")
	var cells: int = ceili((Shape.POINTS - 1) * Shape.CELL / NAV_CELL)
	grid.set("origin", Vector3(-0.5, 0.0, -0.5) * cells * NAV_CELL)
	grid.set("width", cells)
	grid.set("depth", cells)
	grid.set("ground", _ground)
	grid.set("step_height", 1.1)
	_add_scene("Gore", "res://scenes/gore/gore.tscn", Vector3.ZERO)
	_add_scene("Army", "res://scenes/army/army.tscn", Vector3.ZERO)
	# Asleep, so that sliding through the crowd never brings a level.
	var orbs: Node = _add_scripted(MultiMeshInstance3D.new(), "XpOrbs", "res://scripts/progression/xp_orbs.gd")
	orbs.process_mode = Node.PROCESS_MODE_DISABLED
	_add_scene("Player", "res://scenes/player/player.tscn", _ground.put(Shape.START))
	_add_scene("Hud", "res://scenes/ui/hud.tscn", Vector3.ZERO)
	_add_scene("DebugHud", "res://scenes/ui/debug_hud.tscn", Vector3.ZERO)
	_add_scripted(CanvasLayer.new(), "Readout", "res://scripts/world/yard_readout.gd")
	_add_scripted(CanvasLayer.new(), "TrainingMenu", "res://scripts/ui/training_menu.gd")


## A tight bunch at the end of the first line, to slide through, and a loose
## block to the right of it, to hop over from head to head.
func _add_crowd() -> void:
	_add_block("Bunch", Vector3(-30.0, 0.0, -42.5), Vector2i(7, 4), 0.95, 0.05, Vector3(-30.0, 0.0, 0.0))
	_add_block("HopBlock", Vector3(-2.0, 0.0, -52.5), Vector2i(10, 4), 2.1, 0.25, Vector3(-30.0, 0.0, -52.5))


## Brighter than a floor, with little fog: every edge has to be seen at speed.
func _add_light() -> void:
	_add_mood()
	var world: WorldEnvironment = _root.get_node("WorldEnvironment")
	world.environment.background_color = Color(0.13, 0.23, 0.26)
	world.environment.ambient_light_color = Color(0.55, 0.66, 0.72)
	world.environment.ambient_light_energy = 1.1
	world.environment.fog_light_color = Color(0.15, 0.25, 0.28)
	world.environment.fog_density = 0.004
	var moon: DirectionalLight3D = _root.get_node("Moon")
	moon.light_color = Color(0.86, 0.93, 1.0)
	moon.light_energy = 2.3
	moon.directional_shadow_max_distance = 110.0
