class_name DebrisStorm
extends Ability
## Debris Storm (Force). Running pulls stones off the floor. They circle
## the player and hit what they touch. On a sharp turn they keep going the
## way the player was running.
##
## Values read from the data file: damage, cooldown (seconds between two
## flings), stones (the most that circle), per_stone (meters run for each),
## circle (radius), speed (of a flung stone), size, fan (radians a fling
## spreads over), chunks (1: loose wall chunks join in), knocks_down (1:
## a stone knocks down what it hits), returns (1: arrows are sent back),
## landslide (1: flung stones roll on), obeys (1: The Room Obeys), bones
## (1: Bone Belt, a Grave Tide transformation. See BoneBelt), hang
## (seconds: Hanging Stones, a Skyhold transformation. See HangingStones),
## ghosts (1: Ghost Stones, an Out of Body transformation. See GhostStones).
##
## The stones are only drawn. StonePainter shows them all in one batch.
## Real wall chunks that join in are StormChunks.

## Archers ask the nodes in this group whether a stone stops their arrow.
## Not ArrowGuard.GROUP: those cut an arrow, a stone sends it back.
const GUARD_GROUP: String = "arrow_returners"

const _SPIN_SPEED: float = 3.6
const _MIN_RUN: float = 4.0
## A turn is sharp when the way the player runs changes by more than this
## within this many ticks (a third of a second).
const _TURN_COS: float = 0.5
const _TURN_TICKS: int = 20
const _TOUCH_GAP: float = 0.45
const _STONES_PER_EXTRA: int = 2
const _FLING_SCALE: float = 2.0
const _FORCE: float = 8.0
const _FLING_FORCE: float = 15.0
const _FLING_RANGE: float = 17.0
const _ROLL_RANGE: float = 28.0
const _ROLL_GROWTH: float = 1.7
## How fast a flung stone bends toward an enemy ahead, in radians a second.
const _BEND: float = 1.6
const _CHUNK_WEIGHT: float = 4.0
const _MAX_CHUNKS: int = 4
const _CHUNK_REACH: float = 3.0
const _OBEY_CIRCLE: float = 5.0
const _OBEY_BODIES: int = 20
const _OBEY_SPEED: float = 6.5
const _RETURN_SCALE: float = 3.0
## Bones are lighter: wider than a stone, and they stop sooner.
const _BONES_SIZE: float = 0.85
const _BONES_HITS: int = 3
## Hanging Stones: how wide each one strikes where it drops.
const _DROP_RADIUS: float = 1.5


## One stone, circling or flung.
class Stone:
	var position: Vector3
	var previous: Vector3
	var velocity: Vector3 = Vector3.ZERO
	var is_flung: bool = false
	var travelled: float = 0.0
	var hits_left: int = 1
	var size: float = 0.4
	var turn: float = randf() * TAU
	## Enemies a flung stone has hit, by serial or instance id.
	var touched: Dictionary = {}
	## The grave whose bones fly here in place of a stone, or null.
	var grave: Grave


var _stones: Array[Stone] = []
var _chunks: Array[WallChunk] = []
## Serials of the enemies lifted by The Room Obeys.
var _lifted: Array[int] = []
var _run_distance: float = 0.0
var _spin: float = 0.0
var _fling_wait: float = 0.0
var _tick: int = 0
## The way the player ran in the last ticks. Zero when standing.
var _trail: Array[Vector3] = []
## Seconds before a circling stone can hit an enemy again, by serial.
var _recent: Dictionary = {}
var _painter: StonePainter
var _belt: BoneBelt = BoneBelt.new()
var _ghosts: GhostStones = GhostStones.new()
var _bone_painter: StonePainter
var _horde: HordeSim


func _ready() -> void:
	add_to_group(GUARD_GROUP)
	_painter = StonePainter.new()
	add_child(_painter)
	_bone_painter = StonePainter.new()
	_bone_painter.shows_bones = true
	add_child(_bone_painter)


func _exit_tree() -> void:
	_release_chunks()


func get_cooldown_ratio() -> float:
	return clampf(_fling_wait / value("cooldown", 2.0), 0.0, 1.0)


func get_stone_count() -> int:
	return _count_circling() + _chunks.size()


func _physics_process(delta: float) -> void:
	_horde = HordeSim.find(self)
	if _horde == null or not _horde.is_running():
		return
	_tick += 1
	_fling_wait -= delta * get_rate()
	shot_share = _get_stone_share()
	for key: int in _recent.keys():
		_recent[key] -= delta
		if _recent[key] <= 0.0:
			_recent.erase(key)
	_gather(delta)
	if is_on("bones"):
		_gather_bones(delta)
	_circle(delta)
	if is_on("ghosts"):
		_ghosts.circle(player, _get_circle_radius(), delta)
	if is_on("obeys"):
		_lift_bodies()
	_watch_turn()
	_fly(delta)
	_painter.show_stones(_stones)
	_bone_painter.show_stones(_stones)


func get_overflow() -> float:
	return maxf(get_rate() / (MOST_PER_SECOND * _TOUCH_GAP), 1.0)


## Seconds before a circling stone can hit the same enemy again.
func _get_touch_gap() -> float:
	return _TOUCH_GAP * get_overflow() / get_rate()


## Each extra projectile adds two stones to the circle.
func _get_most_stones() -> int:
	return int(value("stones", 6.0)) + _STONES_PER_EXTRA * get_extra_count()


## All stones hit alike, so the weaker extra ones make each a little weaker.
func _get_stone_share() -> float:
	var own: float = value("stones", 6.0) / _STONES_PER_EXTRA
	return (own + EXTRA_SHARE * _count_extra()) / (own + get_extra_count())


## Pulls stones off the floor as the player runs.
func _gather(delta: float) -> void:
	var speed: float = player.get_horizontal_speed()
	if speed < _MIN_RUN or not player.is_on_floor():
		return
	_run_distance += speed * delta
	# A larger circle fills in the same time.
	var per_stone: float = value("per_stone", 3.0) * value("stones", 6.0) / _get_most_stones()
	if _run_distance >= per_stone:
		_run_distance = 0.0
		if _count_circling() < _get_most_stones():
			var stone: Stone = Stone.new()
			stone.size = value("size", 0.4) * randf_range(0.85, 1.2)
			stone.position = player.global_position
			stone.previous = stone.position
			_stones.append(stone)
	if is_on("chunks") and _tick % 10 == 0 and _chunks.size() < _MAX_CHUNKS:
		for chunk in ChunkFlight.find_loose(self, global_position, _CHUNK_REACH):
			if _chunks.size() < _MAX_CHUNKS:
				chunk.freeze = true
				_chunks.append(chunk)


## Bone Belt. The bones of a grave take the place of a stone.
func _gather_bones(delta: float) -> void:
	if player.get_horizontal_speed() < _MIN_RUN:
		return
	var grave: Grave = _belt.lift(player, delta)
	if grave == null:
		return
	var bones: Stone = Stone.new()
	bones.grave = grave
	bones.size = _BONES_SIZE
	bones.position = grave.position
	bones.previous = bones.position
	if _count_circling() >= _get_most_stones():
		for n in _stones.size():
			if not _stones[n].is_flung and _stones[n].grave == null:
				_stones.remove_at(n)
				break
	_stones.append(bones)


func _count_circling() -> int:
	var count: int = 0
	for stone in _stones:
		if not stone.is_flung:
			count += 1
	return count


## Moves everything that circles, and hits what it touches.
func _circle(delta: float) -> void:
	_spin += _SPIN_SPEED * delta
	for n in range(_chunks.size() - 1, -1, -1):
		if not is_instance_valid(_chunks[n]) or _chunks[n].is_queued_for_deletion():
			_chunks.remove_at(n)
	var total: int = _count_circling() + _chunks.size()
	var radius: float = _get_circle_radius()
	var place: int = 0
	for stone in _stones:
		if stone.is_flung:
			continue
		var slot: Vector3 = _get_slot(place, total, radius)
		stone.previous = stone.position
		stone.position = stone.position.lerp(slot, minf(14.0 * delta, 1.0))
		if stone.position.distance_to(slot) > 6.0:
			stone.position = slot
		stone.turn += delta * 4.0
		if (place + _tick) % 3 == 0:
			_touch(stone.position, stone.size * 0.5 + 0.55, 1.0)
		place += 1
	for chunk in _chunks:
		# A chunk that circles does not fade.
		chunk.lifetime += delta
		chunk.global_position = chunk.global_position.lerp(_get_slot(place, total, radius), minf(12.0 * delta, 1.0))
		chunk.rotate_y(delta * 2.0)
		if (place + _tick) % 3 == 0:
			_touch(chunk.global_position, 1.2, _CHUNK_WEIGHT)
		place += 1


func _get_circle_radius() -> float:
	var radius: float = scaled_area(value("circle", 2.0))
	if is_on("obeys") and player.get_horizontal_speed() >= _OBEY_SPEED:
		radius = maxf(radius, _OBEY_CIRCLE)
	return radius


func _get_slot(place: int, total: int, radius: float) -> Vector3:
	var angle: float = _spin + TAU * place / maxi(total, 1)
	var height: float = 0.9 + 0.35 * sin(_spin * 1.7 + place * 2.1)
	return player.global_position + Vector3(cos(angle) * radius, height, sin(angle) * radius)


## A circling stone brushes the enemies beside it.
func _touch(place: Vector3, reach: float, weight: float) -> void:
	var hit: HitInfo = null
	for index in _horde.query_circle(place, reach):
		var serial: int = _horde.agents.serials[index]
		if _recent.has(serial) or serial in _lifted:
			continue
		if hit == null:
			hit = _make_stone_hit(weight, _FORCE)
		_recent[serial] = _get_touch_gap()
		var away: Vector3 = _horde.get_agent_position(index) - player.global_position
		away.y = 0.0
		_strike(index, hit, away.normalized())
	for enemy in Hits.get_big_enemies(self):
		var key: int = -enemy.get_instance_id()
		if not _recent.has(key) and enemy.get_flat_distance_to(place) <= reach + enemy.radius:
			_recent[key] = _get_touch_gap()
			enemy.take_hit(_make_stone_hit(weight, _FORCE), Vector3.ZERO)


func _make_stone_hit(weight: float, force: float) -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * weight, force)
	hit.impact_damage = hit.damage * 0.5
	hit.throws = weight > 1.0 or is_on("knocks_down")
	hit.lift = 0.4
	return hit


func _strike(index: int, hit: HitInfo, direction: Vector3) -> void:
	_horde.damage_agent(index, hit, direction)
	Sfx.play(&"impact", -12.0)
	if hit.throws and _horde.is_agent_heavy(index) and _horde.get_agent_health(index) > 0.0:
		_horde.bodies.put_down(index)


## Flings the stones when the player turns sharply.
func _watch_turn() -> void:
	var run: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z)
	if run.length() < _MIN_RUN:
		run = Vector3.ZERO
	run = run.normalized()
	_trail.append(run)
	if _trail.size() > _TURN_TICKS:
		_trail.remove_at(0)
	if run == Vector3.ZERO or _fling_wait > 0.0:
		return
	if get_stone_count() == 0 and _lifted.is_empty() and _ghosts.count() == 0:
		return
	for old in _trail:
		if old != Vector3.ZERO and old.dot(run) < _TURN_COS:
			_fling(old)
			return


func _fling(direction: Vector3) -> void:
	_fling_wait = value("cooldown", 2.0)
	_trail.clear()
	if is_on("hang"):
		_hang_stones(direction)
	var speed: float = value("speed", 20.0)
	var fan: float = value("fan", 0.35)
	var total: int = maxi(_count_circling(), 1)
	var n: int = 0
	for stone in _stones:
		if stone.is_flung:
			continue
		var angle: float = ((n + 0.5) / total - 0.5) * fan
		stone.velocity = direction.rotated(Vector3.UP, angle) * speed
		stone.is_flung = true
		stone.hits_left = 1
		if is_on("knocks_down"):
			stone.hits_left = 5
		if stone.grave != null:
			stone.hits_left = _BONES_HITS
		elif is_on("landslide"):
			stone.hits_left = 30
			stone.size *= _ROLL_GROWTH
		n += 1
	for chunk in _chunks:
		if is_instance_valid(chunk):
			var hit: HitInfo = _make_stone_hit(_CHUNK_WEIGHT, _FLING_FORCE)
			ChunkFlight.hurl(chunk, direction * (speed + 3.0) + Vector3.UP * 2.5, hit)
	_chunks.clear()
	_throw_bodies(direction)
	_ghosts.fling(direction)
	_show_fling(direction)


## The circling stones go to a HangingStones. Bones are flung as always.
func _hang_stones(direction: Vector3) -> void:
	var sent: Array[Stone] = []
	for n in range(_stones.size() - 1, -1, -1):
		var stone: Stone = _stones[n]
		if stone.is_flung or stone.grave != null:
			continue
		if is_on("landslide"):
			stone.size *= _ROLL_GROWTH
		sent.append(stone)
		_stones.remove_at(n)
	if sent.is_empty():
		return
	var hit: HitInfo = _make_stone_hit(_FLING_SCALE, _FLING_FORCE)
	hit.throws = true
	var radius: float = _DROP_RADIUS
	if is_on("landslide"):
		radius *= _ROLL_GROWTH
	HangingStones.send(self, sent, direction, value("hang") * player.stats.get_duration_multiplier(), hit, radius)


func _show_fling(direction: Vector3) -> void:
	var from: Vector3 = player.global_position + Vector3.UP
	ForceFx.beam(self, from + direction * 2.0, from + direction * 8.0, 0.15)
	DustClouds.puff(self, player.global_position + direction + Vector3.UP * 0.2, 0.9)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"grasp")


## Moves the flung stones.
func _fly(delta: float) -> void:
	var hit: HitInfo = null
	for n in range(_stones.size() - 1, -1, -1):
		var stone: Stone = _stones[n]
		if not stone.is_flung:
			continue
		var rolls: bool = is_on("landslide") and stone.grave == null
		var reach: float = _ROLL_RANGE if rolls else _FLING_RANGE
		if hit == null:
			hit = _make_stone_hit(_FLING_SCALE, _FLING_FORCE)
			hit.throws = true
		if (n + _tick) % 3 == 0:
			_bend(stone, delta * 3.0)
		stone.previous = stone.position
		stone.position += stone.velocity * delta
		stone.turn += delta * 14.0
		stone.travelled += stone.velocity.length() * delta
		if rolls:
			var floor_height: float = _horde.nav.height_at(stone.position) + stone.size * 0.45
			stone.position.y = move_toward(stone.position.y, floor_height, 6.0 * delta)
		if rolls and (_tick + n * 5) % 14 == 0:
			DustClouds.puff(self, stone.position, stone.size * 0.7)
		_hit_with(stone, hit)
		var at_wall: bool = not _horde.nav.is_walkable_at(stone.position)
		if at_wall and rolls:
			Hits.circle(self, stone.position, 1.8, hit)
			ForceFx.burst(self, stone.position, 1.8)
		if at_wall or stone.hits_left <= 0 or stone.travelled >= reach:
			_stones.remove_at(n)
			if stone.grave != null:
				_belt.land(player, stone.grave, stone.previous)


## Turns a flung stone slightly toward an enemy ahead of it.
func _bend(stone: Stone, delta: float) -> void:
	var direction: Vector3 = stone.velocity.normalized()
	var ahead: Vector3 = stone.position + direction * 4.0
	var target: Vector3 = Vector3.INF
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(ahead) < 4.0:
			target = enemy.global_position
	if not target.is_finite():
		var near: PackedInt32Array = _horde.query_circle(ahead, 3.0)
		if near.is_empty():
			return
		target = _horde.get_agent_position(near[0])
	var wanted: Vector3 = target - stone.position
	wanted.y = 0.0
	if wanted.length_squared() < 0.01:
		return
	var turn: float = clampf(direction.signed_angle_to(wanted.normalized(), Vector3.UP), -_BEND * delta, _BEND * delta)
	stone.velocity = stone.velocity.rotated(Vector3.UP, turn)


func _hit_with(stone: Stone, hit: HitInfo) -> void:
	var direction: Vector3 = stone.velocity.normalized()
	var reach: float = stone.size * 0.5 + 0.5
	for index in _horde.query_circle(stone.position, reach):
		if stone.hits_left <= 0:
			return
		var serial: int = _horde.agents.serials[index]
		if stone.touched.has(serial):
			continue
		stone.touched[serial] = true
		stone.hits_left -= 1
		_strike(index, hit, direction)
	for enemy in Hits.get_big_enemies(self):
		var key: int = -enemy.get_instance_id()
		if stone.hits_left > 0 and not stone.touched.has(key) and enemy.get_flat_distance_to(stone.position) <= reach + enemy.radius:
			stone.touched[key] = true
			stone.hits_left = 0
			enemy.take_hit(hit, direction)


## The Room Obeys. At full run light enemies near are lifted into the
## circle. They drop when the player slows down.
func _lift_bodies() -> void:
	for n in range(_lifted.size() - 1, -1, -1):
		if _horde.agents.find(_lifted[n]) == -1:
			_lifted.remove_at(n)
	if player.get_horizontal_speed() < _OBEY_SPEED * 0.6:
		_lifted.clear()
		return
	if player.get_horizontal_speed() >= _OBEY_SPEED and _tick % 6 == 0 and _lifted.size() < _OBEY_BODIES:
		for serial in _horde.bodies.force.pick_light(player.global_position, _OBEY_CIRCLE, 4):
			if _lifted.size() < _OBEY_BODIES:
				_lifted.append(serial)
	for n in _lifted.size():
		var index: int = _horde.agents.find(_lifted[n])
		var slot: Vector3 = _get_slot(n, _lifted.size(), _OBEY_CIRCLE)
		slot.y += 0.5 + 0.5 * (n % 3)
		_horde.bodies.carry(index, slot, 26.0)


func _throw_bodies(direction: Vector3) -> void:
	if _lifted.is_empty():
		return
	var hit: HitInfo = _make_stone_hit(_FLING_SCALE, _FLING_FORCE)
	var target: Vector3 = player.global_position + direction * 14.0
	target.y = _horde.nav.height_at(target)
	var count: int = _horde.bodies.force.lob_group(_lifted, target, 3.0, hit.impact_damage, definition.id, 0.6)
	FallingSky.book_landing(self, target, 0.6, hit, count, 4.0)
	_lifted.clear()


## Called by an archer. Returns true if a circling stone meets the arrow.
## The stone breaks and the arrow goes back.
func try_return(shooter: BigEnemy, direction: Vector3, length: float, damage: float) -> bool:
	if not is_on("returns"):
		return false
	var offset: Vector3 = player.global_position - shooter.global_position
	offset.y = 0.0
	var along: float = offset.dot(direction)
	if along < 0.0 or along > length or absf(offset.cross(direction).y) > 1.2:
		return false
	for n in _stones.size():
		if _stones[n].is_flung or _stones[n].grave != null:
			continue
		var place: Vector3 = _stones[n].position
		_stones.remove_at(n)
		var chest: Vector3 = shooter.global_position + Vector3.UP * 1.2
		ArrowTrail.spawn(Level.of(self), chest, place)
		ForceFx.beam(self, place, chest, 0.12)
		ForceFx.burst(self, place - Vector3.UP * 0.5, 1.0)
		shooter.take_hit(make_hit(HitInfo.Kind.BLUNT, damage * _RETURN_SCALE, 0.0), -direction)
		Sfx.play(&"impact")
		return true
	return false


func _release_chunks() -> void:
	for chunk in _chunks:
		if is_instance_valid(chunk):
			chunk.freeze = false
	_chunks.clear()
