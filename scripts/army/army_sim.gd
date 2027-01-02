class_name ArmySim
extends Node3D
## The player's dead. Owns every summon and runs them once per physics
## tick.
##
## Attach to the Army root (scenes/army/army.tscn):
##
##   Army (Node3D)              <- this script. In group "army".
##   ├── Renderer (Node3D)      <- army_renderer.gd, draws the summons
##   ├── Graves (Node3D)        <- graves.gd, the open graves
##   ├── Bones (Node3D)         <- bone_bits.gd, bones and earth that fly
##   ├── Sprouts (Node3D)       <- floor_sprouts.gd, bone spears and hands
##   ├── Arrows (Node3D)        <- dead_arrows.gd
##   └── Rites (Node)           <- army_rites.gd, passives and class steps
##
## Each summon is a Summon object. The work of a tick is split between
## ArmyBrain (where each one goes), ArmyGrapple (holding enemies and being
## hurt by them) and ArmyCombat (attacking). ArmyRecruiter decides who may
## be raised and what it costs. `orders` are things the army does together,
## such as Command or Encircle.
##
## There are two sorts of dead:
##   the standing army   raise(). 36 at most. They leave a grave when they
##                       fall and cost Souls to raise again.
##   the passing dead    raise_passing(). Fight for some seconds and
##                       crumble. No Souls, no grave.
## Champions and the dead with a name (raise_champion, raise_named) belong to neither:
## they stay until they fall, and cost nothing.
## Together 50 at most. A new body crumbles the oldest passing one if there
## is no room.
##
## Find the army from any node with ArmySim.find(self). A level without an
## Army scene simply has no summons.

## A summon of the standing army fell. `grave` may be null.
signal fell(summon: Summon, grave: Grave)
## A summon caught an enemy and holds it.
signal grappled(summon: Summon, enemy_index: int)
## A summon began to climb out of a grave.
signal climbed(summon: Summon, grave: Grave)
## A summon's blow has just landed.
signal struck(summon: Summon)

## What the player owns summons of. The first places of the roster.
enum Unit { WARRIOR, ARCHER, COLOSSUS, ASSASSIN }
## Every body in the roster, in its order.
enum Kind { WARRIOR, ARCHER, COLOSSUS, ASSASSIN, KNIGHT, COMMANDER, CHAMPION, CORVANE, URGAN, VESK, OSSIAN }

const GROUP: String = "army"
const UNIT_COUNT: int = 4
const MAX_STANDING: int = 36
const MAX_BODIES: int = 50
## The ability each kind of summon's damage is counted under.
const SOURCES: Array[StringName] = [&"raise_warrior", &"raise_archer", &"bone_colossus", &"raise_rogue"]
## Ticks between two looks for the thickest group.
const _CROWD_TICKS: int = 30
const _CROWD_RANGE: float = 14.0
## Bones that fly when a summon falls, for a body of size 1.
const _FALL_BONES: int = 11
## How the strikes of the Ember Guard burn.
const _EMBER_TIME: float = 3.0
const _EMBER_POWER: float = 3.0

## The summon types, in the order of Kind. They are SummonType resources.
@export var roster: EnemyRoster

var summons: Array[Summon] = []

## Per-unit bonuses set by the abilities' upgrades: one entry per Unit.
var health_scales: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
var damage_scales: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
var rate_scales: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
var area_scales: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
## How many enemies one blow or one arrow hits. A slam hits everyone in reach.
var target_counts: PackedInt32Array = PackedInt32Array([1, 1, 1, 1])

## The middle of the thickest group near the player, looked up twice a
## second. INF when there is none.
var crowd: Vector3 = Vector3.INF
## The enemy that Pointing Finger marks, or null.
var finger: FingerMark
## Things the whole army does together, the most important first.
var orders: Array[ArmyOrder] = []
var command: CommandCharge
var recruiter: ArmyRecruiter
## Summons that Force throws. See SummonThrows.
var throws: SummonThrows

## Asked before a blow lands on a summon. Each is a func(summon: Summon,
## striker: Foe) -> bool that returns true if it takes the blow itself.
## `striker` is null when nobody can be named. See IcePlates.
var guards: Array[Callable] = []
## How long the last ticks took, in milliseconds. For the debug overlay.
var step_msec: float = 0.0

var player: PlayerController
var horde: HordeSim

var _brain: ArmyBrain
var _grapple: ArmyGrapple
var _combat: ArmyCombat
var _tick: int = 0
var _next_angle: float = 0.0
## Rules that ability tiers switched on. See set_rule().
var _rules: Dictionary = {}

@onready var renderer: ArmyRenderer = $Renderer
@onready var graves: Graves = $Graves
@onready var bones: BoneBits = $Bones
@onready var sprouts: FloorSprouts = $Sprouts
@onready var arrows: DeadArrows = $Arrows


static func find(node: Node) -> ArmySim:
	return node.get_tree().get_first_node_in_group(GROUP) as ArmySim


func _ready() -> void:
	add_to_group(GROUP)
	_brain = ArmyBrain.new(self)
	_grapple = ArmyGrapple.new(self)
	_combat = ArmyCombat.new(self)
	recruiter = ArmyRecruiter.new(self)
	throws = SummonThrows.new(self)
	command = CommandCharge.new(self)
	orders = [command, Encircle.new(self), WedgeCharge.new(self), ShieldWall.new(self)]
	_connect.call_deferred()


func _physics_process(delta: float) -> void:
	if player == null or horde == null or not horde.is_running():
		return
	var started: int = Time.get_ticks_usec()
	_tick += 1
	if _tick % _CROWD_TICKS == 0 and not summons.is_empty():
		crowd = Targeting.densest(self, player.global_position, _CROWD_RANGE, 3.0)
	for summon in summons:
		summon.previous_position = summon.position
		_advance_state(summon, delta)
	for order in orders:
		order.step(delta)
	throws.step(delta)
	_brain.step(delta)
	_grapple.step(delta)
	_combat.step(delta)
	_settle_fallen()
	step_msec = lerpf(step_msec, (Time.get_ticks_usec() - started) / 1000.0, 0.1)


# --- Counting ---------------------------------------------------------------

func get_count() -> int:
	return summons.size()


## Standing summons of one unit. Knights and the Commander are warriors.
func count_of(unit: int) -> int:
	var total: int = 0
	for summon in summons:
		if summon.unit == unit and summon.is_alive() and not summon.is_passing():
			total += 1
	return total


func count_kind(kind: int) -> int:
	var total: int = 0
	for summon in summons:
		if summon.kind == kind and summon.is_alive():
			total += 1
	return total


## Everyone who is raised again with Souls.
func count_standing() -> int:
	var total: int = 0
	for summon in summons:
		if summon.is_alive() and not summon.is_passing() and summon.unit >= 0:
			total += 1
	return total


func get_type(kind: int) -> SummonType:
	return roster.types[kind] as SummonType


## Warriors on their feet that no ability is leading.
func get_warriors() -> Array[Summon]:
	var result: Array[Summon] = []
	for summon in summons:
		if summon.unit == Unit.WARRIOR and summon.is_up() and not summon.is_passing() and not summon.is_led:
			result.append(summon)
	return result


## How a summon looks now. Warriors carry wards once Raise Warrior has them.
## The passing dead never do.
func get_look(summon: Summon) -> SummonLooks.Look:
	if summon.is_wraith:
		return SummonLooks.Look.WRAITH
	if summon.look >= 0:
		return summon.look as SummonLooks.Look
	if summon.kind == Kind.WARRIOR and is_thrall(summon):
		return SummonLooks.Look.THRALL
	if summon.kind == Kind.WARRIOR and is_ember_guard(summon):
		return SummonLooks.Look.EMBER
	if summon.unit == Unit.COLOSSUS and has_rule(&"flesh_colossus"):
		return SummonLooks.Look.FLESH
	if summon.kind == Kind.WARRIOR and not summon.is_passing() and has_rule(&"shields"):
		return SummonLooks.Look.WARDED
	return summon.type.look


## True for a warrior of Raise Warrior once that has Blood Thralls.
func is_thrall(summon: Summon) -> bool:
	return summon.unit == Unit.WARRIOR and not summon.is_passing() and has_rule(&"blood_thralls")


## True for a warrior of Raise Warrior once that has Ember Guard.
func is_ember_guard(summon: Summon) -> bool:
	return summon.unit == Unit.WARRIOR and not summon.is_passing() and has_rule(&"ember_guard")


# --- Raising ----------------------------------------------------------------

## Adds one summon to the standing army at `place`. It climbs out of the
## floor there. Returns null when the army is full.
func raise(unit: Unit, place: Vector3, kind: int = -1) -> Summon:
	if count_standing() >= MAX_STANDING or not _make_room():
		return null
	return _make(unit, kind if kind >= 0 else unit as int, place)


## Raises a summon where the army would: out of `grave`, or the best open
## one, or beside the player when there is none.
func raise_next(unit: Unit, grave: Grave = null) -> Summon:
	if grave == null:
		grave = recruiter.pick_grave(unit)
	var kind: int = unit
	var place: Vector3 = Vector3.ZERO
	if grave == null:
		place = recruiter.pick_spot()
	else:
		place = grave.position
		kind = recruiter.pick_kind(unit, grave)
	var summon: Summon = raise(unit, place, kind)
	if summon != null and grave != null:
		graves.use(grave)
		climbed.emit(summon, grave)
	return summon


## Adds one of the passing dead for `seconds`. `source` is the ability its
## damage counts for.
func raise_passing(place: Vector3, seconds: float, source: StringName, kind: int = Kind.WARRIOR) -> Summon:
	if not _make_room():
		return null
	var summon: Summon = _make(mini(kind, UNIT_COUNT - 1), kind, place)
	summon.life_left = seconds + Summon.RISE_TIME
	summon.source = source
	return summon


## Adds a risen enemy. It belongs to no unit and is never raised again.
func raise_champion(place: Vector3) -> Summon:
	if not _make_room():
		return null
	return _make(-1, Kind.CHAMPION, place)


## Adds one of the four with a name. Like a champion he belongs to no unit: NamedDead
## brings him back. `source` is the ability his damage counts for.
func raise_named(kind: Kind, place: Vector3, source: StringName) -> Summon:
	if not _make_room():
		return null
	var summon: Summon = _make(-1, kind, place)
	summon.source = source
	return summon


## Takes a summon away without it counting as a fall.
func dismiss(summon: Summon) -> void:
	summons.erase(summon)
	if horde != null:
		horde.blockers.list.erase(summon.body)


## Passes an ability's numbers to every summon of one unit. Those already
## standing gain the extra health.
func set_scales(unit: int, health: float, damage: float, rate: float, area: float) -> void:
	health_scales[unit] = health
	damage_scales[unit] = damage
	rate_scales[unit] = rate
	area_scales[unit] = area
	if player == null:
		return
	for summon in summons:
		if summon.unit == unit and not summon.is_passing() and summon.is_alive():
			var full: float = _get_full_health(summon)
			summon.health = clampf(summon.health + full - summon.max_health, 1.0, full)
			summon.max_health = full


## Takes away every standing summon of one unit.
func dismiss_unit(unit: int) -> void:
	for summon in summons.duplicate():
		if summon.unit == unit and not summon.is_passing():
			dismiss(summon)


## Turns a summon into another kind, at full health.
func change_kind(summon: Summon, kind: int) -> void:
	summon.kind = kind
	summon.look = -1
	summon.type = get_type(kind)
	summon.max_health = _get_full_health(summon)
	summon.health = summon.max_health
	summon.body.radius = summon.type.radius


## Free raises are spent before Souls. An upgrade gives some, and so does
## anything that should bring a summon back at no cost.
func add_free_raises(unit: Unit, amount: int) -> void:
	recruiter.free_raises[unit] += amount


# --- Hurting ----------------------------------------------------------------

## `striker` is the enemy that struck, where it is known.
func hurt(summon: Summon, damage: float, striker: Foe = null) -> void:
	if not summon.is_up() or summon.is_unseen or damage <= 0.0:
		return
	for guard in guards:
		if guard.call(summon, striker):
			return
	summon.health -= damage
	summon.flash_left = MannequinSpec.FLASH_TIME


## Hurts every summon within `radius` of `center`.
func hurt_circle(center: Vector3, radius: float, damage: float, striker: Foe = null) -> void:
	hurt_matching(func(position: Vector3, unit_radius: float) -> bool:
		var offset: Vector3 = position - center
		return Vector2(offset.x, offset.z).length() <= radius + unit_radius, damage, striker)


## Hurts every summon that `is_inside` says the attack covers. It is called
## with a summon's position and radius. Boss attacks and explosions come
## through here, by way of EnemyAttacks.
func hurt_matching(is_inside: Callable, damage: float, striker: Foe = null) -> void:
	for summon in summons:
		if summon.is_up() and is_inside.call(summon.position, summon.type.radius):
			hurt(summon, damage, striker)


# --- For abilities and other schools ----------------------------------------

## The positions of the `count` summons of one kind nearest to `origin`.
func get_nearest_positions(unit: Unit, origin: Vector3, count: int) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for summon in _get_nearest(unit, origin, count):
		result.append(summon.position)
	return result


## Archers shoot through graves while this is set. Null ends it.
func set_arrows_from_below(below: ArrowsFromBelow) -> void:
	_combat.below = below


## Switches on a rule that an ability's tier brings, for example
## &"shields".
func set_rule(rule: StringName, is_on: bool) -> void:
	_rules[rule] = is_on


func has_rule(rule: StringName) -> bool:
	return _rules.get(rule, false)


func has_trait(trait_name: StringName) -> bool:
	return player != null and player.traits.has(trait_name)


## A hit dealt by a summon, with the player's bonuses. `base` is the
## damage before them.
func make_hit(summon: Summon, base: float) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.damage = base * summon.damage_scale * player.stats.get_summon_damage_multiplier()
	if summon.unit >= 0:
		hit.damage *= damage_scales[summon.unit]
	if command.is_active():
		hit.damage *= command.damage_scale
	hit.school = Schools.School.NECROMANCY
	hit.source = summon.source
	hit.wounds = summon.wounds
	hit.feeds = summon.feeds
	if is_thrall(summon):
		hit.wounds = 1
		hit.feeds = Summon.THRALL_FEEDS
	if is_ember_guard(summon):
		player.offense.add_status(hit, Status.Kind.BURNING, _EMBER_TIME, _EMBER_POWER)
	if summon.shock_power > 0.0:
		player.offense.add_status(hit, Status.Kind.SHOCKED, 4.0, summon.shock_power)
	if summon.is_wraith:
		player.offense.add_status(hit, Status.Kind.MARKED, MarkRules.MARK_TIME, MarkRules.MARK_POWER)
	return hit


# --- Inside -----------------------------------------------------------------

func _make(unit: int, kind: int, place: Vector3) -> Summon:
	var summon: Summon = Summon.new()
	summon.unit = unit
	summon.kind = kind
	summon.type = get_type(kind)
	summon.source = &"arise" if unit < 0 else SOURCES[unit]
	place.y = horde.nav.height_at(place)
	summon.size = summon.type.body_scale
	summon.max_health = _get_full_health(summon)
	summon.health = summon.max_health
	summon.yaw = randf() * TAU
	summon.hurt_wait = randf() * 0.5
	summon.body.radius = summon.type.radius
	# The golden angle spreads summons evenly round the player, however
	# many there are.
	_next_angle = fmod(_next_angle + 2.39996, TAU)
	summon.home_angle = _next_angle
	summon.rise(place)
	summons.append(summon)
	_show_rising(summon)
	return summon


func _get_full_health(summon: Summon) -> float:
	var full: float = summon.type.max_health * player.stats.get_summon_health_multiplier()
	if summon.unit >= 0:
		full *= health_scales[summon.unit]
	return full


## Makes sure one more body fits.
func _make_room() -> bool:
	if player == null or horde == null:
		return false
	if summons.size() < MAX_BODIES:
		return true
	for summon in summons:
		# The Abomination and champions keep their place.
		if summon.is_passing() and summon.unit >= 0:
			_crumble(summon)
			return true
	return false


func _advance_state(summon: Summon, delta: float) -> void:
	summon.state_age += delta
	summon.flash_left = maxf(summon.flash_left - delta, 0.0)
	summon.size = move_toward(summon.size, summon.type.body_scale, delta * 1.6)
	if summon.is_passing():
		summon.life_left = maxf(summon.life_left - delta, 0.0)
	match summon.state:
		Summon.State.RISING:
			if summon.state_age >= Summon.RISE_TIME:
				summon.set_state(Summon.State.STANDING)
		Summon.State.SINKING:
			if summon.state_age >= Summon.SINK_TIME:
				if summon.next_place.is_finite():
					summon.rise(summon.next_place)
					_show_rising(summon)
					_combat.break_out(summon)
				else:
					summon.set_state(Summon.State.HIDDEN)
	_update_blocker(summon)


## Only a summon on its feet is solid.
func _update_blocker(summon: Summon) -> void:
	summon.body.position = summon.position
	var is_solid: bool = summon.is_up() and not summon.is_led and not summon.is_wraith
	if is_solid == summon.is_solid:
		return
	summon.is_solid = is_solid
	if is_solid:
		horde.blockers.list.append(summon.body)
	else:
		horde.blockers.list.erase(summon.body)
		# One that has just fallen still knows whom it held. See DeadWeight.
		if summon.is_alive():
			summon.body.touching.clear()


func _show_rising(summon: Summon) -> void:
	var size: float = summon.type.body_scale
	sprouts.hands(summon.position, 0.45 * size, 3 if size < 1.5 else 7, 0.2, 0.75 * sqrt(size))
	bones.dirt(summon.position, int(7.0 * size), 4.0 + size, 0.4 * size)
	NecroFx.rise(self, summon.position, size)
	Sfx.play(&"raise", -8.0)


## Takes out everyone who fell or whose time is up. Every hit on a summon
## is settled here, so nothing else has to look for the fallen.
func _settle_fallen() -> void:
	for summon in summons.duplicate():
		if not summon.is_alive():
			_fall(summon)
		elif summon.life_left <= 0.0:
			_crumble(summon)


func _fall(summon: Summon) -> void:
	for order in orders:
		if order.catches_fall(summon):
			return
	# A giant that topples breaks where it lands. See FallingTower.
	if summon.unit != Unit.COLOSSUS or summon.is_passing() or not has_rule(&"falling_tower"):
		_break_apart(summon)
	if summon.is_passing():
		dismiss(summon)
		return
	var grave: Grave = null
	if summon.unit >= 0:
		grave = graves.add(summon.position, summon.unit)
	fell.emit(summon, grave)
	dismiss(summon)


func _crumble(summon: Summon) -> void:
	_break_apart(summon)
	dismiss(summon)


func _break_apart(summon: Summon) -> void:
	if summon.state == Summon.State.HIDDEN:
		return
	var push: Vector3 = Vector3(randf_range(-1.5, 1.5), 3.5, randf_range(-1.5, 1.5))
	bones.burst(summon.position, int(_FALL_BONES * summon.size), push, summon.size)
	Sfx.play(&"kill", -10.0)


func _get_nearest(unit: Unit, origin: Vector3, count: int) -> Array[Summon]:
	var candidates: Array[Summon] = []
	for summon in summons:
		if summon.unit == unit and summon.is_up() and not summon.is_passing():
			candidates.append(summon)
	candidates.sort_custom(func(a: Summon, b: Summon) -> bool:
		return origin.distance_squared_to(a.position) < origin.distance_squared_to(b.position))
	return candidates.slice(0, count)


func _connect() -> void:
	player = PlayerController.find(self)
	horde = HordeSim.find(self)
	if player != null and horde != null:
		$Rites.start(self)
