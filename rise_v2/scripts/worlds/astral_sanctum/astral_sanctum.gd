class_name AstralSanctum
extends WorldFloor
## Floor 6, the last one: islands that hang in the night, and the core inside
## an immense broken ring.
##
## This is the plan. IslandChart says where the islands are and what joins
## them. IslandDeal puts the pieces on them (the *_piece.gd files). What lies
## around the pieces is added here and in AstralFill.
##
## What moves the rules of the world while one plays is RuleShifts.

const _MOODS: Array[String] = ["violet_hour", "drowned_stars"]
const _ARENA: float = 20.0

var chart: IslandChart
var deal: IslandDeal


func _plan() -> void:
	mood = load("res://resources/worlds/astral_sanctum/%s.tres" % _MOODS[dice.randi_range(0, 1)])
	is_floating = true
	hazard = WorldHazard.Kind.VOID
	chart = IslandChart.new(dice)
	arrival = chart.isles[&"arrival"].at
	guardian_at = Vector2(0.0, -62.0)
	way_down = Vector2(0.0, -93.0)
	chart.shape_land(shape)
	shape.roll(0.9, 24.0, luck)
	shape.level(arrival, 7.0, 5.0)
	shape.level(guardian_at, _ARENA + 2.0, 8.0, chart.isles[&"goal"].height)
	shape.level(way_down, 9.0, 6.0, chart.isles[&"goal"].height)
	claim(arrival, 9.0)
	claim(guardian_at, _ARENA + 1.0)
	claim(way_down, 8.0)
	claim(chart.isles[&"prize"].at, 5.0)
	_add_entries()
	deal = IslandDeal.new(self, chart)
	deal.deal()
	_lay_paths()


## Rivals come through small gateways at the outer ends of the flanks.
func _add_entries() -> void:
	for isle_name: StringName in [&"high_far", &"high_end", &"low_far", &"low_end"]:
		var isle: IslandChart.Isle = chart.isles[isle_name]
		var at: Vector2 = isle.at + Vector2(signf(isle.at.x), 0.0).rotated(dice.randf_range(-0.3, 0.3)) * (isle.radius - 5.0)
		entries.append(at)
		claim(at, 3.5)


## Marble leads from the middle of every island to its bridges. The way to the
## goal is the widest, and floors of marble lie at both of its ends.
func _lay_paths() -> void:
	for bridge in chart.bridges:
		for n in bridge.points.size() - 1:
			_claim_mouths(IslandChart.flat(bridge.points[n]), IslandChart.flat(bridge.points[n + 1]), bridge.half_width)
			shape.paint_line(WorldShape.PATH, IslandChart.flat(bridge.points[n]), IslandChart.flat(bridge.points[n + 1]), 1.5, 3.0)
	for isle: IslandChart.Isle in chart.isles.values():
		for way in isle.ways:
			shape.paint_line(WorldShape.PATH, isle.at, isle.at + way * isle.radius * 0.6, 1.5, 3.0)
			claim_line(isle.at, isle.at + way * isle.radius, 2.4)
	shape.paint_line(WorldShape.PATH, arrival + Vector2(0.0, 12.0), guardian_at, 2.6, 4.2)
	shape.paint_disc(WorldShape.WORN, arrival, 6.0, 9.0)
	shape.paint_disc(WorldShape.WORN, guardian_at, _ARENA - 4.0, _ARENA + 2.0)
	shape.paint_disc(WorldShape.WORN, way_down, 6.0, 10.0)


## Keeps the place free where a way meets an island.
func _claim_mouths(from: Vector2, to: Vector2, half_width: float) -> void:
	var steps: int = ceili(from.distance_to(to))
	for n in steps:
		var at: Vector2 = from.lerp(to, float(n) / steps)
		var depth: float = chart.get_depth(at)
		if depth > -1.0 and depth < 3.0:
			claim(at, half_width + 0.8)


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
	isles.floor_material = AstralLook.make_floor(mood)
	isles.chart = chart


func _fill() -> void:
	var edge: VoidEdge = VoidEdge.new()
	edge.shape = shape
	add(edge, "VoidEdge")
	add(RuleShifts.new(), "RuleShifts")
	AstralFill.new(self).fill()


func _add_goal() -> void:
	super()
	put(add(CoreOrrery.new(), "CoreOrrery"), way_down)


func get_views() -> Dictionary:
	var hub: Vector2 = chart.isles[&"hub"].at
	var comet: Array[Vector3] = chart.comet.points
	return {
		"arrival": [arrival, 0.0, -10.0],
		"gateway": [arrival + Vector2(4.0, -2.0), 170.0, -2.0],
		"hub": [hub + Vector2(0.0, 8.0), 0.0, -10.0],
		"play": [hub + Vector2(0.0, -4.0), 48.0 * chart.side, -14.0],
		"comet": _look(IslandChart.flat(comet[0].lerp(comet[1], 0.45)), IslandChart.flat(comet[2]), -12.0),
		"high_flank": _look(chart.isles[&"high_far"].at, way_down, -8.0),
		"low_flank": _look(chart.isles[&"low_near"].at, way_down, -8.0),
		"bridge": _look(Vector2(0.0, 4.0), way_down, -4.0),
		"goal": [guardian_at + Vector2(0.0, 27.0), 0.0, 4.0]}


## A view from one place to another, `pitch` in degrees.
func _look(from: Vector2, to: Vector2, pitch: float) -> Array:
	return [from, rad_to_deg(atan2(from.x - to.x, from.y - to.y)), pitch]
