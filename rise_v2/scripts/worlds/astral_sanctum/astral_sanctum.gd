class_name AstralSanctum
extends WorldFloor
## Floor 6, the last one: islands that hang in the night, and the core inside
## an immense broken ring.
##
## This is the plan. It deals the islands (IslandChart), then the pieces over
## them. The pieces are the *_piece.gd files beside this one.

const _MOODS: Array[String] = ["violet_hour", "drowned_stars"]

var chart: IslandChart


func _plan() -> void:
	mood = load("res://resources/worlds/astral_sanctum/%s.tres" % _MOODS[dice.randi_range(0, 1)])
	is_floating = true
	hazard = WorldHazard.Kind.VOID
	chart = IslandChart.new(dice)
	arrival = chart.isles[&"arrival"].at
	guardian_at = Vector2(0.0, -62.0)
	way_down = Vector2(0.0, -92.0)
	chart.shape_land(shape)
	shape.level(arrival, 7.0, 5.0)
	shape.level(guardian_at, 24.0, 8.0, chart.isles[&"goal"].height)
	shape.level(way_down, 9.0, 6.0, chart.isles[&"goal"].height)
	for isle_name: StringName in [&"high_far", &"high_end", &"low_far", &"low_end"]:
		var isle: IslandChart.Isle = chart.isles[isle_name]
		entries.append(isle.at + Vector2(signf(isle.at.x), 0.0) * (isle.radius - 6.0))


func _finish_shape() -> void:
	shape.smooth(4)
	shape.limit_grade()
	shape.dig(func(at: Vector2) -> bool: return not chart.is_land(at))


func set_ground(land: WorldGround) -> void:
	land.set_script(AstralGround)
	var isles: AstralGround = land as Node as AstralGround
	isles.shape = shape
	isles.ground = ground
	isles.is_floating = true
	isles.side_material = AstralLook.get_island_rock()
	isles.rim_material = AstralLook.get_marble(0.0, 1.0)
	isles.chart = chart


func _fill() -> void:
	var bridges: SkyBridges = SkyBridges.new()
	bridges.chart = chart
	bridges.shape = shape
	bridges.marble = AstralLook.get_marble()
	bridges.gold = AstralLook.get_gold()
	add(bridges, "SkyBridges")
	var far: FarIsles = FarIsles.new()
	far.dice = dice
	far.mood = mood
	add(far, "FarIsles")
	var edge: VoidEdge = VoidEdge.new()
	edge.shape = shape
	add(edge, "VoidEdge")
	add(RuleShifts.new(), "RuleShifts")
	put(add(GatewayRing.new(), "Gateway"), arrival + Vector2(0.0, 13.0))
	put(add(CoreOrrery.new(), "CoreOrrery"), way_down)
	add(WorldMotes.make(AstralLook.CYAN, 50, Vector3(0.0, 0.35, 0.0), 0.05, 1.6), "Motes")


func get_views() -> Dictionary:
	var high: IslandChart.Isle = chart.isles[&"high_near"]
	return {
		"arrival": [arrival, 0.0, -10.0],
		"back": [arrival, 180.0, -4.0],
		"hub": [chart.isles[&"hub"].at + Vector2(0.0, 12.0), 0.0, -8.0],
		"flank": [high.at, 180.0 + 150.0 * chart.side, -12.0],
		"bridge": [Vector2(0.0, 8.0), 8.0, -14.0],
		"goal": [guardian_at + Vector2(0.0, 28.0), 0.0, 6.0]}
