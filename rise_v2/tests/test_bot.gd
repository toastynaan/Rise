extends "res://tests/test_harness.gd"
## The balance bot. Not a test: it plays whole raids by itself and prints
## how the run went, minute by minute. Use it to tune pacing numbers
## without playing ten minutes by hand.
##
## Run with: tests/run_bot.sh [build] [minutes] [first ability id] [style] [floors]
## With more than one floor it plays each floor's whole clock, then climbs
## with its build, the way a player does through the exit seal.
## Builds: one school (blade, force, necro, fire, frost, lightning,
## void, soul) or two (mixed, warlord, deathblade, firefrost,
## stormblade, voidforce, soulnecro). The list is in tests/bot_picks.gd.
## Styles: kite (the default) runs away from crowds the way a person
## does. See tests/bot_kite.gd. lap runs laps of the central hall and
## never dodges.
##
## The bot picks the card worth most to the build it was asked for, and
## spends its free points. See tests/bot_picks.gd. In the forest it walks from
## place to place (tests/bot_route.gd). On a stone floor it runs laps and
## opens no chests. When
## its health runs out it is healed to full and a "down" is counted, so
## the run always reaches the end of the clock. A down is a death. It
## does not fight the Warden.

const LAP: Array[Vector3] = [Vector3(-11.5, 0.0, -9.0), Vector3(11.5, 0.0, -9.0), Vector3(11.5, 0.0, 11.5), Vector3(-11.5, 0.0, 11.5)]
const ROOM_MIDDLE: Vector3 = Vector3(0.0, 0.0, 1.0)
const BOT_PICKUP_RADIUS: float = 6.0
const BotKite: GDScript = preload("res://tests/bot_kite.gd")
const BotPicks: GDScript = preload("res://tests/bot_picks.gd")
const BotRoute: GDScript = preload("res://tests/bot_route.gd")
## Seconds between two looks at where to run.
const _STEER_INTERVAL: float = 0.15
const _CROWD_RADIUS: float = 4.0

var run: RunDirector
var _build: String = "mixed"
var _kite: RefCounted
## Only on a floor with a WorldMap.
var _route: RefCounted
var _picks: RefCounted
var _steer_left: float = 0.0
## Enemies close to the bot, added up over the minute, and the ticks counted.
var _crowd_total: int = 0
var _crowd_ticks: int = 0
var _warden_reported: bool = false
var _waypoint: int = 0
var _is_running: bool = false
var _downs: int = 0
## How long the swarm has been nearly empty.
var _quiet_time: float = 0.0
var _is_broken: bool = false
var _last_good: String = ""
## The down count when the current floor began.
var _floor_downs: int = 0
var _damage_taken: float = 0.0
var _skill_timer: float = 0.0
var _peak_alive: int = 0
## How far the bot travelled this minute. A small number means it is stuck.
var _moved: float = 0.0
var _stuck_time: float = 0.0
var _detour_left: float = 0.0
var _first_ability: StringName = &""
## The damage total when the current floor began.
var _floor_damage: float = 0.0
var _use_kite: bool = true


var _landed: Array[int] = [0, 0, 0, 0]
var _hardest: float = 0.0
var _breaks: int = 0


func _get_scene_path() -> String:
	return Ascent.FLOORS[Ascent.depth - 1]


## Says so once when the swarm cannot reach the bot any more.
func _watch_swarm(delta: float) -> void:
	if horde.get_count() * 4 > spawner.target_count or spawner.target_count < 20:
		_quiet_time = 0.0
		return
	_quiet_time += delta
	if _quiet_time < 8.0 or _quiet_time - delta >= 8.0:
		return
	var cell: int = horde.nav.cell_at(player.global_position)
	var reached: int = 0
	for steps in horde._flow.distances:
		if steps != FlowField.UNREACHED:
			reached += 1
	info("QUIET at %s left: bot at %s, floor %.1f, cell open %d, on floor %s, path map covers %d cells, wanted %d built %d" % [
		UiKit.clock_text(run.time_left), player.global_position, horde.nav.height_at(player.global_position), horde.nav.walkable[cell],
		player.is_on_floor(), reached, horde._flow._wanted_target, horde._flow._built_target])


## Says so once when a position is no number any more. Everything that reads
## it breaks without an error.
func _watch_numbers() -> void:
	if _is_broken:
		return
	for index in horde.get_count():
		if not horde.get_agent_position(index).is_finite():
			_is_broken = true
			info("BROKEN enemy %d, type %d, flags %d, knock %.1f %.1f, at %s left" % [index, horde.agents.type_ids[index], horde.agents.body_flags[index], horde.agents.knock_x[index], horde.agents.knock_z[index], UiKit.clock_text(run.time_left)])
	if player.global_position.is_finite():
		_last_good = "%s, velocity %s, steering %s, push %s, skill %s" % [player.global_position, player.velocity, player.get_move_direction(), player.get_node("CrowdPush").get_push(), player.skills.get_children()]
		return
	_is_broken = true
	info("BROKEN player at %s left. Now: velocity %s, steering %s, push %s. One tick before: %s" % [UiKit.clock_text(run.time_left), player.velocity, player.get_move_direction(), player.get_node("CrowdPush").get_push(), _last_good])


func _physics_process(delta: float) -> void:
	if not _is_running:
		return
	_watch_swarm(delta)
	_watch_numbers()
	_steer_left -= delta
	if _steer_left <= 0.0:
		_steer_left = _STEER_INTERVAL
		_steer()
		_crowd_total += horde.query_circle(player.global_position, _CROWD_RADIUS).size()
		_crowd_ticks += 1
	_peak_alive = maxi(_peak_alive, horde.get_count())
	_moved += player.get_horizontal_speed() * get_physics_process_delta_time()
	_skill_timer += delta
	if _skill_timer >= 3.0:
		_skill_timer = 0.0
		_use_skills()


func _run_tests() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	if arguments.size() > 1:
		_build = arguments[1]
	var minutes: int = 10
	if arguments.size() > 2:
		minutes = int(arguments[2])
	if arguments.size() > 3:
		_first_ability = StringName(arguments[3])
	_use_kite = arguments.size() <= 4 or arguments[4] != "lap"
	var floors: int = 1
	if arguments.size() > 5:
		floors = clampi(int(arguments[5]), 1, Ascent.get_floor_count())

	for floor_number in floors:
		await _enter_floor()
		await _play_floor(minutes)
		_report()
		if floor_number < floors - 1:
			await _climb()


## Leaves the floor the way the exit seal does, and loads the next one.
func _climb() -> void:
	Ascent.climb(player, run)
	await frames(2)
	arena.free()
	await frames(2)
	await _load_arena()


## Sets the bot up on a floor that has just loaded, and starts the raid.
func _enter_floor() -> void:
	_kite = null
	if _use_kite:
		_kite = BotKite.new(horde, self)
	_warden_reported = false
	_route = null
	if arena.has_node("WorldPaths"):
		_route = BotRoute.new(player)
	run = arena.get_node("Run")
	# The bot is here to measure the whole clock, so it must not escape.
	var seal: Node = arena.find_child("ExitSeal", true, false)
	if seal != null:
		seal.queue_free()
	run.run_ended.connect(func(outcome: int) -> void: info("RUN ENDED EARLY, outcome %d at %s" % [outcome, Vector3i(player.global_position)]))
	# A person walks over to the orbs. The bot cannot, so it reaches further.
	orbs.pickup_radius = BOT_PICKUP_RADIUS
	health.invulnerable = false
	health.damaged.connect(_on_damaged)
	# Kept in a variable: the picker only stays usable while this object lives.
	_picks = BotPicks.new(player, _build)
	level_up.picker = _picks.pick
	level_up.level_finished.connect(_picks.spend_points)

	section("Bot run: %s build, floor %d (%s)" % [_build, Ascent.depth, Ascent.plan.display_name])
	if Ascent.depth > 1:
		await place(arena.get_node("Core").global_position + Vector3(0.0, 0.0, 2.0))
		await _wait_for_the_raid()
	else:
		# Skip the core's offer: start with the ability that was asked
		# for, or one of the build's first school.
		var first: AbilityDefinition = _picks.pick_first_ability()
		if _first_ability != &"":
			first = player.ability_pool.find(_first_ability)
		level_up.dealer.grant(first)
		# The core must not make its offer when the bot runs past it later.
		arena.get_node("Core").set_physics_process(false)
		run.start_raid()
	if Ascent.depth == 1:
		info("first ability: " + player.loadout.get_abilities()[0].definition.display_name)
	if _route == null:
		await place(Vector3(0.0, 0.0, 11.0))


## The core gives its gift first, and only then the clock starts.
func _wait_for_the_raid() -> void:
	for attempt in 60:
		if run.phase == RunDirector.Phase.RAID:
			return
		await frames(10)
	check("the raid of floor %d starts" % Ascent.depth, false, "bot at %s, core at %s, paused %s" % [player.global_position, arena.get_node("Core").global_position, get_tree().paused])


## Plays the floor's clock and prints a line for every minute.
func _play_floor(minutes: int) -> void:
	_is_running = true
	Input.action_press("move_forward")
	var last_kills: int = 0
	var last_damage: float = _damage_taken
	var last_downs: int = _downs
	_floor_downs = _downs
	_floor_damage = player.damage_log.get_total()
	for minute in minutes:
		_peak_alive = 0
		while run.elapsed < (minute + 1) * 60.0 and run.phase == RunDirector.Phase.RAID:
			await frames(30)
		info("%s left  level %2d  kills %4d (+%4d)  alive %3d of %3d  near %4.1f  hurt %4.0f  downs %d  army %2d  souls %2d (%d spent on the dead)  moved %3.0f m  orbs %d holding %d  %s" % [
			UiKit.clock_text(run.time_left), player.experience.level, run.kills, run.kills - last_kills,
			_peak_alive, spawner.target_count, float(_crowd_total) / maxi(_crowd_ticks, 1), _damage_taken - last_damage,
			_downs - last_downs, army.get_count(), player.souls.current, player.souls.spent_on_dead, _moved,
			orbs.get_count(), orbs.get_held_xp(), player.classes.get_display_name()])
		_report_barrier()
		if run.is_exit_open() and not _warden_reported:
			_warden_reported = true
			info("the Seal Warden died before %s left" % UiKit.clock_text(run.time_left))
		_moved = 0.0
		_crowd_total = 0
		_crowd_ticks = 0
		last_kills = run.kills
		last_damage = _damage_taken
		last_downs = _downs
	_is_running = false
	release_all()


func _report() -> void:
	section("Result of floor %d" % Ascent.depth)
	info("level %d, %d kills, %d downs (%d in all), class %s" % [player.experience.level, run.kills, _downs - _floor_downs, _downs, player.classes.get_title()])
	for ability in player.loadout.get_abilities():
		info("  %s %s rank %d%s  %s" % [ability.definition.display_name, AbilityTier.NAMES[ability.tier], ability.rank, ability.get_form_text(), ability.get_steps()])
	info("  damage: " + ", ".join(player.damage_log.describe(12)))
	info("  damage dealt on this floor: %d, or %d a second" % [player.damage_log.get_total() - _floor_damage, (player.damage_log.get_total() - _floor_damage) / maxf(run.elapsed, 1.0)])
	info("  %s: %s" % [", ".join(PlayerStats.NAMES), player.stats.points])
	info("horde step %.2f ms, army step %.2f ms at the end" % [horde.step_msec, army.step_msec])


## A hit that would kill is a down. The signal arrives before the health
## script checks for death, so healing here keeps the run going.
func _on_damaged(amount: float) -> void:
	_damage_taken += amount
	if health.get_current_health() <= 0.0:
		_downs += 1
		health.heal(100000.0)


## Turns the camera the way the bot should run. The bot always holds
## "forward".
func _steer() -> void:
	var goal: Vector3 = LAP[_waypoint]
	if _route != null:
		goal = _route.call("get_goal", _STEER_INTERVAL)
	# The crowd can wedge the bot into a corner, such as a hole in a broken
	# wall. Walk to the middle of the room for a moment to get free.
	var delta: float = _STEER_INTERVAL
	if player.get_horizontal_speed() < 1.0:
		_stuck_time += delta
	else:
		_stuck_time = 0.0
	if _stuck_time > 1.0:
		_stuck_time = 0.0
		_detour_left = 1.5
		# A person jumps out of a crowd that has closed round them.
		player.get_node("Jump").request()
	if _detour_left > 0.0:
		_detour_left -= delta
		if _route == null:
			goal = ROOM_MIDDLE
	var offset: Vector3 = goal - player.global_position
	offset.y = 0.0
	if _route == null and offset.length() < 3.0:
		_waypoint = (_waypoint + 1) % LAP.size()
		return
	if _kite != null:
		offset = _kite.call("pick_direction", player.global_position, goal)
	var rig: CameraRig = player.get_node("CameraPivot")
	rig.set_look_angles(atan2(-offset.x, -offset.z), rig.get_pitch())


func _use_skills() -> void:
	player.skills.press(SkillSlots.Slot.MOVEMENT)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	player.skills.release(SkillSlots.Slot.PRIMARY)


## Aegis: where the blows of the last minute landed.
func _report_barrier() -> void:
	var barrier: AegisBarrier = player.barrier
	if not barrier.struck.is_connected(_on_blow):
		barrier.struck.connect(_on_blow)
		barrier.broke.connect(func(_broken: BarrierBreak) -> void: _breaks += 1)
	if barrier.is_active():
		info("  barrier %.0f of %.0f health  blows: %d on it, %d on health, %d caught, %d diverted  hardest %.0f  broke %d times" % [barrier.get_full(), player.health.max_health, _landed[0], _landed[1], _landed[2], _landed[3], _hardest, _breaks])
	_landed = [0, 0, 0, 0]
	_hardest = 0.0
	_breaks = 0


func _on_blow(blow: AegisBlow) -> void:
	_landed[blow.landing] += 1
	_hardest = maxf(_hardest, blow.amount)
