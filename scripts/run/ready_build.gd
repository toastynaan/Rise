class_name ReadyBuild
extends RefCounted
## Gives a player who starts on a deep floor the levels they would have by
## then, with random cards. For looking at a floor without playing the ones
## above it. A real run never uses it. See Ascent.travel().

## The level at the start of each floor.
const LEVELS: Array[int] = [1, 45, 80, 115, 150, 190]


static func give(player: PlayerController, depth: int) -> void:
	var flow: LevelUpFlow = player.level_up
	var old: Callable = flow.picker
	flow.picker = func(options: Array[ChoiceOption]) -> int: return randi_range(0, options.size() - 1)
	await flow.offer_first_ability()
	var goal: int = LEVELS[clampi(depth, 1, LEVELS.size()) - 1]
	var tree: SceneTree = player.get_tree()
	while player.experience.level < goal:
		player.experience.add(maxi(player.experience.get_needed_xp(), 1))
		await tree.process_frame
	# The last cards are dealt in the frames after the last level.
	for n in 20:
		await tree.process_frame
	for point in player.stats.free_points:
		player.stats.spend_free_point(point % PlayerStats.NAMES.size() as PlayerStats.Attribute)
	flow.picker = old
	player.health.heal(player.health.max_health)
