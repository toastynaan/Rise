class_name NamedDead
extends Node
## One of the dead who has a name. An Epic form of a move brings him, and he stays for
## as long as the move has that form:
##
##   corvane.gd   the knight       Raise Warrior
##   urgan.gd     the barbarian    Grave Hands
##   vesk.gd      the rogue        Raise Rogue
##   ossian.gd    the mage         Death Bolt
##
## The ability asks for him in _on_upgraded():
##   NamedDead.keep(self, "corvane", Corvane)
##
## He walks and strikes like any summon. What he can do is in resources/summons/. This
## script lets him climb out, brings him back some seconds after he fell, for free, and
## uses his own skill every so often. He grows with the damage of his move.
##
## To make another one: a body (art_source/necromancy/named.py), an entry in
## RaisedBodies, SummonLooks and ArmySim.Kind with its SummonType, and a script like the
## four above.

## Seconds until he is back after he fell.
const RETURN_TIME: float = 12.0
const _FIRST_WAIT: float = 0.4
const _FIRST_SKILL: float = 1.5
## Seconds until he looks again when there was nobody to use his skill on.
const _NOT_NOW: float = 0.3
## The blow of a skill is in the middle of its movement, as in every strike.
const _BLOW: float = 0.5

## Set by the four scripts.
var kind: ArmySim.Kind
var title: String = ""
## Seconds between two skills.
var skill_every: float = 6.0

var ability: Ability
var army: ArmySim
## Null while he is down.
var summon: Summon

var _rise_wait: float = _FIRST_WAIT
var _skill_wait: float = _FIRST_SKILL
## How long the movement of his skill lasts, and how far it is. -1 for none.
var _skill_time: float = 1.0
var _skill_age: float = -1.0
var _is_known: bool = false


## Gives `owner_ability` its named one while `switch` is on, and takes him away after.
static func keep(owner_ability: Ability, switch: String, script: GDScript) -> void:
	for child in owner_ability.get_children():
		if child is NamedDead and not child.is_queued_for_deletion():
			if not owner_ability.is_on(switch):
				child.queue_free()
			return
	if owner_ability.is_on(switch):
		var named: NamedDead = script.new()
		named.ability = owner_ability
		owner_ability.add_child(named)


func _physics_process(delta: float) -> void:
	if not _find_army():
		return
	if summon != null and summon not in army.summons:
		summon = null
		_skill_age = -1.0
		_rise_wait = RETURN_TIME
	if summon == null:
		_rise_wait -= delta
		if _rise_wait <= 0.0:
			_rise()
		return
	summon.damage_scale = _get_power()
	_step(delta)
	if _skill_age >= 0.0:
		_carry_on(delta)
		return
	_skill_wait -= delta * ability.player.stats.get_cooldown_rate()
	if _skill_wait <= 0.0 and summon.is_up() and not summon.is_led and summon.strike_age < 0.0:
		_skill_wait = skill_every if _begin_skill() else _NOT_NOW


## He goes when the ability does.
func _exit_tree() -> void:
	if not is_instance_valid(army) or not army.is_inside_tree():
		return
	army.struck.disconnect(_on_struck)
	# The army lets him crumble in its next tick.
	if summon != null:
		summon.is_led = false
		summon.life_left = 0.0


# --- What each of them does -----------------------------------------------------

## Override: starts his skill. Returns false when there is nobody to use it on.
func _begin_skill() -> bool:
	return false


## Override: the moment the blow of a skill lands. See _raise_arms().
func _on_skill_blow() -> void:
	pass


## Override: one of his plain strikes has landed.
func _on_blow() -> void:
	pass


## Override: called every tick while he stands.
func _step(_delta: float) -> void:
	pass


# --- For the four ---------------------------------------------------------------

## Plays one slow strike over `seconds`. He stands still, and _on_skill_blow() is called
## in the middle of it.
func _raise_arms(seconds: float) -> void:
	_skill_time = seconds
	_skill_age = 0.0
	summon.is_led = true


## The flat way from him to a place. Ahead when he stands on it.
func get_way_to(place: Vector3) -> Vector3:
	var way: Vector3 = (place - summon.position).slide(Vector3.UP)
	if way.length_squared() < 0.01:
		return summon.get_forward()
	return way.normalized()


func make_hit(kind_of_hit: HitInfo.Kind, damage: float, force: float) -> HitInfo:
	var hit: HitInfo = army.make_hit(summon, damage)
	hit.kind = kind_of_hit
	hit.force = force
	if kind_of_hit == HitInfo.Kind.CUT:
		hit.cut_height = SliceRules.random_cut_height()
	return hit


# --- Inside ---------------------------------------------------------------------

func _carry_on(delta: float) -> void:
	var before: float = _skill_age / _skill_time
	_skill_age += delta
	var share: float = _skill_age / _skill_time
	summon.arms = clampf(share, 0.01, 0.99)
	if before < _BLOW and share >= _BLOW:
		_on_skill_blow()
	if share >= 1.0:
		_skill_age = -1.0
		summon.arms = 0.0
		summon.is_led = false


## How much harder he hits than at the start, from the upgrades of his move.
func _get_power() -> float:
	return ability.value("damage", 1.0) / maxf(ability.definition.base_values.get("damage", 1.0), 0.001)


func _rise() -> void:
	_rise_wait = _NOT_NOW
	summon = army.raise_named(kind, army.recruiter.pick_spot(), ability.definition.id)
	if summon == null:
		return
	_skill_wait = _FIRST_SKILL
	NecroFx.burst(army, summon.position, 1.6)
	Sfx.play(&"grave_burst", -4.0)
	if not _is_known:
		_is_known = true
		GameEvents.announced.emit(title)


func _on_struck(striker: Summon) -> void:
	if striker == summon:
		_on_blow()


## False while there is no army to stand in, such as between two floors.
func _find_army() -> bool:
	if not is_instance_valid(army):
		summon = null
		army = ArmySim.find(self)
		if army != null:
			army.struck.connect(_on_struck)
	return army != null and army.player != null and army.horde != null and army.horde.is_running()
