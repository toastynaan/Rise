extends ManualSkill
## Step Outside, the class skill of the Frozen Dimension line. The world
## stops, and the player walks through it alone for two seconds. They pass
## through enemies and cannot be hurt. When the world runs again, the normal
## enemies they walked through are Frozen and Corrupted, and tough ones are
## Brittle and Corrupted. WorldStop does the stopping.
##
## Values read from the data file: cooldown, duration, reach (how close
## counts as walked through), most (normal enemies), freeze, status_time,
## status_power (of the Corruption), path_time (of the ice of The Still World).
##
## Traits of the class line:
##   keeper_of_the_frozen_dimension   those walked through leave the world
##   the_still_world                  the path stays behind as ice

const _GRACE: float = 0.4
const _PATH_GAP: float = 0.9
const _PATH_RADIUS: float = 1.25
const _PATH_FREEZE: float = 1.5

var _stop: WorldStop
var _view: StillView
var _passed: Dictionary = {}
var _bosses: Array[BigEnemy] = []
var _path: Array[Vector3] = []
var _grace_left: float = 0.0


func _on_pressed() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or not horde.is_running():
		return
	var seconds: float = value("duration", 2.0)
	_passed.clear()
	_bosses.clear()
	_path.clear()
	_stop = WorldStop.begin(player, seconds)
	if _stop == null:
		return
	_stop.ended.connect(_on_restart, CONNECT_ONE_SHOT)
	_view = StillView.new()
	_view.stop = _stop
	_stop.add_child(_view)
	player.health.block_damage_for(seconds + _GRACE)
	Sfx.play(&"well", -2.0)
	start_cooldown()


func _exit_tree() -> void:
	if is_instance_valid(_stop):
		_stop.ended.disconnect(_on_restart)
		_stop.finish()


func ignores_crowd() -> bool:
	return is_instance_valid(_stop) or _grace_left > 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	_grace_left = maxf(_grace_left - delta, 0.0)


func after_move(_on_floor: bool) -> void:
	if not is_instance_valid(_stop):
		return
	var horde: HordeSim = HordeSim.find(self)
	var here: Vector3 = player.global_position
	var reach: float = value("reach", 1.3)
	for index in horde.query_circle(here, reach):
		var serial: int = horde.agents.serials[index]
		if _passed.has(serial) or absf(horde.agents.positions[index].y - here.y) > 2.2:
			continue
		_passed[serial] = true
		_view.add_ice(horde.agents.positions[index], horde.enemy_types[horde.agents.type_ids[index]].body_scale)
	for enemy in Hits.get_big_enemies(self):
		if enemy not in _bosses and enemy.get_flat_distance_to(here) <= reach + enemy.radius:
			_bosses.append(enemy)
			_view.add_ice(enemy.global_position, enemy.radius / 0.55)
	if _path.is_empty() or _path.back().distance_to(here) >= _PATH_GAP:
		_path.append(here)


## The world runs again.
func _on_restart() -> void:
	_stop = null
	_view = null
	_grace_left = _GRACE
	# With its level gone, or the player dead, there is nobody left to freeze.
	if not is_inside_tree() or is_queued_for_deletion() or player.health.is_dead():
		return
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or not horde.is_inside_tree() or not horde.is_running():
		return
	var corruption: HitInfo = _make_corruption()
	_leave_ice()
	_take_normals(horde, corruption)
	# Untyped: a boss may have left since.
	for enemy: Variant in _bosses:
		if is_instance_valid(enemy) and enemy.is_alive():
			horde.status.ice.freeze_boss(enemy, value("freeze", 3.0))
			horde.status.rift.corrupt_boss(enemy, corruption.status_time, corruption.status_power)
	FrostFx.burst(self, player.global_position, 2.6)
	FrostFx.glint(self, player.global_position, 9.0)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"blast", -6.0)


func _take_normals(horde: HordeSim, corruption: HitInfo) -> void:
	var rule: FrozenDimensionRule = FrozenDimensionRule.find(self)
	var sends_away: bool = player.traits.has(&"keeper_of_the_frozen_dimension") and rule != null and rule.gone != null
	var left: int = int(value("most", 40.0))
	for serial: int in _passed:
		var index: int = horde.agents.find(serial)
		if index == -1:
			continue
		var is_heavy: bool = horde.is_agent_heavy(index)
		if not is_heavy:
			if left <= 0:
				continue
			left -= 1
			# This once it does not matter whether it thawed a moment ago, or
			# is Frozen still.
			horde.status.ice.thaw(index)
			horde.agents.thaw_ticks[index] = 0
		horde.status.rift.corrupt(index, corruption.status_time, corruption.status_power)
		horde.status.ice.freeze(index, value("freeze", 3.0), true)
		if sends_away and not is_heavy:
			rule.gone.take(index)


## The Still World.
func _leave_ice() -> void:
	if not player.traits.has(&"the_still_world"):
		return
	for place in _path:
		var sheet: IceSheet = IceSheets.lay(self, place, _PATH_RADIUS, value("path_time", 5.0) * player.stats.get_duration_multiplier(), definition.id, IceSheet.Look.ICE)
		if sheet != null:
			sheet.freeze_time = _PATH_FREEZE


func _make_corruption() -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.school = definition.school
	player.offense.add_status(hit, Status.Kind.CORRUPTED, value("status_time", 5.0), value("status_power", 0.25))
	return hit
