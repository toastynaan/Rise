class_name Souls
extends Node
## The Necromancy resource. Every few kills give one Soul, and one more
## trickles in every few seconds. Raising a summon again after it dies
## costs Souls.
##
## The trickle is what lets a wiped army come back. Without it, no army
## means no kills, and no kills means no Souls.
##
## Add as a child of Player, named "Souls". It expects a sibling named
## "Abilities".
##
## Souls only build up once the player owns a Necromancy card. No other
## school uses them.

signal changed

@export var capacity: int = 50
## Kills needed for one Soul.
@export var kills_per_soul: int = 4
## Seconds between the Souls that arrive without a kill. 0 turns it off.
@export var trickle_interval: float = 2.0

var current: int = 0

var _kills: int = 0
var _trickle_wait: float = 0.0

@onready var _loadout: AbilityLoadout = $"../Abilities"


func _ready() -> void:
	_connect.call_deferred()


func _physics_process(delta: float) -> void:
	if trickle_interval <= 0.0 or not is_in_use():
		return
	_trickle_wait += delta
	if _trickle_wait >= trickle_interval:
		_trickle_wait = 0.0
		add(1)


## True once the player has any Necromancy card. The HUD hides the Soul
## count until then.
func is_in_use() -> bool:
	return _loadout.get_school_cards(Schools.School.NECROMANCY) > 0


func add(amount: int) -> void:
	current = mini(current + amount, capacity)
	changed.emit()


## Pays `cost` Souls. Returns false, and takes nothing, if there are too few.
func spend(cost: int) -> bool:
	if current < cost:
		return false
	current -= cost
	changed.emit()
	return true


func _connect() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		horde.agent_killed.connect(_on_agent_killed)


func _on_agent_killed(_death: DeathInfo) -> void:
	if not is_in_use():
		return
	_kills += 1
	if _kills >= kills_per_soul:
		_kills = 0
		add(1)
