extends RefCounted
## Builds the "Run" node of the forest: the clock, the pacing, the packs and
## the parties of adventurers. Used by tools/build_forest.gd.
##
## This is the file to change when tuning who arrives and when. Times are
## seconds into the raid.

const _FLOOR_TIME: float = 780.0


static func build(root: Node3D, entries: Array[Vector3], way_down: Vector3) -> void:
	var run: Node = _add(root, root, "Run", "res://scripts/run/run_director.gd")
	run.set("floor_time", _FLOOR_TIME)
	_add(root, run, "Pacing", "res://scripts/run/raid_pacing.gd")

	var knight: PackedScene = load("res://scenes/enemies/knight.tscn")
	var archer: PackedScene = load("res://scenes/enemies/archer.tscn")
	var mage: PackedScene = load("res://scenes/enemies/mage.tscn")
	var plans: Array[PartyPlan] = [
		_make_plan(100.0, [knight], 0.6, true),
		_make_plan(210.0, [archer, mage], 0.8, false),
		_make_plan(320.0, [mage], 1.1, true),
		_make_plan(420.0, [knight, archer, archer], 1.1, false),
		_make_plan(530.0, [knight, mage], 1.4, true),
		_make_plan(640.0, [knight, knight, archer, mage], 1.6, false),
	]
	var parties: Node = _add(root, run, "Parties", "res://scripts/adventurers/adventurer_parties.gd")
	parties.set("plans", plans)
	parties.set("entries", PackedVector3Array(entries))
	parties.set("way_down", way_down)

	# Lurkers, from behind the player.
	var lurkers: Node = _add(root, run, "LurkerPacks", "res://scripts/run/pack_spawns.gd")
	lurkers.set("type_ids", PackedInt32Array([2]))
	lurkers.set("first_at", 200.0)
	lurkers.set("interval", 32.0)
	lurkers.set("pack_min", 6)
	lurkers.set("pack_max", 9)

	# Volatile elites, one at a time at first.
	var elites: Node = _add(root, run, "Elites", "res://scripts/run/pack_spawns.gd")
	elites.set("type_ids", PackedInt32Array([3]))
	elites.set("first_at", 340.0)
	elites.set("interval", 42.0)
	elites.set("pack_min", 1)
	elites.set("pack_max", 1)
	elites.set("growth_per_minute", 0.4)
	elites.set("behind_player", false)


static func _make_plan(enters_at: float, members: Array[PackedScene], strength: float, has_key: bool) -> PartyPlan:
	var plan: PartyPlan = PartyPlan.new()
	plan.enters_at = enters_at
	plan.members = members
	plan.strength = strength
	plan.has_key = has_key
	return plan


static func _add(root: Node3D, parent: Node, node_name: String, script_path: String) -> Node:
	var node: Node = Node.new()
	node.name = node_name
	node.set_script(load(script_path))
	parent.add_child(node)
	node.owner = root
	return node
