extends ManualSkill
## Bloodstream, the Storm Sanguinist's skill. The player turns to lightning
## and races along the spilled blood they aim down, up to `range` meters.
## Every enemy that stands in the blood on the way is struck. Nothing can
## hurt them. With no blood underfoot it is a short leap.
##
## Values read from the data file: cooldown, damage, range, leap,
## status_time, status_power.
##
## Traits handled here:
##   live_wire           the way stays live for four seconds: whoever stands
##                       in it is struck once a second. See LiveWire
##   the_living_current  where it ends, everyone standing in blood near is
##                       thrown up by lightning out of the floor

const _SPEED: float = 34.0
const _GRACE: float = 0.4
const _END_SPEED: float = 7.0
const _HALF_WIDTH: float = 1.5
## A stream shorter than this is a leap instead.
const _LEAST: float = 3.0
const _CHEST: Vector3 = Vector3(0.0, 0.9, 0.0)
const _WIRE_SHARE: float = 0.5
const _WIRE_TIME: float = 4.0
const _RISE_REACH: float = 12.0
const _RISE_MOST: int = 30
const _RISE_SHARE: float = 1.2
const _RISE_SPEED: float = 9.0

var _way: PackedVector3Array = PackedVector3Array()
var _next: int = 0
var _is_racing: bool = false
var _ticks: int = 0
## It has arrived, and slows to walking speed in one last tick.
var _is_ending: bool = false
var _struck: Dictionary = {}
var _hit: HitInfo
var _last: Vector3


func _on_pressed() -> void:
	if _is_racing or HordeSim.find(self) == null:
		return
	var direction: Vector3 = SkillAim.get_flat_direction(player)
	_way = _find_stream(direction)
	if _way.is_empty():
		_way = _find_leap(direction)
	_next = 0
	_ticks = 0
	_is_ending = false
	_struck.clear()
	_hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 3.0)
	_last = player.global_position
	_is_racing = true
	(player.get_node("VisualRoot") as Node3D).hide()
	LightningFx.burst(self, _last, 1.6)
	BloodFx.burst(self, _last + _CHEST, 1.2)
	Sfx.play(&"dash")
	start_cooldown()


func _exit_tree() -> void:
	if _is_racing:
		(player.get_node("VisualRoot") as Node3D).show()


func ignores_crowd() -> bool:
	return _is_racing


func blocks_jump() -> bool:
	return _is_racing


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if not _is_racing:
		return velocity
	if _is_ending:
		return velocity.slide(Vector3.UP).limit_length(_END_SPEED)
	var here: Vector3 = player.global_position
	while _next < _way.size() - 1 and _flat_gap(here, _way[_next]) < _SPEED * delta:
		_next += 1
	var gap: Vector3 = _way[_next] - here
	return gap.normalized() * minf(_SPEED, gap.length() / delta)


func after_move(_on_floor: bool) -> void:
	if not _is_racing:
		return
	player.health.block_damage_for(_GRACE)
	if _is_ending:
		_step_out()
		return
	var here: Vector3 = player.global_position
	_strike_between(_last, here)
	_ticks += 1
	# Stuck on something it cannot pass. It needs a tick to get going.
	var has_stopped: bool = _ticks > 2 and here.distance_to(_last) < _SPEED * get_physics_process_delta_time() * 0.2
	_last = here
	if has_stopped or (_next == _way.size() - 1 and _flat_gap(here, _way[_next]) < 0.3):
		_is_ending = true


func _strike_between(from: Vector3, to: Vector3) -> void:
	LightningBolts.draw(self, from + _CHEST, to + _CHEST, 0.75, 0.32, 0.8)
	LightningBolts.draw(self, from + Vector3.UP * 0.2, to + Vector3.UP * 0.2, 0.4, 0.45, 0.5, BloodCurrent.TINT)
	var way: Vector3 = (to - from).slide(Vector3.UP).normalized()
	for foe in LightningTargets.along(self, from, to, _HALF_WIDTH, _struck):
		LightningFx.sparks(self, foe.get_position() + _CHEST)
		foe.strike(_hit, way)


## Of all the places the blood leads to, the one that lies farthest along
## the aim. Empty if it does not lead anywhere.
func _find_stream(direction: Vector3) -> PackedVector3Array:
	var here: Vector3 = player.global_position
	var current: BloodCurrent = BloodCurrent.spread(self, here, value("range", 25.0))
	if current == null:
		return PackedVector3Array()
	var best: int = -1
	var best_score: float = _LEAST
	for n in current.places.size():
		var offset: Vector3 = (current.places[n] - here).slide(Vector3.UP)
		var ahead: float = offset.dot(direction)
		var score: float = ahead - (offset - direction * ahead).length() * 0.8
		if score > best_score:
			best_score = score
			best = n
	return current.get_way(best) if best != -1 else PackedVector3Array()


func _find_leap(direction: Vector3) -> PackedVector3Array:
	var nav: NavGrid = HordeSim.find(self).nav
	var place: Vector3 = player.global_position
	for n in ceili(value("leap", 6.0) / 0.5):
		var next: Vector3 = place + direction * 0.5
		if not nav.is_walkable_at(next) or not nav.has_clear_line(place, next):
			break
		place = next
		place.y = nav.height_at(place)
	return PackedVector3Array([place])


func _step_out() -> void:
	_is_racing = false
	(player.get_node("VisualRoot") as Node3D).show()
	var here: Vector3 = player.global_position
	LightningFx.burst(self, here, 2.0)
	LightningFx.flash(self, here, 8.0)
	GameEvents.camera_shake_requested.emit(0.3)
	if player.traits.has(&"live_wire"):
		LiveWire.lay(self, _way, make_hit(HitInfo.Kind.BLUNT, value("damage") * _WIRE_SHARE, 0.0), _WIRE_TIME * player.stats.get_duration_multiplier())
	if player.traits.has(&"the_living_current"):
		_rise(here)


## Lightning out of the floor, under everyone who stands in blood.
func _rise(here: Vector3) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var blood: SpilledBlood = SpilledBlood.of(self)
	blood.spill(here, 2.6)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _RISE_SHARE, 0.0)
	var done: int = 0
	for foe in LightningTargets.around(self, here, _RISE_REACH):
		var place: Vector3 = foe.get_position()
		if not blood.is_wet(place):
			continue
		if done >= _RISE_MOST:
			break
		done += 1
		LightningBolts.draw(self, place, place + Vector3(randf_range(-0.5, 0.5), 4.5, randf_range(-0.5, 0.5)), 0.5, 0.35, 0.7, BloodCurrent.TINT)
		var index: int = foe.get_index()
		if index != -1 and not horde.is_agent_heavy(index):
			horde.bodies.throw(index, Vector3(randf_range(-1.5, 1.5), _RISE_SPEED, randf_range(-1.5, 1.5)), hit.damage * 0.3, definition.id)
		foe.strike(hit, Vector3.ZERO)
	BloodFx.burst(self, here + _CHEST, 2.4)
	GameEvents.camera_shake_requested.emit(0.45)
	Sfx.play(&"blast", -4.0)


func _flat_gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
