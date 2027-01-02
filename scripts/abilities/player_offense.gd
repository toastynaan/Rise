class_name PlayerOffense
extends Node
## Turns an ability's base numbers into a finished hit, with every bonus
## the player has.
##
## Add as a child of Player, named "Offense". It expects siblings named
## "Stats" and "Traits".
##
## Every ability calls make_hit(), or make_lasting_hit() for damage that keeps
## coming, and never applies bonuses itself. So a new bonus only has to be
## added here. A `grade` says how much of the bonus the ability gets. 1 is
## all of it. See AbilityGrades.
##
## Traits handled here:
##   clean_cut  cuts kill any crawling enemy they touch
##   whetstone  every fifth cut lands twice
##   momentum   running without stopping adds knockback, up to a cap

## A Blade ability swung. `direction` is flat. Sent a few times a second at
## most, however many blades are cutting.
signal blade_cut(direction: Vector3)

const _WHETSTONE_EVERY: int = 5
## The shortest gap between two blade_cut signals, in seconds.
const _CUT_SIGNAL_GAP: float = 0.3
const _MOMENTUM_PER_SECOND: float = 0.1
const _MOMENTUM_CAP: float = 0.5
## The player counts as running above this speed, in m/s.
const _RUNNING_SPEED: float = 5.0

## How much longer every Blade ability cuts. Set by DeathWarrantRule.
var cut_length: float = 1.0
## True while every cut also lands from the other side. Set by the
## Bladedancer's Untouched.
var cuts_strike_back: bool = false
## The ability that made the last blade_cut. Null for a skill.
var last_cutter: Ability
## What the damage of a school is multiplied by. Schools that are not in it stay
## as they are. Set by Heroes for the chosen character.
var school_scales: Dictionary[int, float] = {}

## Two Places at Once: the next ability of a school other than Lightning
## also fires from here, until this tick. Set by two_places_at_once.gd.
var second_place: Vector3 = Vector3.INF
var second_place_until: int = 0

## Called with an Ability each time it has fired, so that a Twinsoul's doubles
## can fire their own copy. While one acts, `double_share` is its strength and
## every hit made is weaker and a side effect. 0 otherwise. See SoulDoubles.
var after_fire: Array[Callable] = []
var double_share: float = 0.0

## What every hit's damage is multiplied by. Set by Bloodied.
var damage_scale: float = 1.0
## What the time of every state is multiplied by. Set by Lingering.
var state_time_scale: float = 1.0
## Every how many abilities one goes off twice. 0 for never. Set by Double
## Cast.
var double_cast_every: int = 0

var _cast_count: int = 0
var _cut_count: int = 0
var _cut_signal_wait: float = 0.0
var _run_time: float = 0.0

@onready var _stats: PlayerStats = $"../Stats"
@onready var _traits: PlayerTraits = $"../Traits"
@onready var _player: PlayerController = get_parent() as PlayerController


func _physics_process(delta: float) -> void:
	_cut_signal_wait -= delta
	if _player.get_horizontal_speed() >= _RUNNING_SPEED:
		_run_time += delta
	else:
		_run_time = 0.0


## Builds a hit. `damage` and `force` are the ability's own base numbers.
## `lasting_grade` is for the wounds it opens.
func make_hit(kind: HitInfo.Kind, damage: float, force: float, school: int = Schools.School.BLADE, grade: float = 1.0, lasting_grade: float = 1.0) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.damage = damage * _stats.get_hit_multiplier(grade) * damage_scale
	hit.wound_damage = damage * _stats.get_over_time_multiplier(lasting_grade) * damage_scale
	_finish(hit, kind, force, school)
	return hit


## The same for damage that keeps coming: a pool, a trail, a storm, a well.
func make_lasting_hit(kind: HitInfo.Kind, damage: float, force: float, school: int = Schools.School.BLADE, grade: float = 1.0) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.damage = damage * _stats.get_over_time_multiplier(grade) * damage_scale
	hit.wound_damage = hit.damage
	_finish(hit, kind, force, school)
	return hit


## Everything about a hit besides its damage.
func _finish(hit: HitInfo, kind: HitInfo.Kind, force: float, school: int) -> void:
	hit.kind = kind
	hit.school = school
	hit.damage *= school_scales.get(school, 1.0)
	hit.wound_damage *= school_scales.get(school, 1.0)
	if school == Schools.School.BLOOD:
		hit.wounds = 1
	hit.force = force * _stats.get_knockback_multiplier() * (1.0 + get_momentum_bonus())
	if kind == HitInfo.Kind.CUT:
		_finish_cut(hit)
	else:
		hit.lift = 0.5
	if double_share > 0.0:
		hit.damage *= double_share
		hit.wound_damage *= double_share
		hit.is_secondary = true
		hit.is_double = true


## Puts a status on a finished hit, with the player's bonuses. `time`
## and `power` are the ability's own numbers. See Status.
func add_status(hit: HitInfo, kind: Status.Kind, time: float, power: float, grade: float = 1.0) -> void:
	if kind == Status.Kind.NONE:
		return
	hit.status = kind
	hit.status_time = time * _stats.get_duration_multiplier() * state_time_scale
	hit.status_power = power
	if Status.scales_with_damage(kind):
		hit.status_power *= _stats.get_over_time_multiplier(grade)
		if double_share > 0.0:
			hit.status_power *= double_share
	else:
		hit.status_time *= _stats.get_state_time_multiplier(grade)


## A Blade ability calls this when it swings, with itself as `cutter`. See
## blade_cut.
func report_cut(direction: Vector3, cutter: Ability = null) -> void:
	if _cut_signal_wait > 0.0 or double_share > 0.0:
		return
	_cut_signal_wait = _CUT_SIGNAL_GAP
	last_cutter = cutter
	blade_cut.emit(direction)


## Where an ability of `school` fires a second time, once. INF for nowhere.
func claim_second_place(school: int) -> Vector3:
	if school == Schools.School.LIGHTNING or Engine.get_physics_frames() > second_place_until:
		return Vector3.INF
	var place: Vector3 = second_place
	second_place = Vector3.INF
	return place


## Extra knockback from the Momentum passive, as a share. 0.5 is +50%.
func get_momentum_bonus() -> float:
	if not _traits.has(&"momentum"):
		return 0.0
	return minf(_run_time * _MOMENTUM_PER_SECOND, _MOMENTUM_CAP)


## Ability asks this when it has fired. True if it should fire again at once.
func claim_double_cast() -> bool:
	if double_cast_every <= 0:
		return false
	_cast_count += 1
	return _cast_count % double_cast_every == 0


## Ability calls this when it has fired.
func report_fired(ability: Ability) -> void:
	for listener in after_fire:
		listener.call(ability)


func _finish_cut(hit: HitInfo) -> void:
	hit.lift = 0.2
	hit.cut_height = SliceRules.random_cut_height()
	hit.cut_diagonal = randf() < 0.3
	hit.kills_felled = _traits.has(&"clean_cut")
	hit.strikes_back = cuts_strike_back
	if _traits.has(&"whetstone"):
		_cut_count += 1
		if _cut_count % _WHETSTONE_EVERY == 0:
			hit.strikes_twice = true
