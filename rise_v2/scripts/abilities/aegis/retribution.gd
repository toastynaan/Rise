extends Ability
## Retribution (Aegis). A hammer of light falls on the toughest enemy, and once
## more for each blow the player has taken since last time. See AegisHammers.
##
## Values read from the data file: damage, cooldown, reach, width, most (extra
## hammers).
##
## Switches set by tiers:
##   brands       each hammer Brands everyone this near to its target
##   one_hammer   all of them become one, this much harder than together
##   judgment     they fall on different Branded enemies, with this radius
##   heavy_count  a blow of a heavy enemy or boss counts as three
##   sentence     seconds between two Sentences. See TheSentence
##   reckoning    seconds between two Days of Reckoning: when the barrier
##                breaks, a hammer falls on every Branded enemy near
##   long_drop    Long Drop, with Recoil: they wait for a landing and fall
##                around the crater. See LongDrop
##   verdict      Verdict of the Fallen, with Deathwatch: one more for each
##                summon that fell, beside its grave. See FallenVerdict
##   thunder      Countercurrent: a hammer also for each numb enemy the player
##                ran through. They leave the target Shocked

const _FORCE: float = 5.0
const _GAP: float = 0.11
const _ROOM: float = 40.0
const _MOST_RECKONED: int = 30

var _seen: int = 0
var _seen_passes: int = 0
var _is_listening: bool = false
var _sentence_wait: float = 3.0
var _reckoning_wait: float = 0.0
var _long_drop: LongDrop = LongDrop.new()
var _verdict: FallenVerdict = FallenVerdict.new()


func _ready() -> void:
	_seen = _count_blows()
	if get_parent() == player.loadout:
		player.barrier.broke.connect(_on_broke)


func _physics_process(delta: float) -> void:
	super(delta)
	_reckoning_wait -= delta
	if is_on("long_drop"):
		_long_drop.step(self)
		if _long_drop.is_called(self):
			make_ready()
	if is_on("verdict"):
		_verdict.watch(self)
	if not is_on("sentence") or get_parent() != player.loadout:
		return
	_sentence_wait -= delta * player.stats.get_school_rate(definition.school)
	if _sentence_wait <= 0.0:
		_sentence_wait = value("sentence") if _pass_sentence() else 0.5


func _activate() -> bool:
	var owed: int = 1 + clampi(_count_blows() - _seen, 0, int(value("most", 5.0)))
	if is_on("long_drop") and get_parent() == player.loadout and not _long_drop.may_fall(self, owed):
		return false
	var count: int = owed
	var fallen: int = 0
	if is_on("verdict") and get_parent() == player.loadout:
		fallen = _verdict.strike(self, _drop, int(value("most", 5.0)) + 1 - owed)
	var called: Array[Foe] = _long_drop.find_targets(self, count)
	var toughest: Foe = LightningTargets.toughest(self, player.global_position, value("reach", 10.0))
	if not called.is_empty():
		toughest = called[0]
	if toughest == null:
		return fallen > 0
	_seen = _count_blows()
	count = mini(count + _claim_passes(), 1 + int(value("most", 5.0)))
	if value("one_hammer") > 0.0:
		_drop(toughest, value("damage") * count * value("one_hammer"), 0, 1.0 + 0.3 * count, value("width", 1.0) * (1.0 + 0.12 * count))
		return true
	var targets: Array[Foe] = [toughest]
	if value("judgment") > 0.0:
		var branded: Array[Foe] = AegisBrand.find(self, player.global_position, value("reach", 10.0), count)
		if not branded.is_empty():
			targets = branded
	if not called.is_empty():
		targets = called
	for n in count:
		var radius: float = maxf(value("width", 1.0), value("judgment"))
		_drop(targets[n % targets.size()], value("damage"), n, 1.0, radius)
	return true


func _count_blows() -> int:
	return player.barrier.blow_weight if is_on("heavy_count") else player.barrier.blow_count


## Thunder Hammer: numb enemies the player ran through since the last time.
func _claim_passes() -> int:
	var rule: CountercurrentRule = CountercurrentRule.find(self) if is_on("thunder") else null
	if rule == null or get_parent() != player.loadout:
		return 0
	if not _is_listening:
		_is_listening = true
		AegisHammers.of(self).landed.connect(_on_landed)
	var fresh: int = rule.passes - _seen_passes
	_seen_passes = rule.passes
	return maxi(fresh, 0)


func _on_landed(one: AegisHammers.Drop) -> void:
	if one.hit.source == definition.id:
		LightningFx.strike(self, one.place, one.radius, 0.6)


func _on_upgraded() -> void:
	_seen = _count_blows()
	var rule: CountercurrentRule = CountercurrentRule.find(self) if is_on("thunder") else null
	if rule != null and _seen_passes == 0:
		_seen_passes = rule.passes


func _drop(foe: Foe, damage: float, n: int, size: float, radius: float) -> AegisHammers.Drop:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, damage, _FORCE)
	hit.status = Status.Kind.NONE
	if is_on("thunder"):
		player.offense.add_status(hit, Status.Kind.SHOCKED, CountercurrentRule.SHOCK_TIME, CountercurrentRule.SHOCK_POWER)
	var one: AegisHammers.Drop = AegisHammers.of(self).drop(foe, hit, scaled_area(radius))
	one.delay = _GAP * n
	one.size = size
	if value("brands") > 0.0:
		one.brands = scaled_area(value("brands"))
	return one


func _pass_sentence() -> bool:
	var foe: Foe = LightningTargets.toughest(self, player.global_position, value("reach", 10.0) + 4.0)
	if foe == null:
		return false
	var sentence: TheSentence = TheSentence.new()
	sentence.player = player
	sentence.foe = foe
	sentence.make_blow = func(worth: float) -> HitInfo: return make_hit(HitInfo.Kind.BLUNT, value("damage") * worth, 12.0)
	Level.of(self).add_child(sentence)
	return true


func _on_broke(_broken: BarrierBreak) -> void:
	if not is_on("reckoning") or _reckoning_wait > 0.0:
		return
	var condemned: Array[Foe] = AegisBrand.find(self, player.global_position, _ROOM, _MOST_RECKONED)
	if condemned.is_empty():
		return
	_reckoning_wait = value("reckoning")
	for n in condemned.size():
		_drop(condemned[n], value("damage"), 0, 1.0, value("width", 1.0)).delay = 0.25 + 0.025 * n
	Sfx.play(&"judgement", -2.0)
