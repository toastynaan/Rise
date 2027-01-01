extends TraitRule
## Never Stand Still, the Shadowboxer's Specialization step. While running,
## the player jabs every enemy they pass within 2 m, up to five a second.
## Standing still for a second ends it until they run again. When the crowd
## holds them up, they jab those in their way instead.

const _NAME: StringName = &"never_stand_still"
const _REACH: float = 2.0
const _MOST: int = 5
const _STILL: float = 1.0
const _FORCE: float = 3.0
const _CHEST: Vector3 = Vector3(0.0, 1.2, 0.0)

var _ki: KiRules
var _passed: PassedEnemies = PassedEnemies.new()
var _limit: PerSecond = PerSecond.new(_MOST)
var _still_time: float = _STILL


func _on_horde_ready() -> void:
	_ki = KiRules.find(self)
	_passed.reach = _REACH
	_passed.again_after = 1.0


func _step(delta: float) -> void:
	var way: Vector3 = player.get_move_direction()
	_still_time = 0.0 if way.length() > 0.1 else _still_time + delta
	if _still_time >= _STILL:
		return
	_passed.step(player)
	for index in _passed.fresh:
		if horde.agents.healths[index] > 0.0:
			_jab(Foe.from_swarm(horde, index))
	for enemy in _passed.fresh_bosses:
		_jab(Foe.from_boss(enemy))
	if way.length() > 0.1 and not PassedEnemies.is_running(player):
		_jab_ahead(way)


## Jabs whoever is in the way and was not jabbed within the last second.
func _jab_ahead(way: Vector3) -> void:
	var now: int = Engine.get_physics_frames()
	for index in horde.query_circle(player.global_position, _REACH):
		var serial: int = horde.agents.serials[index]
		var offset: Vector3 = RiftSpots.flat(horde.agents.positions[index] - player.global_position)
		if horde.agents.healths[index] <= 0.0 or offset.dot(way) <= 0.0:
			continue
		if now - int(_passed.ticks.get(serial, -1000)) < Engine.physics_ticks_per_second:
			continue
		_passed.ticks[serial] = now
		_jab(Foe.from_swarm(horde, index))
		return


func _jab(foe: Foe) -> void:
	if not _limit.claim():
		return
	var place: Vector3 = foe.get_position()
	var way: Vector3 = RiftSpots.flat(place - player.global_position).normalized()
	KiFx.punch(player, player.global_position + _CHEST, place + _CHEST, 0.8, false)
	foe.strike(_ki.make_hit(_NAME, _ki.get_punch_damage(), _FORCE), way)
	_ki.note_punch(place, way)
	Sfx.play(&"impact", -10.0)
