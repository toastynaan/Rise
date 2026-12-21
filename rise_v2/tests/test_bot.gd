extends "res://tests/test_harness.gd"
## The balance bot. Not a test: it plays one whole raid by itself and
## prints how the run went, minute by minute. Use it to tune pacing
## numbers without playing ten minutes by hand.
##
## Run with: tests/run_bot.sh [build] [minutes] [first ability id] [style]
## Builds: blade, force, necro, mixed (Blade and Force), warlord
## (Necromancy and Force), deathblade (Necromancy and Blade).
## Styles: kite (the default) runs away from crowds the way a person
## does. See tests/bot_kite.gd. lap runs laps of the central hall and
## never dodges.
##
## The bot picks the card worth most to the build it was asked for. See
## tests/bot_picks.gd. It
## spends free points on Might and Vitality in turn, or on Spirit and
## Vitality when the build uses Necromancy. It never opens chests. When
## its health runs out it is healed to full and a "down" is counted, so
## the run always reaches the end of the clock. A down is a death. It
## does not fight the Warden.

const LAP: Array[Vector3] = [Vector3(-11.5, 0.0, -9.0), Vector3(11.5, 0.0, -9.0), Vector3(11.5, 0.0, 11.5), Vector3(-11.5, 0.0, 11.5)]
const ROOM_MIDDLE: Vector3 = Vector3(0.0, 0.0, 1.0)
const BOT_PICKUP_RADIUS: float = 6.0
const BotKite: GDScript = preload("res://tests/bot_kite.gd")
const BotPicks: GDScript = preload("res://tests/bot_picks.gd")
## Seconds between two looks at where to run.
const _STEER_INTERVAL: float = 0.15
const _CROWD_RADIUS: float = 4.0
## The schools each build wants cards from.
const BUILDS: Dictionary = {
	"blade": [Schools.School.BLADE],
	"force": [Schools.School.FORCE],
	"necro": [Schools.School.NECROMANCY],
	"mixed": [Schools.School.BLADE, Schools.School.FORCE],
	"warlord": [Schools.School.NECROMANCY, Schools.School.FORCE],
	"deathblade": [Schools.School.NECROMANCY, Schools.School.BLADE],
}

var run: RunDirector
var _build: String = "mixed"
var _kite: RefCounted
var _steer_left: float = 0.0
## Enemies close to the bot, added up over the minute, and the ticks counted.
var _crowd_total: int = 0
var _crowd_ticks: int = 0
var _warden_reported: bool = false
var _waypoint: int = 0
var _is_running: bool = false
var _downs: int = 0
var _damage_taken: float = 0.0
var _skill_timer: float = 0.0
var _peak_alive: int = 0
## How far the bot travelled this minute. A small number means it is stuck.
var _moved: float = 0.0
var _stuck_time: float = 0.0
var _detour_left: float = 0.0


func _get_scene_path() -> String:
	return "res://scenes/floors/floor_01.tscn"


func _physics_process(delta: float) -> void:
	if not _is_running:
		return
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
	var first_ability: StringName = &""
	if arguments.size() > 3:
		first_ability = StringName(arguments[3])
	if arguments.size() <= 4 or arguments[4] != "lap":
		_kite = BotKite.new(horde, self)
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
	level_up.picker = BotPicks.new(player, BUILDS.get(_build, BUILDS["mixed"])).pick
	level_up.level_finished.connect(_spend_points)

	section("Bot run: %s build" % _build)
	if first_ability == &"":
		await place(arena.get_node("Core").global_position + Vector3(0.0, 0.0, 2.0))
		await frames(10)
	else:
		# Skip the core's offer and start with the ability that was asked for.
		level_up.dealer.grant(player.ability_pool.find(first_ability))
		run.start_raid()
	info("first ability: " + player.loadout.get_abilities()[0].definition.display_name)
	await place(Vector3(0.0, 0.0, 11.0))
	_is_running = true
	Input.action_press("move_forward")

	var last_kills: int = 0
	var last_damage: float = 0.0
	var last_downs: int = 0
	for minute in minutes:
		_peak_alive = 0
		while run.elapsed < (minute + 1) * 60.0 and run.phase == RunDirector.Phase.RAID:
			await frames(30)
		info("%s left  level %2d  kills %4d (+%4d)  alive %3d of %3d  near %4.1f  hurt %4.0f  downs %d  army %2d  souls %2d  moved %3.0f m  orbs %d holding %d  %s" % [
			UiKit.clock_text(run.time_left), player.experience.level, run.kills, run.kills - last_kills,
			_peak_alive, spawner.target_count, float(_crowd_total) / maxi(_crowd_ticks, 1), _damage_taken - last_damage,
			_downs - last_downs, army.get_count(), player.souls.current, _moved,
			orbs.get_count(), orbs.get_held_xp(), player.classes.get_display_name()])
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
	_report()


func _report() -> void:
	section("Result")
	info("level %d, %d kills, %d downs, class %s" % [player.experience.level, run.kills, _downs, player.classes.get_display_name()])
	for ability in player.loadout.get_abilities():
		info("  %s level %d  %s" % [ability.definition.display_name, ability.level, ability.get_steps()])
	info("  damage: " + ", ".join(player.damage_log.describe(12)))
	var points: PackedInt32Array = player.stats.points
	info("  Might %d, Vitality %d, Agility %d, Spirit %d" % [points[0], points[1], points[2], points[3]])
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
	# The crowd can wedge the bot into a corner, such as a hole in a broken
	# wall. Walk to the middle of the room for a moment to get free.
	var delta: float = _STEER_INTERVAL
	if player.get_horizontal_speed() < 1.0:
		_stuck_time += delta
	else:
		_stuck_time = 0.0
	Input.action_release("jump")
	if _stuck_time > 1.0:
		_stuck_time = 0.0
		_detour_left = 1.5
		# A person jumps out of a crowd that has closed round them.
		Input.action_press("jump")
	if _detour_left > 0.0:
		_detour_left -= delta
		goal = ROOM_MIDDLE
	var offset: Vector3 = goal - player.global_position
	offset.y = 0.0
	if offset.length() < 3.0:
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
	player.skills.press(SkillSlots.Slot.SECONDARY)
	player.skills.release(SkillSlots.Slot.SECONDARY)


func _spend_points(level: int) -> void:
	var first: PlayerStats.Attribute = PlayerStats.Attribute.MIGHT
	if Schools.School.NECROMANCY in BUILDS.get(_build, []):
		first = PlayerStats.Attribute.SPIRIT
	while player.stats.free_points > 0:
		if level % 2 == 0:
			player.stats.spend_free_point(first)
		else:
			player.stats.spend_free_point(PlayerStats.Attribute.VITALITY)
