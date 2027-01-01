extends RefCounted
## Builds the "Run" node of floor 1: the raid clock, the pacing, and the
## schedule of everything that arrives during the raid. Used by
## tools/build_floor_01.gd.
##
## Every floor uses this schedule for now. What differs from floor to
## floor (which enemy types, how many, how strong) is in the floor's
## FloorPlan, in resources/floors/.
##
## This is the file to change when tuning who arrives and when:
##   7:00 left  Lurker packs start, from behind the player
##   7:00 left  a Knight
##   5:00 left  Volatile elites start
##   4:30 left  an Archer and a Mage
##   2:00 left  a party: Knight, Archer and Mage


## Adds the Run node and its children to `root` and returns it.
static func build(root: Node3D) -> Node:
	var run: Node = _add(root, root, "Run", "res://scripts/run/run_director.gd")
	_add(root, run, "Pacing", "res://scripts/run/raid_pacing.gd")

	var knight: PackedScene = load("res://scenes/enemies/knight.tscn")
	var archer: PackedScene = load("res://scenes/enemies/archer.tscn")
	var mage: PackedScene = load("res://scenes/enemies/mage.tscn")
	var waves: Array[AdventurerWave] = [
		_make_wave(420.0, [knight], 1.0, "A KNIGHT HAS ENTERED THE FLOOR"),
		_make_wave(270.0, [archer, mage], 1.3, "AN ARCHER AND A MAGE HAVE ENTERED THE FLOOR"),
		_make_wave(120.0, [knight, archer, mage], 1.6, "A RAIDING PARTY HAS ENTERED THE FLOOR"),
	]
	var mini_bosses: Node = _add(root, run, "MiniBosses", "res://scripts/run/mini_boss_schedule.gd")
	mini_bosses.set("waves", waves)

	# The fast pack enemy of each floor: Lurker, Stalker, Reaver. The
	# numbers are type ids (see EnemyRoster). Times are seconds into the
	# raid.
	var lurkers: Node = _add(root, run, "LurkerPacks", "res://scripts/run/pack_spawns.gd")
	lurkers.set("type_ids", PackedInt32Array([2, 6, 10]))
	lurkers.set("first_at", 180.0)
	lurkers.set("interval", 30.0)
	lurkers.set("pack_min", 6)
	lurkers.set("pack_max", 9)

	# The exploding elite of each floor: Volatile, Blight, Pyre. One at a
	# time at first.
	var elites: Node = _add(root, run, "Elites", "res://scripts/run/pack_spawns.gd")
	elites.set("type_ids", PackedInt32Array([3, 7, 11]))
	elites.set("first_at", 300.0)
	elites.set("interval", 40.0)
	elites.set("pack_min", 1)
	elites.set("pack_max", 1)
	elites.set("growth_per_minute", 0.4)
	elites.set("behind_player", false)
	return run


static func _make_wave(time_left: float, scenes: Array[PackedScene], health_scale: float, text: String) -> AdventurerWave:
	var wave: AdventurerWave = AdventurerWave.new()
	wave.time_left = time_left
	wave.scenes = scenes
	wave.health_scale = health_scale
	wave.text = text
	return wave


static func _add(root: Node3D, parent: Node, node_name: String, script_path: String) -> Node:
	var node: Node = Node.new()
	node.name = node_name
	node.set_script(load(script_path))
	parent.add_child(node)
	node.owner = root
	return node
