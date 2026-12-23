class_name Souls
extends Node
## Souls, the resource of Necromancy and Soul. Every few kills give one,
## one more trickles in every few seconds, and every Marked enemy that
## dies gives one, a heavy one three. Those give at most four a second. A
## Marked boss gives one for each 2% of its health. Raising a summon again
## after it dies costs Souls. Soul abilities grow stronger with the Souls held
## and never spend them.
##
## With a Soul ability a Soul gained at the full count is not lost: it flies
## out as a loosed soul. See SoulFlights.
##
## All healing by Soul goes through heal_trace(), at most 1% of full health a
## second.
##
## `soul_takers` are asked first about every Marked enemy that dies:
## func(death: DeathInfo) -> bool. One that returns true keeps the soul. It
## can give it back later with hand_back().
##
## The trickle is what lets a wiped army come back. Without it, no army
## means no kills, and no kills means no Souls.
##
## Add as a child of Player, named "Souls". It expects siblings named
## "Abilities", "Health" and "Traits".
##
## Trait handled here:
##   soul_feast  a Marked enemy gives twice the Souls and health, and the
##               limit is eight a second
##
## Souls only build up once the player owns a Necromancy or Soul card.
## No other school uses them.

signal changed

const LOOSED: StringName = &"loosed_soul"
const _SOUL_RESERVE: int = 10
const _HEAVY_SOULS: int = 3
const _MOST_HEALING: float = 0.01

@export var capacity: int = 50
## Kills needed for one Soul.
@export var kills_per_soul: int = 4
## Seconds between the Souls that arrive without a kill. 0 turns it off.
@export var trickle_interval: float = 2.0
## The most Souls that Marked deaths give in a second, without and with Soul
## Feast.
@export var marked_per_second: int = 4
@export var feast_per_second: int = 8

## The Souls that raising the dead has cost so far, for the bot's report.
var spent_on_dead: int = 0

var current: int = 0
var soul_takers: Array[Callable] = []
## If set, called with the healing that found no room. See SoulReaverRule.
var over_full: Callable

var _kills: int = 0
var _trickle_wait: float = 0.0
var _marked_limit: PerSecond = PerSecond.new(4)
## Healing that is still allowed.
var _healing_left: float = 0.0

@onready var _loadout: AbilityLoadout = $"../Abilities"
@onready var _health: HealthComponent = $"../Health"
@onready var _traits: PlayerTraits = $"../Traits"
@onready var _player: PlayerController = get_parent() as PlayerController


func _ready() -> void:
	_connect.call_deferred()


func _physics_process(delta: float) -> void:
	var most: float = _health.max_health * _MOST_HEALING
	_healing_left = minf(_healing_left + most * delta, most)
	if trickle_interval <= 0.0 or not is_in_use():
		return
	_trickle_wait += delta
	if _trickle_wait >= trickle_interval:
		_trickle_wait = 0.0
		add(1)


## True once the player has any Necromancy or Soul card. The HUD hides
## the Soul count until then.
func is_in_use() -> bool:
	return _loadout.get_school_cards(Schools.School.NECROMANCY) > 0 or _loadout.get_school_cards(Schools.School.SOUL) > 0


func add(amount: int) -> void:
	var over: int = maxi(current + amount - capacity, 0)
	current = mini(current + amount, capacity)
	changed.emit()
	if over > 0 and owns_soul_ability():
		for n in mini(over, SoulFlights.MOST_LOOSE):
			SoulFlights.of(self).loose(_player.global_position, SoulRules.make_loosed(_player))


## True with an automatic ability of the Soul school.
func owns_soul_ability() -> bool:
	for ability in _loadout.get_abilities():
		if ability.definition.school == Schools.School.SOUL:
			return true
	return false


## Healing from any Soul power. What is over the limit is lost.
func heal_trace(amount: float) -> void:
	if _player.offense.double_share > 0.0:
		return
	var given: float = minf(amount, _healing_left)
	_healing_left -= given
	var over: float = given - (_health.max_health - _health.get_current_health())
	_health.heal(given)
	if over > 0.0 and over_full.is_valid():
		over_full.call(over)


## Pays `cost` Souls. Returns false, and takes nothing, if there are too few.
func spend(cost: int) -> bool:
	if current < cost:
		return false
	current -= cost
	changed.emit()
	return true


## Pays for raising the dead. Once the player owns a Soul card, this never
## takes the last ten Souls: Soul abilities need them.
func spend_on_dead(cost: int) -> bool:
	if cost > get_for_dead():
		return false
	spent_on_dead += cost
	return spend(cost)


## The Souls that raising the dead may take now.
func get_for_dead() -> int:
	if _loadout.get_school_cards(Schools.School.SOUL) > 0:
		return maxi(current - _SOUL_RESERVE, 0)
	return current


func _connect() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		horde.agent_killed.connect(_on_agent_killed)
		horde.status.marks.boss_drained.connect(_on_boss_drained)


func _on_boss_drained(enemy: BigEnemy, souls: int) -> void:
	if is_in_use():
		SoulFlights.of(self).bring(enemy.global_position)
		add(souls)


func _on_agent_killed(death: DeathInfo) -> void:
	if not is_in_use() or death.source == LOOSED:
		return
	if death.statuses & Status.flag(Status.Kind.MARKED) and not _is_taken(death):
		_take_marked(death)
	_kills += 1
	if _kills >= kills_per_soul:
		_kills = 0
		add(1)


func _is_taken(death: DeathInfo) -> bool:
	for taker in soul_takers:
		if taker.call(death):
			return true
	return false


## A taker gives back a soul that it kept, from `death.position`. The takers
## after it in the list are asked first, then the soul counts as usual.
func hand_back(death: DeathInfo, taker: Callable) -> void:
	for other in soul_takers.slice(soul_takers.find(taker) + 1):
		if other.call(death):
			return
	_take_marked(death)


func _take_marked(death: DeathInfo) -> void:
	var gain: int = 1
	if death.type != null and death.type.is_heavy:
		gain = _HEAVY_SOULS
	var health: float = death.mark_power
	_marked_limit.most = marked_per_second
	if _traits.has(&"soul_feast"):
		gain *= 2
		health *= 2.0
		_marked_limit.most = feast_per_second
	heal_trace(health)
	SoulFlights.of(self).bring(death.position)
	var given: int = 0
	while given < gain and _marked_limit.claim():
		given += 1
	if given > 0:
		add(given)
