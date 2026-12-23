class_name HollowFistRule
extends TraitRule
## The rule of the Hollow Fist Fusion (Necromancy + Ki). Runs while the
## player has the "hollow_fist" trait. See KiRules.
##
## A normal enemy killed by a heavy blow is knocked out of its skeleton. The
## body flies off. The skeleton stays, turns round and fights for the player
## for six seconds as one of the passing dead. Three for each blow, ten at
## once. A heavy enemy leaves a bigger skeleton that holds three. Bosses
## leave none.
##
##   var rule: HollowFistRule = HollowFistRule.find(self)   null without it
##   rule.raise_bones(place, way, is_big, 6.0)   one skeleton, for a skill
##   rule.last_place     where the last heavy blow landed. INF for none yet
##
## Class steps handled here:
##   morning_drill      a heavy blow makes all hollow skeletons strike at once
##   passing_the_fist   one whose time ends lands a last heavy blow around it

const SOURCE: StringName = &"hollow_fist"
## The skill counts its own, and may go past MOST.
const FROM_SKILL: StringName = &"out_of_their_skins"
const LAST_BLOW: StringName = &"passing_the_fist"
const PER_BLOW: int = 3
const MOST: int = 10
const SECONDS: float = 6.0
const _BIG_SIZE: float = 1.5
const _BIG_GRIP: int = 3
const _ROOM: int = ArmySim.MAX_BODIES
const _DRILL_EVERY: float = 1.0
const _DRILL_DAMAGE: float = 16.0
const _DRILL_RADIUS: float = 1.5
const _LAST_RADIUS: float = 2.5
const _LAST_DAMAGE: float = 22.0
const _LAST_DOWN: float = 0.9
## The last blow lands this long before the bones fall apart.
const _LAST_MOMENT: float = 0.06
const _PALE: Color = Color(0.55, 0.75, 1.0)

static var _small: SummonType
static var _big: SummonType

var last_place: Vector3 = Vector3.INF
## Counted for tests.
var raised_count: int = 0
var drill_count: int = 0
var last_blow_count: int = 0

## Dead waiting for the next tick: [place, way, is_big, passes on].
var _waiting: Array[Array] = []
var _hollow: Array[Summon] = []
## Skeletons that leave with no last blow.
var _quiet: Dictionary = {}
var _tick: int = -1
var _this_tick: int = 0
var _drill_wait: float = 0.0
var _army: ArmySim
var _ki: KiRules


static func find(source: Node) -> HollowFistRule:
	return source.get_tree().get_first_node_in_group(SOURCE) as HollowFistRule


func _enter_tree() -> void:
	add_to_group(SOURCE)


func _on_horde_ready() -> void:
	_army = ArmySim.find(self)
	_ki = KiRules.find(self)
	horde.agent_killed.connect(_on_killed)
	_ki.heavy_landed.connect(_on_heavy)


func _end() -> void:
	horde.agent_killed.disconnect(_on_killed)
	_ki.heavy_landed.disconnect(_on_heavy)


## The hollow skeletons that stand now.
func get_hollow() -> Array[Summon]:
	return _hollow


## Null when the army has no room, or the level no army.
func raise_bones(place: Vector3, way: Vector3, is_big: bool, seconds: float, passes_on: bool = true) -> Summon:
	if _army == null or _army.get_count() >= _ROOM:
		return null
	var summon: Summon = _army.raise_passing(RiftSpots.on_floor(horde, place), seconds, SOURCE)
	if summon == null:
		return null
	summon.type = _get_type(is_big)
	summon.size = summon.type.body_scale
	summon.body.radius = summon.type.radius
	# It never lay in the ground. It stands where the body stood.
	summon.set_state(Summon.State.STANDING)
	summon.life_left = seconds
	summon.face(way)
	if not passes_on:
		_quiet[summon] = true
	_hollow.append(summon)
	raised_count += 1
	_army.bones.burst(summon.position, 4, way * 2.0 + Vector3.UP * 2.5, summon.size)
	GraveFlash.spawn(Level.of(player), summon.position, 1.1 * summon.size, 0.5, _PALE)
	return summon


## The signal comes in the middle of the swarm's work, so the skeleton
## stands up one tick later.
func _on_killed(death: DeathInfo) -> void:
	if not _counts(death):
		return
	var now: int = Engine.get_physics_frames()
	if now != _tick:
		_tick = now
		_this_tick = 0
	_this_tick += 1
	if _this_tick > PER_BLOW:
		return
	_waiting.append([death.position, RiftSpots.flat(death.velocity).normalized(), death.type.is_heavy, death.source != LAST_BLOW])


## Those a last blow kills leave skeletons too, which pass nothing on.
func _counts(death: DeathInfo) -> bool:
	if death.type == null or death.source == FROM_SKILL:
		return false
	return death.is_heavy_blow or death.source == LAST_BLOW


func _on_heavy(blow: HeavyBlow) -> void:
	last_place = blow.get_place()
	if player.traits.has(&"morning_drill") and _drill_wait <= 0.0 and not _hollow.is_empty():
		_drill_wait = _DRILL_EVERY
		_drill()


func _step(delta: float) -> void:
	_drill_wait -= delta
	for entry in _waiting:
		if _hollow.size() < MOST:
			raise_bones(entry[0], entry[1], entry[2], SECONDS * player.stats.get_duration_multiplier(), entry[3])
	_waiting.clear()
	for n in range(_hollow.size() - 1, -1, -1):
		var summon: Summon = _hollow[n]
		if summon not in _army.summons:
			_quiet.erase(summon)
			_hollow.remove_at(n)
		elif summon.life_left <= _LAST_MOMENT and summon.is_up():
			_pass_fist(summon)
			_quiet.erase(summon)
			_hollow.remove_at(n)


## All of them throw the same punch in the same moment.
func _drill() -> void:
	drill_count += 1
	for summon in _hollow:
		if not summon.is_up():
			continue
		var foe: Foe = LightningTargets.nearest(self, summon.position, 4.0)
		if foe != null:
			summon.face(foe.get_position() - summon.position)
		var way: Vector3 = summon.get_forward()
		summon.strike_age = 0.0
		summon.attack_wait = summon.type.attack_interval
		var hit: HitInfo = _army.make_hit(summon, _DRILL_DAMAGE)
		hit.force = 6.0
		hit.is_secondary = true
		var from: Vector3 = summon.position + Vector3.UP * 1.2 * summon.size
		Hits.circle(self, summon.position + way * _DRILL_RADIUS * summon.size, _DRILL_RADIUS * summon.size, hit)
		KiFx.punch(self, from, from + way * 2.4 * summon.size, 1.3 * summon.size, false)
		KiFx.ring(self, summon.position, 1.2)
	Sfx.play(&"impact", -3.0)


## Passing the Fist, the Mythic step.
func _pass_fist(summon: Summon) -> void:
	if not player.traits.has(&"passing_the_fist") or _quiet.has(summon):
		return
	last_blow_count += 1
	var hit: HitInfo = _army.make_hit(summon, _LAST_DAMAGE)
	hit.force = 9.0
	hit.lift = 0.5
	hit.is_secondary = true
	hit.source = LAST_BLOW
	var radius: float = _LAST_RADIUS * summon.size
	Hits.circle(self, summon.position, radius, hit)
	KiFloor.knock_down_near(self, summon.position, radius, _LAST_DOWN)
	KiFx.ring(self, summon.position, radius)
	KiFx.heavy(self, summon.position, summon.get_forward())
	Sfx.play(&"impact", -5.0)


func _get_type(is_big: bool) -> SummonType:
	if _small == null:
		_small = _army.get_type(ArmySim.Kind.WARRIOR).duplicate()
		_small.grip = 1
		_big = _small.duplicate()
		_big.grip = _BIG_GRIP
		_big.body_scale = _BIG_SIZE
		_big.radius = 0.6
		_big.contact_damage *= 2.0
		_big.hit_radius = 1.6
	return _big if is_big else _small
