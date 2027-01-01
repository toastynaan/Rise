class_name WorldParts
extends RefCounted
## The nodes that every world has, whatever stands in it: light and air, the
## ground, the swarm, the run, the player and the screens. Called by
## WorldFloor, which says in which order they come.

## A wall nobody sees runs around the map.
const _EDGE_HEIGHT: float = 60.0


static func add_world(world: WorldFloor) -> void:
	world.add(WorldMap.new(), "WorldMap")
	world.add(WorldPaths.new(), "WorldPaths")
	world.add(SlideTip.new(), "SlideTip")
	world.add(DirectionalLight3D.new(), "Moon")
	var environment: WorldEnvironment = WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.set_script(preload("res://scripts/run/breach_mood.gd"))
	world.add(environment, "WorldEnvironment")
	var weather: WorldWeather = WorldWeather.new()
	weather.mood = world.mood
	weather.way_down = world.on_ground(world.way_down)
	world.add(weather, "Weather")
	_add_land(world)
	var edge: float = WorldFloor.HALF - 1.5
	for side: float in [-1.0, 1.0]:
		world.add_blocker(Vector2(side * edge, 0.0), Vector3(3.0, _EDGE_HEIGHT, WorldFloor.HALF * 2.0))
		world.add_blocker(Vector2(0.0, side * edge), Vector3(WorldFloor.HALF * 2.0, _EDGE_HEIGHT, 3.0))


static func _add_land(world: WorldFloor) -> void:
	var land: WorldGround = WorldGround.new()
	land.shape = world.shape
	land.ground = world.ground
	land.is_floating = world.is_floating
	world.set_ground(land)
	world.add(land, "Ground")
	var filling: WorldHazard = WorldHazard.new()
	filling.kind = world.hazard
	filling.shape = world.shape
	world.set_hazard(filling)
	world.add(filling, "Hazard")
	var remains: ForestRemains = ForestRemains.new()
	remains.ground = world.ground
	world.add(remains, "Remains")


static func add_game(world: WorldFloor) -> void:
	world.add(_make_horde(world.ground), "Horde")
	world.add_scene("Gore", "res://scenes/gore/gore.tscn")
	world.add_scene("Army", "res://scenes/army/army.tscn")
	world.add(XpOrbs.new(), "XpOrbs")
	world.add(WorldRun.make(world), "Run")
	world.put(world.add(ArrivalCircle.new(), "Core"), world.arrival, deg_to_rad(world.arrival_yaw - 10.0))
	world.put(world.add_scene("Player", "res://scenes/player/player.tscn"), world.arrival, 0.0, 0.05)
	(world.get_node("Player/CameraPivot") as Node3D).rotation.y = deg_to_rad(world.arrival_yaw)
	world.add_scene("Hud", "res://scenes/ui/hud.tscn")
	world.add_scene("DebugHud", "res://scenes/ui/debug_hud.tscn")


static func _make_horde(ground: GroundHeights) -> Node3D:
	var horde: Node3D = (load("res://scenes/horde/horde.tscn") as PackedScene).instantiate()
	horde.set("flow_reach", 64)
	horde.set("flow_cells_per_tick", 1000)
	horde.set("straggler_range", 62.0)
	var grid: NavGrid = horde.get_node("NavGrid")
	grid.origin = Vector3(-WorldFloor.HALF, 0.0, -WorldFloor.HALF)
	grid.width = WorldShape.POINTS - 1
	grid.depth = WorldShape.POINTS - 1
	grid.ground = ground
	# A cell rises by up to 0.83 m on the steepest slope.
	grid.step_height = 1.1
	return horde
