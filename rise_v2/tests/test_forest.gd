extends "res://tests/test_harness.gd"
## Tests for the forest: the large map, the river, falling trees, the places
## and gates, and the adventurers. Runs on the real floor scene.
## Run with: tests/run_all.sh forest

const Layout: GDScript = preload("res://tools/forest_layout.gd")

const LEVEL: String = "res://scenes/floors/forest.tscn"

var run: RunDirector
var map: WorldMap


func _get_scene_path() -> String:
	ForestDeal.next_seed = 1
	return LEVEL


func _run_tests() -> void:
	run = arena.get_node("Run")
	map = arena.get_node("WorldMap")
	await _test_arrival()
	await _test_map()
	await _test_river()
	await _test_footing()
	await _test_trees()
	await _test_gates()
	await _test_places()
	await _test_adventurers()
	await _test_way_down()


func _test_arrival() -> void:
	section("Arrival")
	check("the run starts in the teleport circle", player.global_position.distance_to(arena.get_node("Core").global_position) < 1.0)
	await frames(100)
	check("it gives the first move by itself", player.loadout.get_abilities().size() == 1)
	check("then the raid starts", run.phase == RunDirector.Phase.RAID)
	run.get_node("Pacing").set_physics_process(false)
	run.get_node("Parties").set_physics_process(false)
	spawner.target_count = 0
	silence_abilities()


func _test_map() -> void:
	section("A large map")
	var walkable: int = 0
	for cell in horde.nav.walkable:
		walkable += cell
	check("the grid covers 240 m", horde.nav.width == 160 and walkable > 18000, "%d open cells" % walkable)
	var paths: WorldPaths = arena.get_node("WorldPaths")
	var way_down: Vector3 = arena.get_node("ExitSeal").global_position
	var path: PackedVector3Array = paths.get_path_between(player.global_position, way_down)
	check("the way down can be reached with every gate shut", not path.is_empty() and path[-1].distance_to(way_down) < 3.0, "%d steps" % path.size())
	for place in map.places:
		var way: PackedVector3Array = paths.get_path_between(player.global_position, place.global_position)
		var is_shut: bool = place.name in [&"CryptGrave", &"SchoolAltar"]
		var is_reached: bool = not way.is_empty() and way[-1].distance_to(place.global_position) < 6.0
		var state: String = "open to all"
		if is_shut:
			state = "shut in"
		check("%s is %s" % [place.name, state], is_reached != is_shut)

	horde.spawn(0, player.global_position + Vector3(0.0, 0.0, -90.0))
	await frames(40)
	check("an enemy left far behind comes back near the player", get_mean_distance() < 50.0, "%.0f m" % get_mean_distance())
	await clear_horde()


func _test_river() -> void:
	section("The river")
	var bank: Vector3 = Vector3(20.0, 0.0, RiverLine.get_middle(20.0) + RiverLine.HALF_WIDTH + 2.0)
	await place(bank)
	await frames(30)
	check("deep water is not walkable", not horde.nav.is_walkable_at(Vector3(20.0, 0.0, RiverLine.get_middle(20.0))))
	horde.spawn(0, bank + Vector3(0.0, 0.0, -1.2))
	await frames(2)
	var push: HitInfo = HitInfo.new()
	push.damage = 0.1
	push.force = 26.0
	horde.damage_agent(0, push, Vector3.FORWARD)
	await frames(90)
	check("an enemy knocked in drowns", horde.get_count() == 0 and arena.get_node("River").drowned >= 1, "%d alive, %d drowned" % [horde.get_count(), arena.get_node("River").drowned])
	health.invulnerable = false
	var before: float = health.get_current_health()
	player.global_position = Vector3(20.0, -1.5, RiverLine.get_middle(20.0))
	# The way back is an arc and takes a moment.
	await frames(60)
	check("the player is washed back and hurt", player.global_position.distance_to(bank) < 2.5 and health.get_current_health() < before,
		"%s, %.0f health" % [player.global_position, health.get_current_health()])
	health.heal(1000.0)
	await place(bank)
	await frames(30)
	player.slide.press()
	player.slide.carry(Vector3.FORWARD.rotated(Vector3.UP, 1.0) * 14.0)
	for tick in 200:
		await physics_frame
		if CarryBack.is_on(player):
			break
	player.slide.release()
	await frames(60)
	var lost: float = 1.0 - health.get_ratio()
	check("sliding in costs no more than walking in", lost > 0.05 and lost < 0.15, "%.0f%% lost" % (lost * 100.0))
	player.slide.release()
	health.invulnerable = true
	health.heal(1000.0)


func _test_footing() -> void:
	section("Out of the swarm's reach")
	# One of the rocks around the eastern room. The top of a rock is level.
	var rock: Vector3 = Layout.ROOMS[2] + Vector3(-11.5, 0.0, 5.5)
	var down: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(rock + Vector3.UP * 60.0, rock + Vector3.DOWN * 5.0, 1)
	rock = arena.get_world_3d().direct_space_state.intersect_ray(down)["position"]
	spawner.target_count = 1
	await place(rock)
	await frames(60)
	check("a moment on a rock is fine", player.is_on_floor() and player.global_position.distance_to(rock) < 0.5)
	await frames(120)
	check("but nobody stays there", player.global_position.y < rock.y - 4.0, "%.1f m further down" % (rock.y - player.global_position.y))
	spawner.target_count = 0
	await clear_horde()


func _test_trees() -> void:
	section("Trees")
	var trees: ForestTrees = arena.get_node("Trees")
	var index: int = _find_free_tree(trees)
	var foot: Vector3 = trees.get_foot(index)
	check("a tree is solid", not horde.nav.is_walkable_at(foot))
	Destruction.blast(get_tree(), foot + Vector3(0.0, 0.0, 1.0), 1.0, 5.0)
	check("a weak blast leaves it standing", trees.is_standing(index))
	await place(foot + Vector3(0.0, 0.0, 12.0))
	horde.spawn(0, foot + Vector3(0.0, 0.0, -6.0))
	horde.agents.speeds[0] = 0.0
	Destruction.blast(get_tree(), foot + Vector3(0.0, 0.0, 1.0), 1.0, 12.0)
	check("a strong one fells it", not trees.is_standing(index))
	await get_tree().create_timer(3.0).timeout
	var left: String = "none left"
	if horde.get_count() > 0:
		left = "one left %.1f m from the foot with %.0f health" % [horde.get_agent_position(0).distance_to(foot), horde.get_agent_health(0)]
	check("it crushes who stands under it", horde.get_count() == 0, left)
	check("the ground is free afterwards", horde.nav.is_walkable_at(foot))
	await clear_horde()


## A tree with open ground north and south of it.
func _find_free_tree(trees: ForestTrees) -> int:
	for index in trees.get_near(Vector3(0.0, 0.0, 60.0), 90.0):
		var foot: Vector3 = trees.get_foot(index)
		if horde.nav.has_clear_line(foot + Vector3(0.0, 0.0, -8.0), foot + Vector3(0.0, 0.0, -3.0)) and horde.nav.is_walkable_at(foot + Vector3(0.0, 0.0, 12.0)):
			return index
	return 0


func _test_gates() -> void:
	section("Gates")
	remove_abilities()
	var seal: WorldGate = arena.get_node("BloodSeal")
	await _place_on_ground(_get_place_by(seal, 9.0))
	await frames(60)
	await place(_get_place_by(seal, -5.0, 4.5))
	await frames(30)
	check("a player inside a shut room is noticed", horde.is_player_shut_in())
	check("the swarm still has places to come from", horde.find_spot().is_finite())
	await frames(150)
	check("the gate gives way, and the swarm has a way in", seal.is_open and not horde.is_player_shut_in() and horde.nav.is_walkable_at(seal.global_position))
	var thorns: WorldGate = arena.get_node("Thorns")
	await place(_get_place_by(thorns, 3.0))
	await frames(120)
	check("thorns stay shut without Fire or a key", not thorns.is_open and map.get_hint().contains("Fire"), map.get_hint())
	give(&"fireball")
	silence_abilities()
	await frames(120)
	check("Fire burns them away", thorns.is_open and horde.nav.is_walkable_at(thorns.global_position))
	# An open gate that the path map still takes for shut.
	for n in range(-3, 4):
		horde.nav.walkable[horde.nav.cell_at(_get_place_by(seal, 0.0, n * horde.nav.cell_size))] = 0
	horde.nav.changed.emit()
	await place(_get_place_by(seal, -5.0, 4.5))
	await frames(200)
	check("a wrong path map puts itself right", horde.nav.is_walkable_at(seal.global_position) and not horde.is_player_shut_in())
	var boulder: WorldGate = arena.get_node("Boulder")
	map.add_key()
	await place(_get_place_by(boulder, 3.6))
	await frames(120)
	check("a key opens any other gate, once", boulder.is_open and map.keys == 0)
	for crossing_name: String in ["GreatTree", "FrozenRiver"]:
		var crossing: WorldGate = arena.get_node(crossing_name)
		crossing.open()
		await get_tree().create_timer(2.2).timeout
		check("%s becomes a way over the river" % crossing_name, horde.nav.has_clear_line(crossing.global_position + Vector3(0, 0, 7), crossing.global_position + Vector3(0, 0, -7)))


## A place `out` meters in front of a gate and `side` meters along it.
func _get_place_by(gate: Node3D, out: float, side: float = 0.0) -> Vector3:
	return gate.global_position + gate.global_basis.z * out + gate.global_basis.x * side + Vector3.UP * 0.3


## The ground is hilly. A place below it counts as fallen in the river.
func _place_on_ground(at: Vector3) -> void:
	await place(Vector3(at.x, horde.nav.height_at(at) + 0.2, at.z))


func _test_places() -> void:
	section("Places")
	var shrine: WorldPlace = arena.get_node("Shrine1")
	var points: int = _count_points()
	# One of the three cards is a movement gift. Take a stat.
	level_up.picker = func(options: Array[ChoiceOption]) -> int: return options.find_custom(func(option: ChoiceOption) -> bool: return option.tag == "SHRINE")
	await place(shrine.global_position + Vector3(0.0, 0.0, 2.0))
	await frames(130)
	check("the shrine calls the swarm", horde.get_count() > 0 and shrine.is_found)
	for n in 14:
		await place(shrine.global_position + Vector3(0.0, 0.0, 2.0))
		await frames(60)
	check("holding it gives 10 points", shrine.is_spent and _count_points() == points + PlaceRewards.STAT_POINTS, "%d points" % (_count_points() - points))
	level_up.picker = func(_options: Array[ChoiceOption]) -> int: return 0
	await clear_horde()

	var heart: HeartTree = arena.get_node("HeartTree")
	check("the Heart Tree sleeps at first", not heart.is_awake)
	arena.get_node("CryptDoor").open()
	var grave: WorldPlace = arena.get_node("CryptGrave")
	await place(grave.global_position + Vector3(0.0, 0.0, 2.0))
	await frames(5)
	var ghosts: Array[BigEnemy] = Hits.get_big_enemies(arena).filter(func(enemy: BigEnemy) -> bool: return enemy.display_name == "Forgotten Master")
	check("a ghost rises from the grave", ghosts.size() == 1)
	var cards: int = _count_cards()
	var hit: HitInfo = HitInfo.new()
	hit.damage = 100000.0
	ghosts[0].take_hit(hit, Vector3.FORWARD)
	await frames(10)
	check("beating it evolves a move", grave.is_spent and _count_cards() > cards, "%d cards" % _count_cards())
	check("and wakes the Heart Tree", heart.is_awake)
	await place(heart.global_position + Vector3(0.0, 0.0, 3.6))
	await frames(10)
	check("which gives a seventh slot", player.loadout.extra_slots == 1)

	var schools: int = level_up.dealer.max_schools
	await place(arena.get_node("SchoolAltar").global_position + Vector3(0.0, 0.0, 2.4))
	await frames(10)
	check("the altar adds a school and one of its moves", level_up.dealer.max_schools == schools + 1 and player.loadout.get_abilities().size() == 2)
	silence_abilities()

	var forge: WorldPlace = arena.get_node("Forge")
	var grades: int = _count_grades()
	await place(forge.global_position + Vector3(0.0, 0.2, 2.0))
	await frames(15)
	check("the forge raises one grade of one move", forge.is_spent and _count_grades() == grades + 1, "%d grades more" % (_count_grades() - grades))


func _count_grades() -> int:
	var total: int = 0
	for ability in player.loadout.get_abilities():
		for grade in ability.get_grades():
			total += grade
	return total


func _test_adventurers() -> void:
	section("Adventurers")
	var parties: AdventurerParties = run.get_node("Parties")
	await _place_on_ground(Vector3(0.0, 0.0, 90.0))
	parties.set_physics_process(true)
	var party: AdventurerParty = parties.send(parties.plans[3])
	var start: Vector3 = party.place
	await frames(300)
	check("a party far away travels without bodies", not party.has_bodies() and party.place.distance_to(start) > 10.0, "%.0f m" % party.place.distance_to(start))
	party.place = player.global_position + Vector3(-34.0, 0.0, -10.0)
	await frames(20)
	check("near the player it has them", party.lives.size() == 3)
	var leader: AdventurerLife = party.lives[0]
	# Chests would heal them.
	party.loot = 2
	for n in 14:
		horde.spawn(0, leader.enemy.global_position + Vector3(cos(n) * 3.0, 0.0, sin(n) * 3.0))
	var least: float = 1.0
	for n in 240:
		await frames(1)
		for life in party.lives:
			least = minf(least, life.enemy.health.get_ratio())
	check("they fight the swarm, and it hurts them", horde.get_count() < 14 and least < 1.0, "%d of 14 left, down to %.0f%% health" % [horde.get_count(), least * 100.0])
	await clear_horde()
	await _place_on_ground(leader.enemy.global_position + Vector3(12.0, 0.0, 0.0))
	await frames(40)
	check("they attack the player on sight", leader.is_hunting())
	leader.enemy.health.set_ratio(0.2)
	await frames(30)
	check("a badly hurt one runs", leader.has_run and not leader.is_hunting())

	party.has_key = true
	for life in party.lives.duplicate():
		life.enemy.health.kill()
	await frames(5)
	var keys: Array[Node] = arena.get_children().filter(func(node: Node) -> bool: return node is KeyDrop)
	check("a dead party leaves its key and a chest", keys.size() == 1 and party.state == AdventurerParty.State.GONE)

	var rivals: Array[AdventurerParty] = [parties.send(parties.plans[0]), parties.send(parties.plans[2])]
	await _place_on_ground(Vector3(0.0, 0.0, 90.0))
	for n in 2:
		rivals[n].place = Vector3(-34.0 - 3.0 * n, 0.0, 90.0)
		rivals[n].loot = 2
	await frames(200)
	check("two parties fight each other", rivals.any(func(other: AdventurerParty) -> bool: return other.lives.is_empty() or other.lives[0].enemy.health.get_ratio() < 1.0))
	for other in rivals:
		other.leave()


func _test_way_down() -> void:
	section("The way down")
	check("the objective points down", run.get_objective_text().contains("way down"), run.get_objective_text())
	var hit: HitInfo = HitInfo.new()
	hit.damage = 1000000.0
	arena.get_node("SealWarden").take_hit(hit, Vector3.FORWARD)
	await frames(5)
	await place(arena.get_node("ExitSeal").global_position)
	await frames(10)
	check("it leads to floor 2", run.phase == RunDirector.Phase.ENDED and Ascent.depth == 2)


func _count_points() -> int:
	var total: int = 0
	for amount in player.stats.points:
		total += amount
	return total


func _count_cards() -> int:
	var total: int = 0
	for count: int in player.loadout.get_all_school_cards().values():
		total += count
	return total
