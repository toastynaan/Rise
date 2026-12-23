extends ManualSkill
## Wear the Beast, the class skill of the Spirit Pugilist (Borrowed Strength).
## The player leaps into the enemy they aim at and wears its body. It takes
## the blows first and strikes what it runs into, once a second with its own
## strength (see BorrowedBlow). It bursts open at the end or when it is beaten
## down, and the player lands a heavy blow. A normal enemy dies of it. A heavy
## one comes back out alive and bitten.
##
## On a boss the leap lands as a heavy blow and bites a Marked one.
##
## Values read from the data file: cooldown, damage (of the body), range,
## time, absorb (share of the player's max health), burst (damage of the last
## blow), radius, status_time, status_power.

enum Phase { NONE, LEAP, WORN }

const _LEAP_TIME: float = 0.3
const _HOP: float = 4.5
const _REACH: float = 1.1
const _TOUCH_AGAIN: float = 0.7
const _STRENGTH_GAP: float = 1.0
const _FORCE: float = 9.0
const _HEAVY_SCALE: float = 1.6
## The leap picks whoever is closest to the middle of the view.
const _MOST_ASIDE: float = 4.0

var _phase: Phase = Phase.NONE
var _left: float = 0.0
var _target: Foe
var _body: WornBody
var _store: RiftStore
var _strength: int = 0
var _strength_wait: float = 0.0
var _scale: float = 1.0
## The tick from which each can be run into again, by key.
var _touched: Dictionary = {}


func is_worn() -> bool:
	return _phase == Phase.WORN


func ignores_crowd() -> bool:
	return _phase != Phase.NONE


func blocks_jump() -> bool:
	return _phase == Phase.LEAP


func _on_pressed() -> void:
	if _phase != Phase.NONE or HordeSim.find(self) == null:
		return
	_target = _find_target()
	if _target == null:
		return
	_phase = Phase.LEAP
	_left = _LEAP_TIME
	start_cooldown()
	player.health.block_damage_for(_LEAP_TIME + 0.2)
	Sfx.play(&"dash", -2.0)


func adjust_velocity(velocity: Vector3, _on_floor: bool, _delta: float) -> Vector3:
	if _phase != Phase.LEAP:
		return velocity
	var way: Vector3 = RiftSpots.flat(_target.get_position() - player.global_position)
	var ratio: float = _left / _LEAP_TIME
	var speed: Vector3 = way / maxf(_left, 0.05)
	return Vector3(speed.x, _HOP * (ratio - 0.5) * 2.0, speed.z).limit_length(70.0)


func after_move(_on_floor: bool) -> void:
	if _phase == Phase.NONE:
		return
	_left -= get_physics_process_delta_time()
	if _phase == Phase.LEAP:
		if _left <= 0.02 or RiftSpots.flat_distance(player.global_position, _target.get_position()) < 0.8:
			_arrive()
		return
	_run_into()
	if _left <= 0.0 or _body.absorb_left <= 0.0:
		_burst()


func _exit_tree() -> void:
	if _phase != Phase.WORN:
		return
	# The tree is busy here, so nobody is bitten and nothing shown.
	if is_instance_valid(_body):
		_body.queue_free()
	if _store != null:
		_store.let_out(player.global_position)


func _find_target() -> Foe:
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var best: Foe = null
	var best_score: float = INF
	for foe in LightningTargets.around(self, player.global_position, value("range", 15.0)):
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - player.global_position)
		var aside: float = absf(offset.dot(way.cross(Vector3.UP)))
		var edge: float = foe.get_boss().radius if foe.get_boss() != null else 0.0
		if offset.dot(way) < 0.0 or aside - edge > _MOST_ASIDE or not foe.is_alive():
			continue
		var score: float = maxf(aside - edge, 0.0) * 2.0 + offset.length() * 0.3
		if score < best_score:
			best_score = score
			best = foe
	return best


func _arrive() -> void:
	var horde: HordeSim = HordeSim.find(self)
	var index: int = _target.get_index()
	if index == -1:
		# A boss, or somebody who died on the way.
		_phase = Phase.NONE
		_land_blow(value("burst"))
		if _target.is_alive():
			horde.status.marks.bite_foe(_target, definition.id)
		return
	var type_id: int = horde.agents.type_ids[index]
	var is_heavy: bool = horde.is_agent_heavy(index)
	_strength = BorrowedBlow.read(horde, type_id)
	_scale = _HEAVY_SCALE if is_heavy else 1.0
	_store = RiftStore.new(horde)
	if is_heavy:
		_store.take(index, true)
	else:
		horde.status.marks.kill(index, definition.id, Vector3.ZERO, 0.0, true)
	_wear(horde.enemy_types[type_id].body_scale)


func _wear(body_scale: float) -> void:
	_phase = Phase.WORN
	_left = value("time", 5.0) * player.stats.get_duration_multiplier()
	_strength_wait = 0.0
	_touched.clear()
	_body = WornBody.new()
	_body.player = player
	_body.size = maxf(body_scale, 0.9) * 1.18
	_body.tint = BorrowedBlow.COLORS[_strength]
	_body.absorb_left = player.health.max_health * value("absorb", 0.4)
	Level.of(self).add_child(_body)
	var rule: BorrowedStrengthRule = BorrowedStrengthRule.find(self)
	if rule != null:
		rule.worn = _strength
	KiFx.ring(self, player.global_position, 2.0)
	Sfx.play(&"grasp", -4.0)


func _run_into() -> void:
	_strength_wait -= get_physics_process_delta_time()
	var now: int = Engine.get_physics_frames()
	var hit: HitInfo = null
	var way: Vector3 = Vector3.ZERO
	for foe in LightningTargets.around(self, player.global_position, _REACH * _body.size):
		if now < int(_touched.get(foe.get_key(), 0)):
			continue
		_touched[foe.get_key()] = now + roundi(_TOUCH_AGAIN * Engine.physics_ticks_per_second)
		if hit == null:
			hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _scale, _FORCE)
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - player.global_position)
		way = offset.normalized() if offset.length() > 0.05 else player.get_facing_direction()
		foe.strike(hit, way)
	if hit != null and _strength_wait <= 0.0:
		_strength_wait = _STRENGTH_GAP
		BorrowedBlow.perform(self, _strength, player.global_position, way, hit.damage, definition.id)


func _burst() -> void:
	_take_off()
	KiFx.burst(self, player.global_position, value("radius", 3.5), Vector3.ZERO, 0.0)
	BloodFx.burst(self, player.global_position + Vector3.UP, 1.6)
	_land_blow(value("burst"))


## The heavy one stands beside the player again, bitten.
func _take_off() -> void:
	_phase = Phase.NONE
	var rule: BorrowedStrengthRule = BorrowedStrengthRule.find(self)
	if rule != null:
		rule.worn = -1
	if is_instance_valid(_body):
		_body.queue_free()
	var horde: HordeSim = HordeSim.find(self)
	if _store == null or _store.get_count() == 0 or horde == null:
		return
	for serial in _store.spill(player.global_position + player.get_facing_direction() * 1.5, 1):
		var index: int = horde.agents.find(serial)
		if index != -1:
			horde.status.marks.mark(index)
			horde.status.marks.bite(index, definition.id)
	_store.let_out(player.global_position)


func _land_blow(damage: float) -> void:
	var place: Vector3 = player.global_position
	var radius: float = value("radius", 3.5) * player.stats.get_area_multiplier()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, damage, 13.0)
	KiRules.find(self).open_blow(hit, place, player.get_facing_direction())
	Hits.circle(self, place, radius, hit)
	Destruction.blast(get_tree(), place, radius * 0.7, 16.0)
	KiFx.ring(self, place, radius)
	DustClouds.puff(self, place, 1.8)
	player.health.block_damage_for(0.3)
	GameEvents.camera_shake_requested.emit(0.55)
	Sfx.play(&"blast", -3.0)
