class_name PlayerBlood
extends Node
## The player's own blood: what Blood heals, and what it costs.
##
## Add as a child of Player, named "Blood". It expects siblings named
## "Health" and "Traits".
##
##   player.blood.heal(3.0)       flows in, only so fast. See get_most_per_second()
##   player.blood.pay(4.0)        returns the strength to fire at
##   player.blood.give_back(4.0)  returns paid health, outside the limit
##
## Blood never takes the player below 30% health. A price that would is not
## paid, and the ability fires at half strength. A Twinsoul's double neither
## heals the player nor costs them anything.
##
## Traits handled here:
##   red_shell    healing above full health becomes a shell. With an Aegis
##                barrier it fills that instead: there is only one barrier
##   blood_price  after a payment the next ability of another school fires
##                twice. Ability asks claim_echo().
##
## The Soul Reaver Fusion sets `over_full` and `pay_instead`. See
## SoulReaverRule.

## The player paid. The amount is 0 when it was free.
signal paid(amount: float)

const FLOOR: float = 0.3
const UNPAID_STRENGTH: float = 0.5
## The most that flows in each second: this much, and this share of full
## health. So it carries a weak body, and no longer outweighs every wound of
## a strong one.
const _HEAL_PER_SECOND: float = 3.0
const _HEAL_SHARE_PER_SECOND: float = 0.01
## Healing that waits its turn, in seconds of flow. The rest is lost.
const _WAITING_SECONDS: float = 4.0
const _SHELL_SHARE: float = 0.3

## True while Blood abilities cost nothing. Set by Cornered.
var is_free: bool = false
## If set, called with the healing that found no room.
var over_full: Callable
## If set, asked when the player cannot spare the health for a price. Returns
## true if it paid instead.
var pay_instead: Callable

var _healing: float = 0.0
## How many abilities of other schools still fire twice.
var _echoes: int = 0

@onready var _health: HealthComponent = $"../Health"
@onready var _traits: PlayerTraits = $"../Traits"
@onready var _offense: PlayerOffense = $"../Offense"


func _physics_process(delta: float) -> void:
	if _healing <= 0.0:
		return
	var flow: float = minf(_healing, get_most_per_second() * delta)
	_healing -= flow
	var room: float = _health.max_health - _health.get_current_health()
	_health.heal(minf(flow, room))
	if flow > room and _traits.has(&"red_shell") and AegisBarrier.fill(self, flow - room):
		pass
	elif flow > room and _traits.has(&"red_shell"):
		_health.shell = minf(_health.shell + flow - room, _health.max_health * _SHELL_SHARE)
	if flow > room and over_full.is_valid():
		over_full.call(flow - room)


## The most health that Blood gives back in a second.
func get_most_per_second() -> float:
	return _HEAL_PER_SECOND + _health.max_health * _HEAL_SHARE_PER_SECOND


## Healing from any Blood power.
func heal(amount: float) -> void:
	if _offense.double_share > 0.0:
		return
	_healing = minf(_healing + amount, get_most_per_second() * _WAITING_SECONDS)


## Heals by a share of full health.
func heal_share(share: float) -> void:
	heal(_health.max_health * share)


func give_back(amount: float) -> void:
	_health.heal(amount)


## Takes health for an ability. Returns the strength it fires at: 1 when
## paid, half when the player cannot spare the health.
func pay(amount: float) -> float:
	if _offense.double_share > 0.0:
		return 1.0
	if is_free:
		_on_paid(0.0)
		return 1.0
	if _health.get_current_health() - amount < _health.max_health * FLOOR:
		if pay_instead.is_valid() and pay_instead.call(amount):
			_on_paid(0.0)
			return 1.0
		return UNPAID_STRENGTH
	_health.spend(amount)
	_on_paid(amount)
	return 1.0


## True once after a payment, for an ability of another school.
func claim_echo(school: int) -> bool:
	if _echoes <= 0 or school == Schools.School.BLOOD:
		return false
	_echoes -= 1
	return true


func _on_paid(amount: float) -> void:
	if _traits.has(&"blood_price"):
		_echoes = int(PlayerPassives.UPGRADES.grade(_traits, &"blood_price", 1, 2))
	paid.emit(amount)
