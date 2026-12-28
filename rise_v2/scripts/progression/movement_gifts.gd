class_name MovementGifts
extends RefCounted
## The movement gifts of the shrines: an extra jump, higher jumps, faster
## running and longer slides. The player keeps them for the run.
##
## Owned by PlaceRewards, which puts one of them among the choices of every
## shrine. Each is a bonus of PlayerStats. A gift that would give nothing,
## because its limit is reached, is not offered. The limits are in
## MovementFeel, group "Growth".

const _AMOUNTS: Dictionary = {
	PlayerStats.Bonus.EXTRA_JUMPS: 1.0,
	PlayerStats.Bonus.JUMP_HEIGHT: 0.2,
	PlayerStats.Bonus.RUN_SPEED: 0.08,
	PlayerStats.Bonus.SLIDE_KEEPING: 0.2,
}

## PlayerStats.Bonus to how many of that gift the player has.
var _counts: Dictionary = {}
var _stats: PlayerStats
var _feel: MovementFeel = MovementFeel.get_feel()


func _init(stats: PlayerStats) -> void:
	_stats = stats


## The gifts that still give something, as kinds of PlayerStats.Bonus.
func get_open() -> Array:
	return _AMOUNTS.keys().filter(func(kind: PlayerStats.Bonus) -> bool: return not _stats.is_at_limit(kind))


func take(kind: PlayerStats.Bonus) -> void:
	_set_count(kind, _counts.get(kind, 0) + 1)


func get_counts() -> Dictionary:
	return _counts


## Puts back the gifts carried over from the floor before, in place of those
## the player has now.
func restore(counts: Dictionary) -> void:
	for kind: PlayerStats.Bonus in _AMOUNTS:
		_set_count(kind, counts.get(kind, 0))


func make_card(kind: PlayerStats.Bonus) -> ChoiceOption:
	var option: ChoiceOption = ChoiceOption.new()
	option.payload = kind
	option.tag = "SHRINE · MOVEMENT"
	option.color = UiKit.COLD
	option.frame = UiKit.COLD.darkened(0.3)
	var percent: int = roundi(_AMOUNTS[kind] * 100.0)
	match kind:
		PlayerStats.Bonus.EXTRA_JUMPS:
			option.title = "+1 Jump"
			option.body = "Jump again in the air.\nAt most %d extra jumps." % _feel.most_extra_jumps
		PlayerStats.Bonus.JUMP_HEIGHT:
			option.title = "+%d%% Jump Height" % percent
			option.body = "Jumps go higher, and so farther.\nAt most %d%% higher." % roundi((_feel.most_jump_height - 1.0) * 100.0)
		PlayerStats.Bonus.RUN_SPEED:
			option.title = "+%d%% Run Speed" % percent
			option.body = "You run faster.\nAt most %.0f m/s. The normal speed is %.1f." % [_feel.top_run_speed, _feel.run_speed]
		PlayerStats.Bonus.SLIDE_KEEPING:
			option.title = "Longer Slides"
			option.body = "Slides lose %d%% less speed.\nAt most %d%% less." % [percent, roundi((1.0 - _feel.least_slide_loss) * 100.0)]
	return option


func _set_count(kind: PlayerStats.Bonus, count: int) -> void:
	_counts[kind] = count
	if count == 0:
		_counts.erase(kind)
	_stats.set_bonus(&"shrine", kind, _AMOUNTS[kind] * count)
