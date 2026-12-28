class_name AstralFill
extends RefCounted
## What is around the pieces of the Astral Sanctum: the bridges, the far view,
## the gateways, the launch rings, the arena, lamps that show the way, and the
## small things that break. Used once by AstralSanctum.

const _BLOOMS: int = 130
const _CRYSTALS: int = 60
const _JARS: int = 34
const _COLUMNS: int = 12
const _STONES: int = 6
const _TUFTS: int = 620
const _LAMP_GAP: float = 6.5
const _ARENA_COLUMNS: int = 12
const _ARENA: float = 20.6

var _world: AstralSanctum
var _chart: IslandChart


func _init(world: AstralSanctum) -> void:
	_world = world
	_chart = world.chart


func fill() -> void:
	_add_sky()
	_add_gateways()
	_add_rings()
	_add_arena()
	_add_guides()
	_add_prize()
	HangingRuins.new(_world, _chart).add()
	_scatter()


func _add_sky() -> void:
	var bridges: SkyBridges = SkyBridges.new()
	bridges.chart = _chart
	bridges.shape = _world.shape
	bridges.marble = AstralLook.get_marble()
	bridges.gold = AstralLook.get_gold()
	_world.add(bridges, "SkyBridges")
	var far: FarIsles = FarIsles.new()
	far.dice = _world.dice
	far.mood = _world.mood
	_world.add(far, "FarIsles")
	_world.add(WorldMotes.make(Color(0.80, 0.86, 1.0), 60, Vector3(0.0, 0.30, 0.0), 0.05, 1.5), "Motes")


## Behind the arrival stands the back of the ring the player came through.
func _add_gateways() -> void:
	_world.put(_world.add(AstralGateway.new(), "Gateway"), _world.arrival + Vector2(0.0, 13.5))
	for entry in _world.entries:
		var gate: AstralGateway = AstralGateway.new()
		gate.radius = 2.9
		gate.glow_color = Color(0.55, 0.62, 1.0)
		gate.deep_color = Color(0.16, 0.10, 0.36)
		_world.put(_world.add(gate, "SmallGateway"), entry + Vector2(signf(entry.x) * 1.5, 0.0), PI * 0.5)


func _add_rings() -> void:
	for row in _world.deal.rings:
		var ring: LaunchRing = LaunchRing.new()
		ring.position = _world.on_ground(row[0])
		ring.target = _world.on_ground(row[1])
		_world.add(ring, "LaunchRing")


## Pillars at the rim of the guardian's ground, and inlays of gold in it.
func _add_arena() -> void:
	var middle: Vector2 = _world.guardian_at
	for n in _ARENA_COLUMNS:
		var angle: float = TAU * (n + 0.5) / _ARENA_COLUMNS
		var at: Vector2 = middle + Vector2.from_angle(angle) * _ARENA
		# Open to the south, where the player comes from, and to the seal.
		if absf(cos(angle)) < 0.35 or _world.shape.is_pit(at, 2.5):
			continue
		AstralProps.add_column(_world, at, 8.0 + 1.5 * sin(n * 2.0), 1.7)
	for out: float in [6.0, 12.5, 17.5]:
		_world.add_mesh(AstralShapes.make_band(out, 0.26, 0.05, 64), AstralLook.get_gold(), _world.on_ground(middle) + Vector3.UP * 0.02, Vector3(PI * 0.5, 0.0, 0.0), false)


## Gold lamps on both sides of the way to the goal, and broken columns.
func _add_guides() -> void:
	var lamps: Array[Vector2] = []
	var z: float = _world.arrival.y - 11.0
	while z > _world.guardian_at.y + _ARENA + 2.0:
		for side: float in [-1.0, 1.0]:
			var at: Vector2 = Vector2(side * 4.6, z)
			if _chart.get_depth(at) > 1.5:
				lamps.append(at)
		z -= _LAMP_GAP
	AstralProps.add_lamps(_world, lamps)
	for isle_name: StringName in [&"arrival", &"hub"]:
		var isle: IslandChart.Isle = _chart.isles[isle_name]
		for side: float in [-1.0, 1.0]:
			AstralProps.add_column(_world, isle.at + Vector2(side * 6.4, -isle.radius * 0.78), 7.0, 1.4)
	_world.add_chest(_chart.isles[&"hub"].at + Vector2(-_chart.side * 6.5, 15.0))


## What waits at the end of the comet's slide.
func _add_prize() -> void:
	var at: Vector2 = _chart.isles[&"prize"].at
	_world.add_chest(at + Vector2(-1.6, 0.0))
	_world.add_chest(at + Vector2(1.6, 0.0))
	var jars: Array[Vector2] = []
	for n in 8:
		jars.append(at + Vector2.from_angle(TAU * n / 8.0) * 4.2)
	AstralProps.add_jars(_world, jars)
	_world.add_mesh(AstralShapes.make_band(3.0, 0.2, 0.05, 40), AstralLook.get_gold(), _world.on_ground(at) + Vector3.UP * 0.02, Vector3(PI * 0.5, 0.0, 0.0), false)


func _scatter() -> void:
	for at in _world.scatter(_STONES, 20.0, 3.0):
		var stone: AstralHangingStone = AstralHangingStone.new()
		stone.size = _world.dice.randf_range(3.6, 5.6)
		stone.height = _world.dice.randf_range(6.5, 9.5)
		_world.put(_world.add(stone, "AstralHangingStone"), at)
		_world.claim(at, 2.0)
	for at in _world.scatter(_COLUMNS, 9.0, 1.6):
		AstralProps.add_column(_world, at, _world.dice.randf_range(4.0, 7.5), 1.3)
		_world.claim(at, 1.4)
	AstralProps.add_crystals(_world, _take(_CRYSTALS, 4.5))
	AstralProps.add_jars(_world, _take(_JARS, 6.0))
	AstralProps.add_blooms(_world, _take(_BLOOMS, 2.6))
	AstralProps.add_tufts(_world, _take(_TUFTS, 1.1))


func _take(count: int, gap: float) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for at in _world.scatter(count, gap, 0.6):
		places.append(at)
	return places
