extends ManualSkill
## Sheathe, the Bladedancer's class skill. The player puts the sword away,
## and every enemy they ran past in the last few seconds is cut at once,
## wherever it is now.
##
## Values read from the data file: cooldown, damage, reach (how close
## counts as passing), memory (seconds), limit (most enemies cut).
##
## With the "second_pass" trait a phantom of the player then runs the same
## stretch of path again. See PhantomRunner.

const _HIT_STOP: float = 0.06
const _MOST_FLASHES: int = 30
## How many of its cuts hang in the air with Searing Edge.
const _MOST_LINES: int = 10
const _PATH_EVERY_TICKS: int = 3
const _CUT_FORCE: float = 3.0

var _passed: PassedEnemies = PassedEnemies.new()
## Where the player was lately, oldest first.
var _path: PackedVector3Array = PackedVector3Array()
var _tick: int = 0


func _ready() -> void:
	_passed.reach = value("reach", 3.0)
	_passed.memory = value("memory", 5.0)
	_passed.again_after = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	_passed.step(player)
	_tick += 1
	if _tick % _PATH_EVERY_TICKS != 0:
		return
	_path.append(player.global_position)
	if _path.size() > value("memory", 5.0) * Engine.physics_ticks_per_second / _PATH_EVERY_TICKS:
		_path.remove_at(0)


func _on_pressed() -> void:
	# With nobody to cut the skill is not wasted.
	if cut_passed():
		start_cooldown()


## Cuts everyone the player ran past. Returns false if there was nobody.
func cut_passed() -> bool:
	var count: int = _cut_all()
	if count == 0:
		return false
	_passed.ticks.clear()
	GameEvents.camera_shake_requested.emit(0.35)
	SteelSparks.glint(self, player.global_position + Vector3.UP * 1.4, 2.5, 8.0)
	Sfx.play(&"judgement")
	HitStop.stop(_HIT_STOP)
	if player.traits.has(&"second_pass"):
		PhantomRunner.launch(Level.of(self), _path, func() -> HitInfo: return make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE))
	return true


func _cut_all() -> int:
	var limit: int = int(value("limit", 60.0))
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	var now: int = Engine.get_physics_frames()
	var oldest: int = now - int(value("memory", 5.0) * Engine.physics_ticks_per_second)
	var count: int = 0
	for boss in Hits.get_big_enemies(self):
		if int(_passed.ticks.get(-boss.get_instance_id(), -1)) >= oldest:
			_flash(boss.global_position, 3.4)
			boss.take_hit(hit, _away_from_player(boss.global_position))
			count += 1
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return count
	var agents: HordeAgents = horde.agents
	for index in agents.count:
		if count >= limit:
			break
		if agents.healths[index] <= 0.0 or int(_passed.ticks.get(agents.serials[index], -1)) < oldest:
			continue
		if count < _MOST_FLASHES:
			_flash(agents.positions[index], 2.4)
		if count < _MOST_LINES:
			var arm: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * PI) * 1.4
			var middle: Vector3 = agents.positions[index] + Vector3.UP * 1.1
			SearingEdgeRule.leave(self, middle - arm, middle + arm, hit)
		horde.damage_agent(index, hit, _away_from_player(agents.positions[index]))
		count += 1
	return count


func _flash(place: Vector3, length: float) -> void:
	SlashFlash.spawn(Level.of(self), place + Vector3.UP * 1.1, length)


func _away_from_player(place: Vector3) -> Vector3:
	var away: Vector3 = place - player.global_position
	away.y = 0.0
	return away.normalized()
