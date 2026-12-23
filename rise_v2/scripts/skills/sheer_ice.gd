extends ManualSkill
## Sheer Ice, the class skill of the Glacial Cataclysm line. The floor
## freezes in a lane where the camera looks. The enemies on it freeze, and a
## second later all of them slide down it at once. See IceSlides. An empty
## lane stays slippery for a while.
##
## Values read from the data file: cooldown, damage, length, width, bodies,
## status_time (seconds of Frozen).
##
## Traits handled here:
##   cold_collision   those the bodies strike are Frozen and slide as well
##   great_avalanche  a lane three times as wide, and Avalanche behind it

const _WAIT: float = 1.0
const _SPEED: float = 19.0
const _LANE_TIME: float = 3.5
const _SHEET_GAP: float = 2.0
const _WIDE: float = 3.0
const _MANY: float = 2.0

var _wait_left: float = 0.0
var _from: Vector3
var _way: Vector3
var _length: float
var _half_width: float


func _on_pressed() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or horde.status == null or _wait_left > 0.0:
		return
	start_cooldown()
	_from = player.global_position
	_way = SkillAim.get_flat_direction(player)
	_length = value("length", 14.0)
	_half_width = value("width", 4.6) * 0.5 * (_WIDE if player.traits.has(&"great_avalanche") else 1.0)
	_wait_left = _WAIT
	_lay_lane()
	_freeze(horde)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"spell")


func _physics_process(delta: float) -> void:
	super(delta)
	if _wait_left > 0.0:
		_wait_left -= delta
		if _wait_left <= 0.0:
			_shoot(HordeSim.find(self))


func _lay_lane() -> void:
	var side: Vector3 = _way.cross(Vector3.UP)
	var rows: int = maxi(ceili(_half_width * 2.0 / 4.6), 1)
	var radius: float = _half_width / rows
	var count: int = ceili(_length / _SHEET_GAP)
	for n in count:
		var middle: Vector3 = _from + _way * (n + 0.5) * _length / count
		for row in rows:
			var offset: float = (row - (rows - 1) * 0.5) * radius * 2.0
			IceSheets.lay(self, middle + side * offset, radius * 1.15, _LANE_TIME, IceSlides.RINK, IceSheet.Look.ICE)
		for hand: float in [-1.0, 1.0]:
			var edge: Vector3 = middle + side * hand * _half_width
			if HordeSim.find(self).nav.is_walkable_at(edge):
				IceSpikes.raise(self, edge, randf_range(0.5, 0.9), 0.4, _WAIT * 0.8, side * hand * 0.6)
	FrostFx.glint(self, _from + _way * _length * 0.4, _length * 0.5)


## The lane's enemies, nearest to its far end first: they must leave before
## those behind them.
func _find_on_lane(horde: HordeSim) -> Array[int]:
	var positions: PackedVector3Array = horde.agents.positions
	var found: Array[int] = []
	for index in horde.query_circle(_from + _way * _length * 0.5, _length * 0.5 + _half_width):
		var offset: Vector3 = positions[index] - _from
		var ahead: float = offset.dot(_way)
		if ahead > -0.5 and ahead < _length and absf(offset.dot(_way.cross(Vector3.UP))) <= _half_width:
			found.append(index)
	found.sort_custom(func(a: int, b: int) -> bool: return positions[a].dot(_way) > positions[b].dot(_way))
	return found


func _get_most() -> int:
	return int(value("bodies", 30.0) * (_MANY if player.traits.has(&"great_avalanche") else 1.0))


func _freeze(horde: HordeSim) -> void:
	var seconds: float = value("status_time", 3.0) * player.stats.get_duration_multiplier()
	var left: int = _get_most()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	hit.status = Status.Kind.NONE
	for index in _find_on_lane(horde):
		var is_heavy: bool = horde.is_agent_heavy(index)
		horde.damage_agent(index, hit, _way)
		if horde.get_agent_health(index) <= 0.0 or (left <= 0 and not is_heavy):
			continue
		horde.status.ice.freeze(index, seconds, true)
		if not is_heavy:
			left -= 1
	for enemy in Hits.get_big_enemies(self):
		if Hits.distance_to_line(enemy.global_position, _from, _from + _way * _length) <= _half_width + enemy.radius:
			enemy.take_hit(hit, _way)
			horde.status.ice.freeze_boss(enemy, seconds)


func _shoot(horde: HordeSim) -> void:
	var slides: IceSlides = IceSlides.of(self)
	if slides == null:
		return
	var push: IceSlides.Push = slides.make_push(definition.id, _get_most())
	push.freezes = player.traits.has(&"cold_collision")
	for index in _find_on_lane(horde):
		slides.start(index, _way, push, _SPEED)
	if player.traits.has(&"great_avalanche"):
		var avalanche: Avalanche = Avalanche.new()
		avalanche.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * 3.0, 9.0)
		avalanche.release(self, _from, _way, _length + 4.0, _half_width)
	GameEvents.camera_shake_requested.emit(0.35)
	HitStop.stop(0.03)
	Sfx.play(&"dash")
	Sfx.play(&"impact", -3.0)
