extends "res://tests/test_harness.gd"
## The balance bot. Not a test: it plays one whole raid by itself and
## prints how the run went, minute by minute. Use it to tune pacing
## numbers without playing ten minutes by hand.
##
## Run with: tests/run_bot.sh [blade|force|mixed]
##
## The bot runs laps of the central hall and never dodges, so it is a
## worse player than a person. It favours cards of the build it was asked
## for and spends free points on Might and Vitality in turn. When its
## health gets low it is healed to full and a "down" is counted, so the
## run always reaches the end of the clock. It does not fight the Warden.

const LAP: Array[Vector3] = [Vector3(-11.5, 0.0, -9.0), Vector3(11.5, 0.0, -9.0), Vector3(11.5, 0.0, 11.5), Vector3(-11.5, 0.0, 11.5)]
const DOWN_HEALTH: float = 40.0
const BOT_PICKUP_RADIUS: float = 10.0

var run: RunDirector
var _build: String = "mixed"
var _waypoint: int = 0
var _is_running: bool = false
var _downs: int = 0
var _damage_taken: float = 0.0
var _skill_timer: float = 0.0
var _peak_alive: int = 0


func _get_scene_path() -> String:
	return "res://scenes/floors/floor_01.tscn"


func _physics_process(delta: float) -> void:
	if not _is_running:
		return
	_steer()
	_peak_alive = maxi(_peak_alive, horde.get_count())
	if health.get_current_health() < DOWN_HEALTH:
		_downs += 1
		health.heal(1000.0)
	_skill_timer += delta
	if _skill_timer >= 3.0:
		_skill_timer = 0.0
		_use_skills()


func _run_tests() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	if arguments.size() > 1:
		_build = arguments[1]
	run = arena.get_node("Run")
	# A person walks over to the orbs. The bot cannot, so it reaches further.
	orbs.pickup_radius = BOT_PICKUP_RADIUS
	health.invulnerable = false
	health.damaged.connect(func(amount: float) -> void: _damage_taken += amount)
	level_up.picker = _pick
	level_up.level_finished.connect(_spend_points)

	section("Bot run: %s build" % _build)
	await place(arena.get_node("Core").global_position + Vector3(0.0, 0.0, 2.0))
	await frames(10)
	info("first ability: " + player.loadout.get_abilities()[0].definition.display_name)
	await place(Vector3(0.0, 0.0, 11.0))
	_is_running = true
	Input.action_press("move_forward")

	var last_kills: int = 0
	var last_damage: float = 0.0
	var last_downs: int = 0
	for minute in 10:
		_peak_alive = 0
		while run.elapsed < (minute + 1) * 60.0 and run.phase == RunDirector.Phase.RAID:
			await frames(30)
		info("%s left  level %2d  kills %4d (+%3d)  peak alive %3d  damage taken %4.0f  downs %d  %s" % [
			UiKit.clock_text(run.time_left), player.experience.level, run.kills, run.kills - last_kills,
			_peak_alive, _damage_taken - last_damage, _downs - last_downs, player.classes.get_display_name()])
		last_kills = run.kills
		last_damage = _damage_taken
		last_downs = _downs
	_is_running = false
	_report()


func _report() -> void:
	section("Result")
	info("level %d, %d kills, %d downs, class %s" % [player.experience.level, run.kills, _downs, player.classes.get_display_name()])
	for ability in player.loadout.get_abilities():
		info("  %s rank %d" % [ability.definition.display_name, ability.rank])
	var points: PackedInt32Array = player.stats.points
	info("  Might %d, Vitality %d, Agility %d, Spirit %d" % [points[0], points[1], points[2], points[3]])
	info("horde step %.2f ms at the end" % horde.step_msec)


## Turns the camera toward the next point of the lap. The bot always
## holds "forward".
func _steer() -> void:
	var offset: Vector3 = LAP[_waypoint] - player.global_position
	offset.y = 0.0
	if offset.length() < 2.0:
		_waypoint = (_waypoint + 1) % LAP.size()
		return
	var rig: CameraRig = player.get_node("CameraPivot")
	rig.set_look_angles(atan2(-offset.x, -offset.z), rig.get_pitch())


func _use_skills() -> void:
	player.skills.press(SkillSlots.Slot.MOVEMENT)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	player.skills.release(SkillSlots.Slot.PRIMARY)
	player.skills.press(SkillSlots.Slot.SECONDARY)
	player.skills.release(SkillSlots.Slot.SECONDARY)


## Picks the first card of the school the build wants. "mixed" wants
## whichever school has fewer cards so far.
func _pick(options: Array[ChoiceOption]) -> int:
	var wanted: int = Schools.School.BLADE
	if _build == "force":
		wanted = Schools.School.FORCE
	elif _build == "mixed":
		if player.loadout.get_school_cards(Schools.School.FORCE) < player.loadout.get_school_cards(Schools.School.BLADE):
			wanted = Schools.School.FORCE
	for index in options.size():
		var definition: AbilityDefinition = options[index].payload as AbilityDefinition
		if definition != null and definition.school == wanted:
			return index
	return 0


func _spend_points(level: int) -> void:
	while player.stats.free_points > 0:
		if level % 2 == 0:
			player.stats.spend_free_point(PlayerStats.Attribute.MIGHT)
		else:
			player.stats.spend_free_point(PlayerStats.Attribute.VITALITY)
