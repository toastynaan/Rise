extends ManualSkill
## Detonate, the Ashwalker's skill. Every Burning enemy within reach
## explodes, the nearest first, so the blasts run outward from the player.
## With nothing burning in reach it does nothing and stays ready.
##
## With the "scorched_earth" trait each leaves burning ground.
##
## Values read from the data file: cooldown, damage (of the one that
## explodes), splash (of those beside it), range, radius, ground_time,
## ground (damage of each tick of the burning ground).

## Seconds the blasts take to reach the edge.
const _SPREAD_TIME: float = 0.45
const _FORCE: float = 11.0
## An enemy that burns harder explodes harder: this many seconds of its fire.
const _BURN_SECONDS: float = 4.0
## The most blasts that hurt their neighbours, and the most fires left.
const _MAX_SPLASHES: int = 40
const _MAX_FIRES: int = 16
const _HIT_STOP: float = 0.05

## Enemies about to explode: [Foe, seconds from now, damage of its fire].
var _waiting: Array[Array] = []
var _splashes: int = 0
var _fires: int = 0


func _on_pressed() -> void:
	_find_burning(value("range", 12.0))
	if _waiting.is_empty():
		return
	_splashes = 0
	_fires = 0
	FireFx.ring(self, player.global_position, value("range", 12.0))
	GameEvents.camera_shake_requested.emit(clampf(0.2 + _waiting.size() * 0.015, 0.2, 0.7))
	HitStop.stop(_HIT_STOP)
	Sfx.play(&"spell")
	start_cooldown()


func _physics_process(delta: float) -> void:
	super(delta)
	for n in range(_waiting.size() - 1, -1, -1):
		_waiting[n][1] -= delta
		if _waiting[n][1] <= 0.0:
			_explode(_waiting[n][0], _waiting[n][2])
			_waiting.remove_at(n)


func _find_burning(reach: float) -> void:
	var origin: Vector3 = player.global_position
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		for index in horde.status.burn.find_near(origin, reach):
			var away: float = horde.get_agent_position(index).distance_to(origin)
			var power: float = horde.agents.status_powers[index * Status.COUNT + Status.Kind.BURNING]
			_waiting.append([Foe.from_swarm(horde, index), away / reach * _SPREAD_TIME, power * _BURN_SECONDS])
	for enemy in BurnRules.get_burning_bosses(self):
		if enemy.get_flat_distance_to(origin) <= reach + enemy.radius:
			_waiting.append([Foe.from_boss(enemy), 0.1, 0.0])


func _explode(foe: Foe, fire_damage: float) -> void:
	if not foe.is_alive():
		return
	var place: Vector3 = foe.get_position()
	var way: Vector3 = place - player.global_position
	way.y = 0.0
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), _FORCE)
	hit.damage += fire_damage
	hit.shreds = true
	foe.strike(hit, way.normalized())
	if _splashes < _MAX_SPLASHES:
		_splashes += 1
		Hits.circle(self, place, value("radius", 1.9), make_hit(HitInfo.Kind.BLUNT, value("splash"), _FORCE * 0.6))
	FireFx.burst(self, place + Vector3.UP * 0.8, value("radius", 1.9))
	if player.traits.has(&"scorched_earth") and _fires < _MAX_FIRES:
		_fires += 1
		var ground_hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("ground"), 0.0)
		FirePatches.light(self, place, 1.3, value("ground_time", 4.0) * player.stats.get_duration_multiplier(), ground_hit)
	Sfx.play(&"blast", -9.0)
