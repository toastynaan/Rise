extends "res://tests/test_harness.gd"
## Tests for what a run adds to the player's movement: its limits, where it
## comes from, and that the next floor keeps it.
## Run with: tests/run_all.sh growth

const STRAIGHT: Vector3 = Vector3(39.0, 0.1, 38.0)
const KINDS: Array[PlayerStats.Bonus] = [PlayerStats.Bonus.RUN_SPEED, PlayerStats.Bonus.EXTRA_JUMPS, PlayerStats.Bonus.JUMP_HEIGHT, PlayerStats.Bonus.SLIDE_KEEPING]

var _feel: MovementFeel = MovementFeel.get_feel()
## Where the gift was among the cards of each shrine asked. -1 for none.
var _gift_places: Array[int] = []

@onready var _stats: PlayerStats
@onready var _walk: PlayerWalk
@onready var _jump: PlayerJump


func _run_tests() -> void:
	_stats = player.stats
	_walk = player.get_node("Walk")
	_jump = player.get_node("Jump")
	silence_abilities()
	remove_abilities()
	await clear_horde()
	_test_limits()
	_test_swift()
	await _test_shrine()
	_test_chest()
	_test_climb()
	await _test_slide_damage()


func _test_limits() -> void:
	section("Limits")
	_stats.add_points(PlayerStats.Attribute.AGILITY, 50)
	check("50 Agility runs at 9 m/s", is_equal_approx(_walk.run_speed, 9.0), "%.2f m/s" % _walk.run_speed)
	_set_all(10.0)
	check("running", is_equal_approx(_walk.run_speed, _feel.top_run_speed), "%.2f m/s" % _walk.run_speed)
	check("extra jumps", _jump.extra_jumps == _feel.most_extra_jumps, "%d" % _jump.extra_jumps)
	check("jump height", is_equal_approx(_jump.jump_height, _feel.jump_height * _feel.most_jump_height), "%.2f m" % _jump.jump_height)
	check("what a slide loses", is_equal_approx(player.slide.loss_share, _feel.least_slide_loss), "%.2f" % player.slide.loss_share)
	_stats.set_pace(&"test", 0.4)
	check("ice goes on top of the running limit", is_equal_approx(_walk.run_speed, _feel.top_run_speed + 0.4 * _feel.run_speed), "%.2f m/s" % _walk.run_speed)
	_stats.set_pace(&"test", 0.0)
	_set_all(0.0)
	_stats.add_points(PlayerStats.Attribute.AGILITY, -50)
	check("nothing is left without them", _is_plain())


func _test_swift() -> void:
	section("Swift")
	var swift: SimplePassive = PlayerPassives.POOL.find(&"swift")
	check("5.2% at level 1, 15% at level 50", is_equal_approx(swift.get_amount(1, false), 0.052) and is_equal_approx(swift.get_amount(50, false), 0.15))
	check("upgraded 23% at level 50", is_equal_approx(swift.get_amount(50, true), 0.23))


func _test_shrine() -> void:
	section("Shrines")
	await _ask_shrines(60)
	check("one of three is always a movement gift", not -1 in _gift_places)
	check("in any place", 0 in _gift_places and 1 in _gift_places and 2 in _gift_places)
	_set_all(10.0)
	await _ask_shrines(20)
	check("none once all are at their limit", _gift_places.count(-1) == 20)
	_stats.set_bonus(&"test", PlayerStats.Bonus.EXTRA_JUMPS, 0.0)
	level_up.picker = func(options: Array[ChoiceOption]) -> int: return _find_gift(options)
	player.rewards.offer_stat()
	await frames(2)
	check("the only one with room is offered, and works", _jump.extra_jumps == 1, "%d" % _jump.extra_jumps)
	_set_all(0.0)
	player.rewards.gifts.restore({})
	_stats.restore(PackedInt32Array([0, 0, 0, 0, 0, 0]), 0)


## Asks shrines and always takes a stat.
func _ask_shrines(times: int) -> void:
	_gift_places.clear()
	level_up.picker = _pick_stat
	for n in times:
		player.rewards.offer_stat()
	await frames(2)


func _pick_stat(options: Array[ChoiceOption]) -> int:
	var place: int = _find_gift(options)
	_gift_places.append(place)
	if options.size() != 3 or options.filter(_is_gift).size() > 1:
		_gift_places.append(-1)
	if place == 0:
		return 1
	return 0


func _find_gift(options: Array[ChoiceOption]) -> int:
	return options.find_custom(_is_gift)


func _is_gift(option: ChoiceOption) -> bool:
	return option.tag != "SHRINE"


func _test_chest() -> void:
	section("Chests")
	_set_all(10.0)
	var is_useful: bool = true
	for n in 200:
		for trophy in player.trophies.deal(3):
			is_useful = is_useful and (trophy.power != null or not trophy.bonus in KINDS)
	check("no trophy that would give nothing", is_useful)
	_set_all(0.0)


func _test_climb() -> void:
	section("The next floor")
	player.experience.level = 50
	player.passives.take(&"swift")
	for kind in KINDS:
		player.rewards.gifts.take(kind)
	for id: StringName in [&"weathercock", &"goat_hoof", &"goat_hoof", &"grease_tin", &"crow_feather"]:
		player.trophies.take(id)
	var before: Array[float] = _get_movement()
	var saved: Dictionary = PlayerSnapshot.save(player)
	_clear()
	check("cleared, it is gone", _is_plain())
	PlayerSnapshot.restore(player, saved)
	check("it comes along, once", _is_same(_get_movement(), before), "%s" % [before])
	check("two extra jumps, 1.4 times the height", _jump.extra_jumps == 2 and is_equal_approx(_jump.jump_height, _feel.jump_height * 1.4))
	_clear()


func _test_slide_damage() -> void:
	section("Slide damage")
	var bash: SlideBash = player.tech.get_node("Bash")
	player.experience.level = 1
	var at_first: float = bash._make_hit(15.0).damage
	player.experience.level = 95
	var later: float = bash._make_hit(15.0).damage
	check("it grows with the level", later > at_first * 5.0, "%.0f and %.0f" % [at_first, later])
	_stats.add_points(PlayerStats.Attribute.MIGHT, 100)
	var hit: HitInfo = bash._make_hit(15.0)
	check("and with Might", is_equal_approx(hit.damage, later * 2.0))
	check("but sets off nothing", hit.is_secondary and hit.source == &"slide")

	player.trophies.take(&"snowball")
	player.trophies.take(&"snowball")
	await place(STRAIGHT)
	player.slide.press()
	for n in 120:
		player.slide.carry(Vector3.FORWARD * 15.0)
		await physics_frame
	check("two Snowballs hit 60% harder after two seconds, and wider", absf(bash.snowball - 0.6) < 0.03 and bash.get_reach() > 1.5, "%.2f, %.2f m" % [bash.snowball, bash.get_reach()])
	player.slide.release()
	await frames(90)
	check("until the slide is over", bash.snowball == 0.0)
	_clear()


## Sets one bonus of every kind of movement.
func _set_all(amount: float) -> void:
	for kind in KINDS:
		_stats.set_bonus(&"test", kind, amount)


func _clear() -> void:
	player.trophies.clear()
	player.passives.clear()
	player.rewards.gifts.restore({})
	_stats.restore(PackedInt32Array([0, 0, 0, 0, 0, 0]), 0)
	player.experience.level = 1


func _get_movement() -> Array[float]:
	return [_walk.run_speed, _jump.jump_height, float(_jump.extra_jumps), player.slide.loss_share]


func _is_plain() -> bool:
	return _is_same(_get_movement(), [_feel.run_speed, _feel.jump_height, 0.0, 1.0])


func _is_same(one: Array[float], other: Array[float]) -> bool:
	for n in one.size():
		if not is_equal_approx(one[n], other[n]):
			return false
	return true
