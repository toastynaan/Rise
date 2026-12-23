extends Ability
## Soul Drain (Soul). Pale threads tie the player to the nearest enemies.
## Every `cooldown` they drain and Mark them, and give a trace of health. A
## thread snaps when its enemy is out of reach.
##
## Values read from the data file: damage, cooldown (time between drains),
## targets (threads), range, heal (for each enemy drained), and
##   tighten  1: up to double after three seconds (Tightening Grip)
##   siphon   seconds in which a thread pulls a Soul (Siphon)
##   sweep    damage to those a thread passes through, as a share (Tripwire)
##   rip      seconds until the soul comes out (The Long Pull)
##   kiss     how much harder it drains for each wound, as a share. It opens
##            one each time (Reaver's Kiss, Soul Reaver)
##   flame    1: pulls the fire out as well (Drawn Flame, Soulflame)
##   leash    steps that heavy blows pull a threaded enemy (Borrowed
##            Strength). See ShortLeash
##   hands    standing souls that threads also hold (Spirit Storm). See HeldHands

const _HEIGHT: Vector3 = Vector3(0.0, 1.05, 0.0)
const _THROAT: Vector3 = Vector3(0.0, 1.45, 0.0)
const _SLACK: float = 1.0
const _TIGHT_TIME: float = 3.0
const _SWEEP_EVERY: int = 6
const _SWEEP_WIDTH: float = 0.55
const _WIDTH: float = 0.08


class Tie:
	var foe: Foe
	var age: float = 0.0
	var siphoned: float = 0.0
	var pulled: float = 0.0


var _threads: Array[Tie] = []
## The tick from which each enemy can be swept again, by key.
var _swept: Dictionary = {}
var _hands: HeldHands = HeldHands.new()
var _leash: ShortLeash


func get_thread_count() -> int:
	return _threads.size()


func _on_upgraded() -> void:
	if is_on("leash") and _leash == null and get_parent() == player.loadout:
		_leash = ShortLeash.new()
		_leash.player = player
		_leash.most = int(value("leash"))
		_leash.get_foes = _get_foes
		add_child(_leash)


func _get_foes() -> Array[Foe]:
	var foes: Array[Foe] = []
	for thread in _threads:
		foes.append(thread.foe)
	return foes


func _exit_tree() -> void:
	_hands.drop()


func _physics_process(delta: float) -> void:
	_hold(delta)
	if value("hands") > 0.0 and player.offense.double_share <= 0.0:
		_hands.step(self, value("range", 9.0), int(value("hands")))
	super(delta)


func _hold(delta: float) -> void:
	var reach: float = value("range", 9.0) + _SLACK
	var bound: Dictionary = {}
	for n in range(_threads.size() - 1, -1, -1):
		var foe: Foe = _threads[n].foe
		if foe.is_alive() and RiftSpots.flat_distance(foe.get_position(), global_position) <= reach:
			bound[foe.get_key()] = true
		else:
			_threads.remove_at(n)
	while _threads.size() < int(value("targets", 3.0)):
		var foe: Foe = LightningTargets.nearest(self, global_position, value("range", 9.0), bound)
		if foe == null:
			break
		bound[foe.get_key()] = true
		var thread: Tie = Tie.new()
		thread.foe = foe
		_threads.append(thread)
	var view: SoulThreads = SoulThreads.of(self)
	for thread in _threads:
		_pull(thread, delta)
		var width: float = _WIDTH * (1.0 + 0.6 * minf(thread.age / _TIGHT_TIME, 1.0))
		view.draw(get_instance_id() * 31 + thread.foe.get_key(), global_position + _HEIGHT, thread.foe.get_position() + _THROAT, width)
	if value("sweep") > 0.0 and Engine.get_physics_frames() % _SWEEP_EVERY == 0:
		_sweep(bound)


func _pull(thread: Tie, delta: float) -> void:
	thread.age += delta
	# A double's threads only hurt.
	if player.offense.double_share > 0.0:
		return
	if value("siphon") > 0.0:
		thread.siphoned += delta
		if thread.siphoned >= value("siphon"):
			thread.siphoned = 0.0
			SoulFlights.of(self).bring(thread.foe.get_position())
			player.souls.add(1)
	if value("rip") <= 0.0:
		return
	thread.pulled += delta
	if thread.pulled >= value("rip"):
		thread.pulled = 0.0
		_rip_out(thread.foe)


func _rip_out(foe: Foe) -> void:
	var marks: MarkRules = MarkRules.find(self)
	marks.mark_foe(foe)
	if marks.bite_foe(foe, definition.id):
		return
	var index: int = foe.get_index()
	if index != -1 and not HordeSim.find(self).is_agent_heavy(index):
		marks.kill(index, definition.id, RiftSpots.flat(global_position - foe.get_position()).normalized(), 5.0)


func _sweep(bound: Dictionary) -> void:
	var now: int = Engine.get_physics_frames()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * value("sweep"), 0.0)
	var struck: Dictionary = bound.duplicate()
	for key: int in _swept.keys():
		if int(_swept[key]) > now:
			struck[key] = true
		else:
			_swept.erase(key)
	for thread in _threads:
		for foe in LightningTargets.along(self, global_position, thread.foe.get_position(), _SWEEP_WIDTH, struck):
			_swept[foe.get_key()] = now + Engine.physics_ticks_per_second
			foe.strike(hit, Vector3.ZERO)


func _activate() -> bool:
	if _threads.is_empty():
		return false
	for thread in _threads:
		var strength: float = 1.0
		if is_on("tighten"):
			strength += minf(thread.age / _TIGHT_TIME, 1.0)
		var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * strength, 0.0)
		if value("kiss") > 0.0:
			ReaversKiss.give(self, thread.foe, hit, value("kiss"))
		var is_drawn: bool = is_on("flame")
		if is_drawn:
			hit.damage += DrawnFlame.pull(self, thread.foe)
		thread.foe.strike(hit, Vector3.ZERO)
		if is_drawn:
			DrawnFlame.put_out(self, thread.foe)
	player.souls.heal_trace(value("heal", 0.3) * _threads.size())
	return true
