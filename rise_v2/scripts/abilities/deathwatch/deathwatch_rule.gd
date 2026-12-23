class_name DeathwatchRule
extends AegisStep
## Deathwatch (Necromancy + Aegis): when the barrier breaks each piece flies to
## a summon, up to eight. It becomes a shield-bearer and plants itself where it
## stands. While Broken, a blow at a player within two meters of a bearer hits
## the bearer. See ShieldBearers.
##
##   var rule: DeathwatchRule = DeathwatchRule.of(self)   null without the Fusion
##   rule.bearers
##   rule.oath_way = way      the next break sends them marching that way
##   rule.march(3, way)       a row marches without a break. See OathMarch
##
## Each bearer catches two blows, then falls and leaves a grave. After a caught
## blow the next always goes through. With no army three passing dead take up
## the pieces.
##
## Traits handled here:
##   shield_bash    each blow a bearer catches throws back all in front of it
##   last_relief    when the barrier returns, the bearers still standing charge
##                  outward behind their shields

const OATH: StringName = &"break_the_oath"
const SOURCE: StringName = &"deathwatch"
const MOST: int = 8
const PASSING: int = 3
const REACH: float = 2.0
const _GIANT: float = 1.4
const _PASSING_LIFE: float = 7.0
const _PASSING_RING: float = 3.4
const _BASH_REACH: float = 3.2
const _BASH_MOST: int = 12
const _RELIEF_LENGTH: float = 8.0
const _RELIEF_SPEED: float = 15.0

static var _current: DeathwatchRule

var bearers: ShieldBearers
var army: ArmySim
var oath_way: Vector3 = Vector3.ZERO
## Blows that bearers have caught since the floor loaded.
var caught_count: int = 0

var _must_pass: bool = false
## Blows caught since the last tick: [bearer, blow].
var _due: Array[Array] = []


static func of(_source: Node) -> DeathwatchRule:
	return _current if is_instance_valid(_current) and _current.bearers != null else null


func _on_horde_ready() -> void:
	super()
	army = ArmySim.find(self)
	if army == null:
		return
	_current = self
	bearers = ShieldBearers.new(army)
	army.orders.insert(0, bearers)
	add_child(bearers.view)
	barrier.piece_takers.append(_take_pieces)
	barrier.diverters.append(_divert)
	barrier.returned.connect(_on_returned)


func _end() -> void:
	barrier.piece_takers.erase(_take_pieces)
	barrier.diverters.erase(_divert)
	if army != null:
		bearers.clear()
		army.orders.erase(bearers)


## A row of the dead that marches behind locked shields and then stands. With
## no army, or without `wants_army`, three passing dead do it.
func march(count: int, way: Vector3, wants_army: bool) -> void:
	var row: Array[Summon] = []
	if wants_army:
		row = _pick(count)
	if row.is_empty():
		for n in PASSING:
			_add_passing(row, player.global_position + way * 1.6)
	var one: OathMarch = OathMarch.new()
	one.rule = self
	one.row = row
	one.way = way
	Level.of(self).add_child(one)


func make_hit(damage: float, force: float) -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, damage, force, Schools.School.NECROMANCY)
	hit.source = SOURCE
	hit.is_secondary = true
	return hit


## AegisRules asks when the barrier breaks.
func _take_pieces(broken: BarrierBreak) -> bool:
	_must_pass = false
	bearers.clear()
	if broken.source == OATH and oath_way != Vector3.ZERO:
		march(mini(broken.pieces, MOST), oath_way, true)
		oath_way = Vector3.ZERO
		return true
	var chosen: Array[Summon] = _pick(mini(broken.pieces, MOST))
	if chosen.is_empty():
		for n in PASSING:
			var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / PASSING)
			var place: Vector3 = RiftSpots.find_open(horde, broken.place + out * _PASSING_RING, 3.0)
			_add_passing(chosen, place if place.is_finite() else broken.place)
	for summon in chosen:
		AegisFx.streak(self, broken.place, summon.position)
		bearers.plant(summon)
	return true


## Those nearest to the player. Giants only when nobody else is left.
func _pick(count: int) -> Array[Summon]:
	var here: Vector3 = player.global_position
	var found: Array[Summon] = []
	for summon in army.summons:
		if summon.is_up() and not summon.is_led:
			found.append(summon)
	found.sort_custom(func(a: Summon, b: Summon) -> bool:
		var is_big: bool = a.size > _GIANT
		if is_big != (b.size > _GIANT):
			return not is_big
		return a.position.distance_squared_to(here) < b.position.distance_squared_to(here))
	return found.slice(0, count)


func _add_passing(list: Array[Summon], place: Vector3) -> void:
	var summon: Summon = army.raise_passing(place, _PASSING_LIFE, SOURCE)
	if summon != null:
		summon.state_age = Summon.RISE_TIME * 0.6
		list.append(summon)


## AegisBarrier asks while Broken.
func _divert(blow: AegisBlow) -> bool:
	if _must_pass:
		_must_pass = false
		return false
	var one: ShieldBearers.Bearer = bearers.find_near(player.global_position, REACH)
	if one == null:
		return false
	one.catches -= 1
	_must_pass = true
	caught_count += 1
	_due.append([one, blow])
	return true


func _on_struck(blow: AegisBlow) -> void:
	# A shield or a mirror caught it. The next blow is not a bearer's either.
	if blow.landing == AegisBlow.Landing.CAUGHT and blow.is_broken:
		_must_pass = true


func _step(_delta: float) -> void:
	if bearers == null:
		return
	var due: Array[Array] = _due
	_due = []
	for pair in due:
		_take_blow(pair[0], pair[1])
	bearers.show()


func _take_blow(one: ShieldBearers.Bearer, blow: AegisBlow) -> void:
	var place: Vector3 = one.summon.position
	var way: Vector3 = RiftSpots.flat(blow.place - place).normalized()
	one.flash = 1.0
	one.summon.face(way)
	one.summon.flash_left = MannequinSpec.FLASH_TIME
	AegisFx.streak(self, player.global_position, place)
	AegisFx.stamp(self, place + way * 0.6, way, 1.5)
	Sfx.play(&"grasp", -8.0)
	if player.traits.has(&"shield_bash"):
		_bash(place, way)
	if one.catches <= 0:
		bearers.fall(one)


func _bash(place: Vector3, way: Vector3) -> void:
	var hit: HitInfo = make_hit(aegis.get_answer_damage(), 12.0)
	hit.throws = true
	var count: int = 0
	for foe in LightningTargets.around(self, place, _BASH_REACH):
		var out: Vector3 = RiftSpots.flat(foe.get_position() - place).normalized()
		if out.dot(way) > 0.0 and count < _BASH_MOST:
			count += 1
			foe.strike(hit, out)
	AegisFx.stamp(self, place + way * 1.4, way, 2.8)
	DustClouds.puff(self, place + way, 0.9)


func _on_returned() -> void:
	if player.traits.has(&"last_relief"):
		for one in bearers.get_all():
			_relieve(one.summon)
	bearers.clear()


## Last Relief: away from the player, with the shield in front.
func _relieve(summon: Summon) -> void:
	if not summon.is_up() or summon.is_led:
		return
	var way: Vector3 = RiftSpots.flat(summon.position - player.global_position).normalized()
	way = way if way != Vector3.ZERO else summon.get_forward()
	var end: Vector3 = summon.position
	for n in int(_RELIEF_LENGTH):
		if not horde.nav.is_walkable_at(end + way):
			break
		end += way
	var hit: HitInfo = make_hit(aegis.get_answer_damage() * 2.0, 12.0)
	hit.throws = true
	var struck: CutOnce = CutOnce.new()
	var shield: MeshInstance3D = SoulLook.show(AegisLook.tower(), AegisLook.light())
	add_child(shield)
	var dash: SummonDash = SummonDash.send(army, summon, PackedVector3Array([end]), _RELIEF_SPEED)
	dash.tree_exited.connect(shield.queue_free)
	dash.moved = func(from: Vector3, to: Vector3) -> void:
		struck.strip(self, from, to + way * 0.6, 1.3, hit, way)
		shield.global_transform = SoulLook.aim(to + way * 0.7 + Vector3.UP * 0.95, way, Vector3.ONE * 1.8)
