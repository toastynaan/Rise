extends RaiseSummons
## Shadow Assassin. It hides in the player's shadow. Every few seconds it
## appears behind the toughest enemy in reach, stabs it and returns.
## Nothing can touch it while it hides. Only area attacks that catch it
## striking can kill it.
##
##   Uncommon    the stab interrupts: a heavy enemy staggers and loses its
##               next attack. Bosses do not
##   Rare        Crossed Knives: two assassins strike from both sides.
##               Silent Blade: a kill makes it strike again at once
##   Epic        Pointing Finger. See FingerMark
##               Blade in the Back, with Deathblade: it stays behind the
##               target for two seconds and copies the player's cuts
##               Thunder Knife, with Storm Legion: it travels as a bolt,
##               through Shocked enemies. See ThunderKnife
##               Stolen Shadow, with Death Dominion. See StolenShadow
##               Sworn Knife, with Deathwatch: it answers blows on the
##               barrier. See SwornKnife
##   Legendary   Thousand Shadows: every fifth strike, ten shadows stab ten
##               other enemies at the same moment
##
## Values read besides those of RaiseSummons: strike_every, reach,
## behind (extra damage from behind, as a share).

const _APPEAR_TIME: float = 0.16
const _LINGER_TIME: float = 0.3
const _MAX_CHAIN: int = 3
const _STAGGER_WAIT: float = 2.0
const _STAB_FORCE: float = 4.0
const _SHADOWS_EVERY: int = 5
const _SHADOWS: int = 10
const _SHADOW_REACH: float = 12.0
const _SHADOW_SHARE: float = 0.7
## The target may move this far before the stab lands, in meters.
const _FOLLOW_REACH: float = 1.8
## Blade in the Back: how long it stays, and how fast it keeps up, in m/s.
const _STAY_TIME: float = 2.0
const _STAY_SPEED: float = 14.0
## The angle between two assassins that stay behind one target.
const _STAY_ANGLE: float = 0.7

enum Phase { HIDING, STABBING, LEAVING }

var _phase: Phase = Phase.HIDING
var _phase_left: float = 0.0
var _strike_wait: float = 1.5
var _strikes: int = 0
var _chain: int = 0
var _target: Vector3 = Vector3.INF
var _boss: BigEnemy
var _is_boss: bool = false
var _knives: Array[Summon] = []
## True while the assassins stand behind the target. `_serial` finds a
## swarm enemy again.
var _is_staying: bool = false
var _serial: int = -1
var _stolen: StolenShadow = StolenShadow.new()
var _sworn: SwornKnife = SwornKnife.new()


func _ready() -> void:
	player.offense.blade_cut.connect(_on_blade_cut)


func _physics_process(delta: float) -> void:
	super(delta)
	if army == null or army.player == null:
		return
	_phase_left -= delta
	match _phase:
		Phase.HIDING:
			_hide_all()
			if is_on("sworn_knife"):
				if _sworn.is_called(self, delta) and _begin():
					_sworn.rest()
				return
			_strike_wait -= delta * player.stats.get_cooldown_rate()
			if _strike_wait <= 0.0:
				_strike_wait = 0.2
				_chain = 0
				if _begin():
					_strike_wait = value("strike_every", 4.0)
		Phase.STABBING:
			if _phase_left <= 0.0:
				_stab()
		Phase.LEAVING:
			if _is_staying:
				_strike_wait -= delta * player.stats.get_cooldown_rate()
				_stay_behind(delta)
			if _phase_left <= 0.0:
				_phase = Phase.HIDING
				_is_staying = false


func _get_rules() -> Array[StringName]:
	return []


## Everyone who is up melts into the player's shadow.
func _hide_all() -> void:
	for summon in army.summons:
		if summon.unit != ArmySim.Unit.ASSASSIN or summon.is_passing():
			continue
		summon.is_led = true
		if summon.is_up():
			summon.sink()
		elif summon.state == Summon.State.HIDDEN:
			summon.position = player.global_position


## Appears behind the toughest enemy. Returns false without a target.
func _begin() -> bool:
	_knives.clear()
	for summon in army.summons:
		if summon.unit == ArmySim.Unit.ASSASSIN and summon.is_alive() and summon.state == Summon.State.HIDDEN:
			_knives.append(summon)
	if _knives.is_empty() or not _pick_target():
		return false
	var behind: Vector3 = _get_behind()
	var gap: float = 1.0
	if _is_boss:
		gap += _boss.radius
	for n in _knives.size():
		var side: Vector3 = behind if n % 2 == 0 else -behind
		var place: Vector3 = _target + side * gap
		place.y = army.horde.nav.height_at(place)
		var knife: Summon = _knives[n]
		knife.position = place
		knife.previous_position = place
		knife.face(-side)
		knife.set_state(Summon.State.STANDING)
		knife.strike_age = 0.0
		army.bones.dirt(place, 3, 2.5)
	if is_on("thunder_knife"):
		ThunderKnife.travel(army, player.global_position, _target, _make_stab.bind(_knives[0], 0.8))
	_phase = Phase.STABBING
	_phase_left = _APPEAR_TIME
	return true


## The boss in reach, or the enemy with the most health.
func _pick_target() -> bool:
	var reach: float = value("reach", 14.0)
	_boss = null
	_is_boss = false
	if is_on("sworn_knife"):
		if _sworn.foe == null or not _sworn.foe.is_alive():
			return false
		_boss = _sworn.foe.get_boss()
		_is_boss = _boss != null
		_target = _sworn.foe.get_position()
		return true
	for boss in Hits.get_big_enemies(self):
		if boss.global_position.distance_to(player.global_position) <= reach + boss.radius:
			_boss = boss
			_is_boss = true
			_target = boss.global_position
			return true
	_target = Targeting.toughest(self, player.global_position, reach)
	return Targeting.found(_target)


## The way to the target's back.
func _get_behind() -> Vector3:
	if not _is_boss:
		var index: int = army.horde.find_nearest(_target, 0.5)
		if index != -1:
			var yaw: float = army.horde.agents.yaws[index]
			return Vector3(sin(yaw), 0.0, cos(yaw))
	var away: Vector3 = _target - player.global_position
	away.y = 0.0
	return away.normalized() if away.length() > 0.01 else Vector3.FORWARD


func _stab() -> void:
	_phase = Phase.LEAVING
	_phase_left = _LINGER_TIME
	if _is_boss and not is_instance_valid(_boss):
		return
	_strikes += 1
	var has_killed: bool = false
	for knife in _knives:
		if knife.is_alive():
			has_killed = _stab_with(knife) or has_killed
	if is_on("thousand_shadows") and _strikes % _SHADOWS_EVERY == 0 and not _knives.is_empty():
		_send_shadows(_knives[0])
	if is_on("pointing_finger") and not has_killed and Targeting.found(_target):
		FingerMark.place(army, _target, _boss if _is_boss else null)
	if is_on("stays_behind") and not has_killed and Targeting.found(_target):
		_is_staying = true
		_phase_left = _STAY_TIME
	if has_killed and is_on("silent_blade") and _chain < _MAX_CHAIN:
		_chain += 1
		for knife in _knives:
			knife.set_state(Summon.State.HIDDEN)
		_begin()


## Returns true if the target died of it.
func _stab_with(knife: Summon) -> bool:
	var hit: HitInfo = _make_stab(knife, 1.0)
	ShadowCut.spawn(Level.of(self), _target + Vector3.UP * 1.1, knife.get_forward(), 1.9)
	Sfx.play(&"slash", -4.0)
	if _is_boss:
		if not is_instance_valid(_boss) or not _boss.is_alive():
			return false
		_target = _boss.global_position
		_boss.take_hit(hit, knife.get_forward())
		_steal_shadow(Foe.from_boss(_boss), knife)
		return not _boss.is_alive()
	var horde: HordeSim = army.horde
	var index: int = horde.find_nearest(_target, _FOLLOW_REACH)
	if index == -1:
		return false
	_target = horde.get_agent_position(index)
	_serial = horde.agents.serials[index]
	horde.damage_agent(index, hit, knife.get_forward())
	if horde.get_agent_health(index) <= 0.0:
		return true
	_steal_shadow(Foe.from_swarm(horde, index), knife)
	if is_on("interrupts") and horde.is_agent_heavy(index):
		horde.bodies.put_down(index)
		horde.agents.attack_cooldowns[index] = maxf(horde.agents.attack_cooldowns[index], 0.0) + _STAGGER_WAIT
	return false


func _steal_shadow(owner_foe: Foe, knife: Summon) -> void:
	if is_on("steals_shadow"):
		_stolen.cut(army, owner_foe, knife.get_forward())


## Blade in the Back: keeps the assassins on the far side of the target.
## Without a target they leave at once.
func _stay_behind(delta: float) -> void:
	var gap: float = 1.0
	if _is_boss:
		if not is_instance_valid(_boss) or not _boss.is_alive():
			_phase_left = 0.0
			return
		_target = _boss.global_position
		gap += _boss.radius
	else:
		var index: int = army.horde.agents.find(_serial)
		if index == -1:
			_phase_left = 0.0
			return
		_target = army.horde.get_agent_position(index)
	var away: Vector3 = (_target - player.global_position).slide(Vector3.UP).normalized()
	for n in _knives.size():
		var knife: Summon = _knives[n]
		if not knife.is_up():
			continue
		var side: Vector3 = away.rotated(Vector3.UP, (n - (_knives.size() - 1) * 0.5) * _STAY_ANGLE)
		knife.position = knife.position.move_toward(_target + side * gap, _STAY_SPEED * delta)
		knife.position.y = army.horde.nav.height_at(knife.position)
		knife.face(_target - knife.position)


func _on_blade_cut(_direction: Vector3) -> void:
	if not _is_staying or army == null:
		return
	for knife in _knives:
		if DeadCuts.copy(army, knife, player.offense.last_cutter, _target):
			ShadowCut.spawn(Level.of(self), _target + Vector3.UP * 1.1, knife.get_forward(), 1.5)


func _make_stab(knife: Summon, share: float) -> HitInfo:
	var hit: HitInfo = army.make_hit(knife, knife.type.contact_damage * (1.0 + value("behind", 0.5)) * share)
	hit.kind = HitInfo.Kind.CUT
	hit.cut_height = SliceRules.random_cut_height()
	hit.force = _STAB_FORCE
	if is_on("thunder_knife"):
		player.offense.add_status(hit, Status.Kind.SHOCKED, ThunderKnife.STATUS_TIME, ThunderKnife.POWER)
	return hit


## Ten shadows of the assassin stab ten enemies near the target.
func _send_shadows(knife: Summon) -> void:
	var horde: HordeSim = army.horde
	var near: Array = Array(horde.query_circle(_target, _SHADOW_REACH))
	near.shuffle()
	var level: Node = Level.of(self)
	for index: int in near.slice(0, _SHADOWS):
		var place: Vector3 = horde.get_agent_position(index)
		var angle: float = randf() * TAU
		var side: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		army.renderer.show_phantom(SummonLooks.Look.ASSASSIN, place + side * 0.9, -side, knife.size)
		ShadowCut.spawn(level, place + Vector3.UP * 1.1, -side, 1.5)
		horde.damage_agent(index, _make_stab(knife, _SHADOW_SHARE), -side)
	GraveFlash.spawn(level, _target, 4.5, 0.4)
	Sfx.play(&"judgement", -8.0)
