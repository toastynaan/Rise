extends ManualSkill
## Impaler's Row, the class skill of the Red Ice line. A row of long stakes
## of red ice leans out in front of the player. See StakeRow.
##
## Values read from the data file: cooldown, damage, force, length, bodies
## (how many it holds), time.
##
## Traits handled here:
##   flying_stakes  the stakes fly on through the crowd when the row breaks
##   red_winter     a ring around the player that holds more. All spilled
##                  blood nearby erupts when it breaks. See RedEruption

const _AHEAD: float = 2.4
const _RING_RADIUS: float = 4.0
const _RING_BODIES: float = 2.5
const _STAKE_SHARE: float = 0.5
const _STAKE_WOUNDS: int = 2
const _ERUPT_REACH: float = 13.0
const _ERUPT_CELLS: int = 50

var _row: StakeRow


func _exit_tree() -> void:
	if is_instance_valid(_row):
		_row.queue_free()


func _on_pressed() -> void:
	if HordeSim.find(self) == null:
		return
	if is_instance_valid(_row):
		_row.shatter()
	var is_ring: bool = player.traits.has(&"red_winter")
	_row = StakeRow.new()
	_row.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	_row.hit.wounds = 2
	_row.heavy_hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 9.0) * 0.5)
	_row.heavy_hit.wounds = 3
	_row.break_hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 9.0))
	_row.break_hit.throws = true
	_row.break_hit.impact_damage = value("damage") * 0.3
	_row.time_left = value("time", 5.0) * player.stats.get_duration_multiplier()
	_row.most = int(value("bodies", 20.0) * (_RING_BODIES if is_ring else 1.0))
	_row.broke.connect(_on_broke)
	var way: Vector3 = SkillAim.get_flat_direction(player)
	if is_ring:
		_row.stand_in_ring(self, player.global_position, _RING_RADIUS)
	else:
		_row.stand_in_line(self, player.global_position + way * _AHEAD, way, value("length", 10.0))
	GameEvents.camera_shake_requested.emit(0.3)
	start_cooldown()


func _on_broke(places: Array[Vector3], ways: Array[Vector3]) -> void:
	if not is_inside_tree():
		return
	if player.traits.has(&"flying_stakes"):
		_throw_stakes(places, ways)
	if player.traits.has(&"red_winter"):
		var eruption: RedEruption = RedEruption.new()
		eruption.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 9.0))
		eruption.release(self, player.global_position, _ERUPT_REACH, _ERUPT_CELLS)


func _throw_stakes(places: Array[Vector3], ways: Array[Vector3]) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _STAKE_SHARE, 3.0)
	hit.wounds = _STAKE_WOUNDS
	var shards: FrostShards = FrostShards.find(self)
	for n in range(0, places.size(), 2):
		var stake: FrostShard = shards.fly(places[n] + Vector3.UP * 1.1 + ways[n], ways[n], hit)
		if stake == null:
			return
		stake.pierce = 100
		stake.range_left = 13.0
		stake.size = 2.2
		stake.reach = 0.8
		stake.tint = FrostLook.RED_TINT
