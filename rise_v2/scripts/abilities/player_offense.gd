class_name PlayerOffense
extends Node
## Turns an ability's base numbers into a finished hit, with every bonus
## the player has.
##
## Add as a child of Player, named "Offense". It expects siblings named
## "Stats" and "Traits".
##
## Every ability calls make_hit() and never applies bonuses itself, so a
## new bonus only has to be added here.
##
## Traits handled here:
##   execute    cuts kill normal enemies left under a quarter of their health
##   whetstone  every fifth cut deals double damage
##   momentum   running without stopping adds knockback, up to a cap

const _EXECUTE_SHARE: float = 0.25
const _WHETSTONE_EVERY: int = 5
const _MOMENTUM_PER_SECOND: float = 0.1
const _MOMENTUM_CAP: float = 0.5
## The player counts as running above this speed, in m/s.
const _RUNNING_SPEED: float = 5.0

var _cut_count: int = 0
var _run_time: float = 0.0

@onready var _stats: PlayerStats = $"../Stats"
@onready var _traits: PlayerTraits = $"../Traits"
@onready var _player: PlayerController = get_parent() as PlayerController


func _physics_process(delta: float) -> void:
	if _player.get_horizontal_speed() >= _RUNNING_SPEED:
		_run_time += delta
	else:
		_run_time = 0.0


## Builds a hit. `damage` and `force` are the ability's own base numbers.
func make_hit(kind: HitInfo.Kind, damage: float, force: float) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.kind = kind
	hit.damage = damage * _stats.get_damage_multiplier()
	hit.force = force * _stats.get_knockback_multiplier() * (1.0 + get_momentum_bonus())
	if kind == HitInfo.Kind.CUT:
		_finish_cut(hit)
	else:
		hit.lift = 0.5
	return hit


## Extra knockback from the Momentum passive, as a share. 0.5 is +50%.
func get_momentum_bonus() -> float:
	if not _traits.has(&"momentum"):
		return 0.0
	return minf(_run_time * _MOMENTUM_PER_SECOND, _MOMENTUM_CAP)


func _finish_cut(hit: HitInfo) -> void:
	hit.lift = 0.2
	hit.cut_height = SliceRules.random_cut_height()
	hit.cut_diagonal = randf() < 0.3
	if _traits.has(&"execute"):
		hit.execute_below = _EXECUTE_SHARE
	if _traits.has(&"whetstone"):
		_cut_count += 1
		if _cut_count % _WHETSTONE_EVERY == 0:
			hit.damage *= 2.0
