extends "res://tests/test_harness.gd"
## Checks that every forest ForestDealer can deal is fair, and that every
## spot can be reached. The deals are only data, so thousands take a moment.
## Run with: tests/run_all.sh forest_deal

const LEVEL: String = "res://scenes/floors/forest.tscn"
const _DEALS: int = 3000

var spots: ForestSpots


func _get_scene_path() -> String:
	ForestDeal.next_seed = 7
	return LEVEL


func _run_tests() -> void:
	spots = ForestDeal.find(arena).spots
	await frames(30)
	_test_deals()
	_test_reach()


func _test_deals() -> void:
	section("Dealing %d forests" % _DEALS)
	var bad: Dictionary = {"shrine near the first path": 0, "chest near the first path": 0, "shrine across the river": 0, "heart across the river": 0, "one place on each spot": 0}
	var seen: Dictionary = {}
	for luck in _DEALS:
		var plan: ForestPlan = ForestDealer.deal(luck, spots)
		var shrines: Array = ForestDealer.SHRINES.map(func(place: String) -> Vector3: return plan.places[place])
		var chests: Array = ForestDealer.CHESTS.map(func(place: String) -> Vector3: return plan.places[place])
		bad["shrine near the first path"] += int(not shrines.any(ForestDealer.is_near_first_path))
		bad["chest near the first path"] += int(not chests.any(ForestDealer.is_near_first_path))
		bad["shrine across the river"] += int(not shrines.any(ForestDealer.is_across))
		bad["heart across the river"] += int(not ForestDealer.is_across(plan.places["HeartTree"]))
		var used: Dictionary = {}
		for spot: Vector3 in plan.places.values() + Array(plan.ruins) + Array(plan.rocks) + Array(plan.boulders):
			used[spot] = true
		bad["one place on each spot"] += int(used.size() != plan.places.size() + ForestDealer.RUINS + ForestDealer.ROCKS + ForestDealer.STONES + ForestDealer.BOULDERS)
		seen[str(plan.places) + str(plan.room_contents) + str(plan.room_gates)] = true
	for rule: String in bad:
		check("always: " + rule, bad[rule] == 0, "%d broken" % bad[rule])
	check("hardly two are the same", seen.size() > _DEALS * 0.99, "%d different" % seen.size())
	var moods: Array[int] = []
	for n in 30:
		moods.append(ForestDealer.deal(ForestDeal.roll(spots), spots).mood)
	check("three in a row never share a mood", range(2, 30).all(func(n: int) -> bool: return moods[n] != moods[n - 1] and moods[n] != moods[n - 2] and moods[n - 1] != moods[n - 2]), str(moods))
	var first: ForestPlan = ForestDealer.deal(42, spots)
	var again: ForestPlan = ForestDealer.deal(42, spots)
	check("the same seed gives the same forest", first.places == again.places and first.room_contents == again.room_contents and first.room_gates == again.room_gates and first.glades == again.glades and first.rocks == again.rocks and first.mood == again.mood)


## Holds for every seed, because the spots are always the same.
func _test_reach() -> void:
	section("Ways to every spot")
	var paths: WorldPaths = arena.get_node("WorldPaths")
	var lost: Array[Vector3] = []
	var all: PackedVector3Array = spots.large.duplicate()
	all.append_array(spots.small)
	all.append_array(spots.entries)
	for spot in all:
		var way: PackedVector3Array = paths.get_path_between(player.global_position, spot)
		if way.is_empty() or (way[-1] - spot).slide(Vector3.UP).length() > 3.0:
			lost.append(spot)
	check("each can be reached with every gate shut", lost.is_empty(), "%d spots, cut off: %s" % [all.size(), lost])
