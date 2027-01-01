extends "res://tests/test_harness.gd"
## Checks every world below the forest on two seeds: it loads, the player can
## walk from the arrival to the seal, to every place and to every entry of the
## rivals, the guardian has room, the swarm can come, and things break.
##
## One floor only: tests/run_test.gd -- worlds 3
## One floor and one seed: tests/run_test.gd -- worlds 3 4321. tests/check_worlds.sh
## runs all of them side by side, which is much quicker.

const SEEDS: Array[int] = [7, 4321]
## A place may stand behind a gate or a wall that breaks. No more than this
## many places of a world may be out of reach on foot.
const _MOST_HIDDEN: int = 6

var _path: String = ""


func _get_scene_path() -> String:
	return _path


func _main() -> void:
	var floors: Array = range(2, Ascent.get_floor_count() + 1)
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	if arguments.size() > 1:
		floors = [int(arguments[1])]
	var seeds: Array[int] = SEEDS
	if arguments.size() > 2:
		seeds = [int(arguments[2])]
	for depth: int in floors:
		for luck in seeds:
			await _check_world(depth, luck)
	print("\nFAILURES: ", _failures)
	get_tree().quit(mini(_failures, 1))


func _check_world(depth: int, luck: int) -> void:
	Ascent.depth = depth
	_path = Ascent.FLOORS[depth - 1]
	WorldFloor.next_seed = luck
	section("%s, seed %d" % [Ascent.plan.display_name, luck])
	var started: int = Time.get_ticks_msec()
	await _load_arena()
	info("loaded in %d ms" % (Time.get_ticks_msec() - started))
	var world: WorldFloor = arena as WorldFloor
	var paths: WorldPaths = WorldPaths.find(arena)
	var start: Vector3 = world.on_ground(world.arrival)
	check("the player stands on the arrival", player.global_position.distance_to(start) < 6.0 and player.is_on_floor(), str(player.global_position))
	check("the seal can be walked to", _is_way(paths, start, world.on_ground(world.way_down)))
	check("the guardian can be walked to", _is_way(paths, start, world.on_ground(world.guardian_at)))
	var open: int = 0
	for angle in 16:
		if horde.nav.is_walkable_at(world.on_ground(world.guardian_at + Vector2.from_angle(TAU * angle / 16.0) * 12.0)):
			open += 1
	check("the guardian has room", open >= 11, "%d of 16" % open)
	for entry in world.entries:
		check("rivals can come from %s" % entry, _is_way(paths, world.on_ground(entry), start))
	var hidden: PackedStringArray = PackedStringArray()
	for place in WorldMap.find(arena).places:
		if not _is_way(paths, start, place.global_position):
			hidden.append(place.name)
	for chest in get_tree().get_nodes_in_group(Chest.GROUP):
		if not _is_way(paths, start, (chest as Node3D).global_position):
			hidden.append(chest.name)
	check("most places can be walked to", hidden.size() <= _MOST_HIDDEN, "hidden: %s" % ", ".join(hidden))
	info("places %d, chests %d, breakables %d, lights %d, nodes %d" % [WorldMap.find(arena).places.size(), get_tree().get_node_count_in_group(Chest.GROUP),
		get_tree().get_node_count_in_group(BreakableWall.WALL_GROUP), arena.find_children("*", "OmniLight3D", true, false).size(), arena.find_children("*", "", true, false).size()])
	await _check_fall(world)
	(arena.get_node("Run") as RunDirector).start_raid()
	await frames(300)
	check("the swarm comes", horde.get_count() > 0, "%d alive" % horde.get_count())
	var broken: int = 0
	for step in 12:
		broken += Destruction.blast(get_tree(), world.on_ground(world.arrival.lerp(world.way_down, step / 11.0)) + Vector3.UP, 16.0, 20.0)
	await frames(90)
	check("things along the way break", broken > 5, "%d broke" % broken)
	arena.free()
	await frames(2)


## Falls in, and once more right after coming back.
func _check_fall(world: WorldFloor) -> void:
	var hazard: WorldHazard = world.get_node_or_null("Hazard") as WorldHazard
	if hazard == null or hazard.kind == WorldHazard.Kind.LAVA:
		return
	player.health.invulnerable = false
	await frames(30)
	var before: float = player.health.get_current_health()
	var dry: Vector3 = player.global_position
	for fall in 2:
		player.global_position.y = hazard.surface - 1.0
		await frames(20)
	player.health.invulnerable = true
	var lost: float = (before - player.health.get_current_health()) / player.health.max_health
	check("a fall costs its share once", absf(lost - hazard.harm_share) < 0.02 and player.global_position.distance_to(dry) < 6.0, "lost %.0f%%" % (lost * 100.0))


func _is_way(paths: WorldPaths, from: Vector3, to: Vector3) -> bool:
	var way: PackedVector3Array = paths.get_path_between(from, to)
	return not way.is_empty() and Vector2(way[-1].x - to.x, way[-1].z - to.z).length() < 6.0
