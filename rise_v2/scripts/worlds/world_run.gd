class_name WorldRun
extends RefCounted
## Builds the "Run" node of a world: the clock, the pacing, the packs and the
## parties of rivals. The forest has its own in tools/forest_run.gd.
##
## Change this file to tune who arrives when on the floors below the forest.
## Times are shares of the floor's clock, so a shorter floor keeps the shape.

const _KNIGHT: String = "res://scenes/enemies/knight.tscn"
const _ARCHER: String = "res://scenes/enemies/archer.tscn"
const _MAGE: String = "res://scenes/enemies/mage.tscn"


static func make(world: WorldFloor) -> RunDirector:
	var run: RunDirector = RunDirector.new()
	run.floor_time = world.floor_time
	var pacing: RaidPacing = RaidPacing.new()
	pacing.name = "Pacing"
	run.add_child(pacing)
	run.add_child(_make_parties(world))
	run.add_child(_make_pack("LurkerPacks", 2, world.floor_time * 0.18, 30.0, Vector2i(6, 10), true))
	run.add_child(_make_pack("Elites", 3, world.floor_time * 0.35, 38.0, Vector2i(1, 2), false))
	return run


static func _make_parties(world: WorldFloor) -> AdventurerParties:
	var parties: AdventurerParties = AdventurerParties.new()
	parties.name = "Parties"
	var clock: float = world.floor_time
	parties.plans = [
		_make_plan(clock * 0.10, [_KNIGHT, _ARCHER], 1.0, true),
		_make_plan(clock * 0.28, [_MAGE, _ARCHER], 1.2, false),
		_make_plan(clock * 0.46, [_KNIGHT, _MAGE], 1.4, true),
		_make_plan(clock * 0.64, [_KNIGHT, _KNIGHT, _ARCHER], 1.5, true),
		_make_plan(clock * 0.82, [_KNIGHT, _ARCHER, _MAGE, _MAGE], 1.8, false)] as Array[PartyPlan]
	var places: PackedVector3Array = PackedVector3Array()
	for entry in world.entries:
		places.append(world.on_ground(entry))
	parties.entries = places
	parties.way_down = world.on_ground(world.way_down)
	return parties


static func _make_plan(enters_at: float, members: Array[String], strength: float, has_key: bool) -> PartyPlan:
	var plan: PartyPlan = PartyPlan.new()
	plan.enters_at = enters_at
	for path in members:
		plan.members.append(load(path))
	plan.strength = strength
	plan.has_key = has_key
	return plan


static func _make_pack(pack_name: String, type_id: int, first_at: float, interval: float, size: Vector2i, is_behind: bool) -> Node:
	var pack: Node = Node.new()
	pack.set_script(preload("res://scripts/run/pack_spawns.gd"))
	pack.name = pack_name
	pack.set("type_ids", PackedInt32Array([type_id]))
	pack.set("first_at", first_at)
	pack.set("interval", interval)
	pack.set("pack_min", size.x)
	pack.set("pack_max", size.y)
	pack.set("behind_player", is_behind)
	return pack
