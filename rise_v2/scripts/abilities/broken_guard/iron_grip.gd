extends Ability
## Iron Grip (Broken Guard, Ki + Aegis). A hand of light waits beside the
## player for the next heavy enemy that strikes. It catches the blow and holds
## the arm. That enemy cannot attack, and Branded enemies near it feel a share
## of every punch it takes. A boss is not held, but its next attack comes a
## second late. The blow after the caught one always goes through, as with
## every catch. See AegisBarrier.
##
## Values read from the data file: cooldown, damage (as it closes), time, share,
## most (Branded enemies that feel it), reach, boss_late, status_time.

var _is_waiting: bool = false
var _due: Foe
var _held: Foe
var _held_left: float = 0.0
## Damage of punches since the last tick, for the others to feel.
var _punched: float = 0.0
var _hand: GripHand
var _marks: MarkRules


func _ready() -> void:
	if get_parent() == player.loadout:
		player.barrier.catchers.append(_catch)


func _exit_tree() -> void:
	player.barrier.catchers.erase(_catch)
	if _marks != null:
		_marks.damage_listeners.erase(_on_damage)
	if is_instance_valid(_hand):
		_hand.queue_free()


func is_waiting() -> bool:
	return _is_waiting


func get_held() -> Foe:
	return _held


## The next one starts to come once this one has caught something.
func _activate() -> bool:
	if _is_waiting or player.offense.double_share > 0.0:
		return false
	_is_waiting = true
	if _hand == null:
		_hand = GripHand.new()
		_hand.player = player
		Level.of(self).add_child(_hand)
	_hand.wait()
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if _marks == null and get_parent() == player.loadout:
		_marks = MarkRules.find(self)
		if _marks != null:
			_marks.damage_listeners.append(_on_damage)
	if _due != null:
		_close_on(_due)
		_due = null
	if _held != null:
		_hold(delta)


func _catch(blow: AegisBlow) -> bool:
	if not _is_waiting or not blow.is_heavy or blow.striker == null:
		return false
	_is_waiting = false
	_cooldown_left = value("cooldown", 10.0)
	blow.catcher = definition.id
	_due = blow.striker
	return true


func _close_on(foe: Foe) -> void:
	if not foe.is_alive():
		_hand.leave()
		return
	var way: Vector3 = RiftSpots.flat(foe.get_position() - player.global_position).normalized()
	foe.strike(make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0), way)
	KiFx.ring(self, foe.get_position(), 1.8)
	GameEvents.camera_shake_requested.emit(0.25)
	HitStop.stop(0.04)
	Sfx.play(&"grasp", -2.0)
	if foe.get_boss() != null:
		foe.get_boss().late_by = maxf(foe.get_boss().late_by, value("boss_late", 1.0))
		_hand.hold(foe, 0.45)
		return
	if not foe.is_alive():
		_hand.leave()
		return
	_held = foe
	_held_left = value("time", 2.0) * player.stats.get_duration_multiplier()
	_hand.hold(foe, _held_left)


func _hold(delta: float) -> void:
	_held_left -= delta
	var index: int = _held.get_index()
	if index != -1 and _punched > 0.0:
		_pass_on()
	_punched = 0.0
	if index == -1 or _held_left <= 0.0:
		_held = null
		_hand.leave()
		return
	var horde: HordeSim = HordeSim.find(self)
	horde.strikes.cancel(index)
	horde.agents.attack_cooldowns[index] = maxf(horde.agents.attack_cooldowns[index], 0.1)
	horde.agents.move_scales[index] = 0.0
	if _held_left < 0.05:
		horde.bodies.refresh(index)


## Called in the middle of a hit, so it only adds up. Every Ki hit is a punch.
func _on_damage(index: int, hit: HitInfo, amount: float) -> void:
	if _held != null and hit.school == Schools.School.KI and index == _held.get_index():
		_punched += amount


func _pass_on() -> void:
	var hit: HitInfo = HitInfo.new()
	hit.damage = _punched * value("share", 0.5)
	hit.school = Schools.School.AEGIS
	hit.is_secondary = true
	hit.source = definition.id
	var from: Vector3 = _held.get_position()
	for foe in AegisBrand.find(self, from, value("reach", 7.0), int(value("most", 10.0)), {_held.get_key(): true}):
		foe.strike(hit, RiftSpots.flat(foe.get_position() - from).normalized())
		AegisFx.streak(self, from, foe.get_position())
