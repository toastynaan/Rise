class_name StatusTraits
extends Node
## Passes the player's status passives on to the swarm's status rules.
##
## Add as a child of Player, named "StatusTraits". It expects siblings
## named "Traits" and "Stats".
##
## Traits handled here:
##   wildfire         the fire of a burning body jumps to more enemies and
##                    keeps more of its strength
##   shatter          a Frozen enemy that dies bursts, and so does
##                    Brittle ice that breaks
##   conductor        a shock arc strikes two enemies
##   unravel          Corrupted enemies take more damage still
##   pressure_points  the burst of a Ruptured body Ruptures two enemies
##
## The rules themselves are in StatusRules and HordeStatus.

@export var wildfire_count: int = 4
@export var wildfire_keep: float = 0.85
## Damage of a shattering body, before the player's damage bonus.
@export var shatter_damage: float = 14.0
## The same three with the passive upgraded.
@export var better_wildfire_count: int = 6
@export var better_wildfire_keep: float = 0.95
@export var better_shatter_damage: float = 25.0
@export var conductor_targets: int = 2
@export var unravel_bonus: float = 0.15
@export var pressure_point_targets: int = 2

@onready var _traits: PlayerTraits = $"../Traits"
@onready var _stats: PlayerStats = $"../Stats"


func _ready() -> void:
	_traits.changed.connect(_apply_later)
	_stats.changed.connect(_apply_later)
	_apply_later()


## The swarm may not be ready when a trait arrives, so wait for the end
## of the frame.
func _apply_later() -> void:
	_apply.call_deferred()


func _apply() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or horde.status == null:
		return
	var rules: StatusRules = horde.status.rules
	rules.reset()
	if _traits.has(&"wildfire"):
		rules.spread_count = int(PlayerPassives.UPGRADES.grade(_traits, &"wildfire", wildfire_count, better_wildfire_count))
		rules.spread_keep = PlayerPassives.UPGRADES.grade(_traits, &"wildfire", wildfire_keep, better_wildfire_keep)
	if _traits.has(&"shatter"):
		rules.shatter_damage = PlayerPassives.UPGRADES.grade(_traits, &"shatter", shatter_damage, better_shatter_damage) * _stats.get_damage_multiplier(Schools.School.FROST)
	if _traits.has(&"conductor"):
		rules.arc_targets = conductor_targets
	if _traits.has(&"unravel"):
		rules.corrupt_bonus = unravel_bonus
	if _traits.has(&"pressure_points"):
		rules.rupture_targets = pressure_point_targets
