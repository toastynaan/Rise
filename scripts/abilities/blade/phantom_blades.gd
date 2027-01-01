extends Ability
## Phantom Blades (Blade). When the player runs past an enemy, a phantom
## sword appears behind it and stabs it. It never fires by itself: the
## player has to run past things.
##
## Values read from the data file: damage, swords (stabs at once), reach
## (how close counts as passing), size (cut width).
## Switches the tiers set:
##   from_above   jumping over an enemy counts. That sword drops and pins
##   twin         two swords cross through each enemy
##   hangs        a sword waits in the air afterwards and drops on the next
##                enemy beneath it
##   flies_ahead  after the stab a sword cuts the first enemy ahead
##   dance        ten enemies passed without a hit send ten swords outward
##   procession   each enemy passed leaves a sword trailing the player
##   icicle       Icicle Swords, with Cold Steel: the sword stays in its enemy
##                and Chills it. Running past again pulls it out, which is
##                another cut. See StuckSwords
##   patient      Patient Swords, with Death Warrant: the sword hangs over the
##                enemy and drops when it starts Fading. See PatientSwords
##   wrist        Turned Wrist, with Empty Sword: a phantom hand turns the
##                enemy's next strike onto its neighbor. See TurnedWrist

const _FORCE: float = 1.5
## How far behind its target a stab ends.
const _STAB_END: float = 1.0
const _STABS_PER_SECOND: float = 6.0
const _CHILL_TIME: float = 2.5
const _HALF_WIDTH: float = 0.75
const _PIN_TIME: float = 1.0
const _OVER_REACH: float = 1.0
const _OVER_HEIGHT: float = 0.6
const _AHEAD_DISTANCE: float = 9.0
## Seconds before the same enemy is stabbed again. A sword that is stuck in
## it can be pulled out sooner.
const _STAB_AGAIN: float = 3.0
const _PULL_AGAIN: float = 0.6
## Attack speed shortens both, but not below this.
const _LEAST_AGAIN: float = 0.5
const _DANCE_COUNT: int = 10
const _DANCE_DISTANCE: float = 10.0
## Swords in the air at once, waiting ones included.
const _MOST_SWORDS: int = 16
const _PULL_LENGTH: float = 3.2

var _passed: PassedEnemies = PassedEnemies.new()
## Enemies jumped over lately, by serial, and the tick it happened.
var _jumped: Dictionary = {}
var _swords: Array[PhantomSword] = []
## Swords on their first stab. Only these go on to fly ahead or hang.
var _first_stabs: Dictionary = {}
var _allowance: float = _STABS_PER_SECOND
var _dance_steps: int = 0
var _procession: SwordProcession
var _stuck: StuckSwords
var _patient: PatientSwords
var _wrist: TurnedWrist
## When each enemy was last stabbed, by key. Only with Icicle Swords.
var _stabbed: Dictionary = {}


func _ready() -> void:
	player.health.damaged.connect(_on_player_hurt)


func _physics_process(delta: float) -> void:
	_allowance = minf(_allowance + _STABS_PER_SECOND * delta, _STABS_PER_SECOND)
	_cooldown_left = 1.0 - minf(_allowance, 1.0)
	_passed.reach = value("reach")
	_passed.again_after = _get_pass_pause()
	_passed.step(player)
	var horde: HordeSim = HordeSim.find(self)
	for index in _passed.fresh:
		if _patient != null and _patient.hang(Foe.from_swarm(horde, index)):
			_count_pass()
		elif _wrist != null and _turn_wrist(Foe.from_swarm(horde, index)):
			_count_pass()
		elif _stuck == null or not _pull_out(horde.agents.serials[index]):
			_on_passed(horde.get_agent_position(index))
	for boss in _passed.fresh_bosses:
		if _patient != null and _patient.hang(Foe.from_boss(boss)):
			_count_pass()
		elif _stuck == null or not _pull_out(-boss.get_instance_id()):
			_on_passed(boss.global_position)
	if is_on("from_above") and horde != null and not player.is_on_floor():
		_look_below(horde)
	if _procession != null:
		_procession.follow(player.global_position)


func _on_upgraded() -> void:
	if is_on("icicle") and _stuck == null:
		_stuck = StuckSwords.new()
		add_child(_stuck)
	if is_on("patient") and _patient == null:
		_patient = PatientSwords.new()
		_patient.ability = self
		_patient.make_cut = _make_cut
		add_child(_patient)
	if is_on("wrist") and _wrist == null:
		_wrist = TurnedWrist.new()
		_wrist.ability = self
		_wrist.make_cut = _make_cut
		add_child(_wrist)
	if is_on("procession") and _procession == null:
		_procession = SwordProcession.new()
		_procession.make_cut = _make_cut
		add_child(_procession)
	if _procession != null:
		_procession.half_width = _get_half_width()


## Turned Wrist. Two hands take two neighbors.
func _turn_wrist(foe: Foe) -> bool:
	if not _wrist.turn(foe, 2 if is_on("twin") else 1):
		return false
	if is_on("hangs"):
		_hang_sword(foe.get_position())
	return true


## Icicle Swords. True if this pass is dealt with: the sword in the enemy
## came out, or it was stabbed too short a time ago.
func _pull_out(key: int) -> bool:
	var now: int = Engine.get_physics_frames()
	var foe: Foe = _stuck.pull(key)
	if foe != null:
		var heading: Vector3 = player.get_facing_direction()
		var middle: Vector3 = foe.get_position() + Vector3.UP * 1.1
		var hit: HitInfo = _make_cut()
		foe.strike(hit, heading)
		SlashFlash.along(Level.of(self), middle + heading, heading, _PULL_LENGTH)
		FrostFx.chips(self, middle)
		SearingEdgeRule.leave(self, middle - heading * 1.2, middle + heading * 1.2, hit)
		player.offense.report_cut(heading, self)
		_count_pass()
		Sfx.play(&"slash", -7.0)
		_stabbed[key] = now
		return true
	if now - int(_stabbed.get(key, -10000)) < _get_pause(_STAB_AGAIN) * Engine.physics_ticks_per_second:
		return true
	if _stabbed.size() > 200:
		_stabbed.clear()
	_stabbed[key] = now
	return false


## Leaves a sword in the enemy that was stabbed at `place`.
func _stick(place: Vector3, direction: Vector3) -> void:
	var near: Array[Foe] = Foe.toughest(self, place, _get_half_width() + 0.5, 1)
	if not near.is_empty():
		_stuck.put(near[0], direction if absf(direction.y) < 0.9 else Vector3.FORWARD)


func _on_passed(place: Vector3) -> void:
	_count_pass()
	if not _take_stab():
		return
	var direction: Vector3 = player.global_position - place
	direction.y = 0.0
	direction = direction.normalized()
	if direction == Vector3.ZERO:
		direction = player.get_facing_direction()
	if is_on("twin"):
		# The two cross at a right angle, one from each far side.
		for side: float in [-0.8, 0.8]:
			_stab(place, direction.rotated(Vector3.UP, side))
	else:
		_stab(place, direction)
	_stab_with_extra(place, direction)
	player.offense.report_cut(direction, self)
	Sfx.play(&"slash", -9.0)


## Finds enemies right under a jumping player.
func _look_below(horde: HordeSim) -> void:
	var now: int = Engine.get_physics_frames()
	var feet: Vector3 = player.global_position
	for index in horde.query_circle(feet, _OVER_REACH):
		var place: Vector3 = horde.get_agent_position(index)
		var serial: int = horde.agents.serials[index]
		if feet.y - place.y < _OVER_HEIGHT or now - int(_jumped.get(serial, -10000)) < _get_pause(_STAB_AGAIN) * 60.0:
			continue
		_jumped[serial] = now
		_passed.ticks[serial] = now
		_count_pass()
		if _take_stab():
			var sword: PhantomSword = _get_idle_sword()
			if sword != null:
				_first_stabs[sword] = true
				sword.drop(place, _get_half_width(), _make_cut(), _PIN_TIME)
	if _jumped.size() > 60:
		_jumped.clear()


func _count_pass() -> void:
	if _procession != null:
		_procession.add_sword()
	if not is_on("dance"):
		return
	_dance_steps += 1
	if _dance_steps >= _DANCE_COUNT:
		_dance_steps = 0
		_dance()


## Ten swords around the player fly outward.
func _dance() -> void:
	var center: Vector3 = player.global_position + Vector3.UP
	for n in _DANCE_COUNT:
		var direction: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _DANCE_COUNT)
		FlyingSword.launch(Level.of(self), center + direction, direction, _DANCE_DISTANCE, _get_half_width(), _make_cut())
	Sfx.play(&"judgement", -8.0)


## Swords cannot be in more than one place, so attack speed beyond the
## shortest pause makes them hit harder.
func get_overflow() -> float:
	return maxf(get_rate() * _LEAST_AGAIN / _STAB_AGAIN, 1.0)


## Seconds before the same enemy is stabbed again.
func _get_pause(seconds: float) -> float:
	return maxf(seconds / get_rate(), _LEAST_AGAIN)


## Seconds before the same enemy counts as passed again.
func _get_pass_pause() -> float:
	if _stuck != null:
		return _get_pause(_PULL_AGAIN)
	return _get_pause(_STAB_AGAIN)


## True if a stab may start now: a sword is free and there were not too
## many this second.
func _take_stab() -> bool:
	if _allowance < 1.0:
		return false
	var busy: int = 0
	for sword in _swords:
		if sword.is_stabbing() and _first_stabs.has(sword):
			busy += 1
	var limit: int = int(value("swords", 1.0))
	if is_on("twin"):
		limit *= 2
	if busy >= limit:
		return false
	_allowance -= 1.0
	return true


func _stab(place: Vector3, direction: Vector3) -> void:
	var sword: PhantomSword = _get_idle_sword()
	if sword != null:
		_first_stabs[sword] = true
		sword.stab(place, direction, _get_half_width(), _make_cut())
		SearingEdgeRule.leave(self, place - direction * 1.5 + Vector3.UP, place + direction * 1.5 + Vector3.UP, _make_cut())


## An extra projectile is one more sword that stabs the same enemy, each from
## another side. They do nothing further.
func _stab_with_extra(place: Vector3, direction: Vector3) -> void:
	var count: int = get_extra_count()
	for n in count:
		var sword: PhantomSword = _get_idle_sword()
		if sword == null:
			break
		set_share(n, 0)
		sword.stab(place, direction.rotated(Vector3.UP, TAU * (n + 1) / (count + 1)), _get_half_width(), _make_cut())
	shot_share = 1.0


func _on_stab_finished(sword: PhantomSword, place: Vector3, direction: Vector3) -> void:
	if not _first_stabs.erase(sword):
		return
	if _stuck != null:
		_stick(place - direction * _STAB_END if direction.y == 0.0 else place, direction)
	if is_on("flies_ahead"):
		var heading: Vector3 = player.get_move_direction()
		heading.y = 0.0
		if heading.length() < 0.1:
			heading = player.get_facing_direction()
		heading = heading.normalized()
		var from: Vector3 = player.global_position + heading + Vector3.UP
		var flying: FlyingSword = FlyingSword.launch(Level.of(self), from, heading, _AHEAD_DISTANCE, _get_half_width(), _make_cut())
		flying.max_hits = 1
		if is_on("hangs"):
			flying.ended = _hang_sword
	elif is_on("hangs"):
		_hang_sword(place)


func _hang_sword(place: Vector3) -> void:
	var sword: PhantomSword = _get_idle_sword()
	if sword == null:
		return
	place.y = HordeSim.find(self).nav.height_at(place)
	sword.hang(place, _get_half_width(), _make_cut())


## A sword that is not in use. Null when too many are in the air.
func _get_idle_sword() -> PhantomSword:
	for sword in _swords:
		if sword.is_idle():
			return sword
	if _swords.size() >= _MOST_SWORDS:
		return null
	var made: PhantomSword = PhantomSword.new()
	add_child(made)
	made.finished.connect(_on_stab_finished)
	_swords.append(made)
	return made


func _on_player_hurt(_amount: float) -> void:
	_dance_steps = 0
	if _procession != null and _procession.get_count() > 0:
		_procession.scatter(player.global_position)


func _make_cut() -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), _FORCE)
	if _stuck != null:
		hit.status = Status.Kind.CHILLED
		hit.status_time = _CHILL_TIME
		hit.status_power = 0.4
	return hit


func _get_half_width() -> float:
	return scaled_area(_HALF_WIDTH * value("size", 1.0))
