extends ManualSkill
## Take the Bolt, the Countercurrent class skill. The player raises a shield and
## the sky strikes it. That costs a fifth of the full barrier. Up to 60 enemies
## near go numb for two seconds, Shocked or not. In that time every numb enemy
## the player runs through is answered, up to 30. While Broken it reaches half
## as far and costs nothing.
##
## With "struck_in_passing" (Epic) a bolt falls on everyone they ran through when
## the two seconds are over. With "shield_of_storms" (Mythic) the shield stays up
## and calls more bolts. See StormShield.
##
## Values read from the data file: cooldown, damage, reach, bodies, time, cost,
## answers.

const _BROKEN_REACH: float = 0.5
const _STORM_TIME: float = 6.0
const _STORM_WORTH: float = 0.4
const _PASS_WORTH: float = 1.5
const _MOST_SHOWN: int = 12

## Those the player ran through since the skill was used, by key.
var _through: Dictionary = {}
var _left: float = 0.0
var _rule: CountercurrentRule


func _on_pressed() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	var here: Vector3 = player.global_position
	var reach: float = value("reach", 12.0)
	if player.barrier.is_up():
		player.barrier.spend(player.barrier.get_full() * value("cost", 0.2))
	else:
		reach *= _BROKEN_REACH
	_numb(horde, here, reach)
	_listen()
	_through.clear()
	_left = value("time", 2.0)
	var is_storm: bool = player.traits.has(&"shield_of_storms")
	var shield: StormShield = StormShield.raise(player, _STORM_TIME if is_storm else 0.7)
	if is_storm:
		shield.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _STORM_WORTH, 0.0)
		shield.hit.source = &"shield_of_storms"
		shield.hit.status = Status.Kind.NONE
		shield.hit.is_secondary = true
	LightningFx.burst(self, here, reach)
	Sfx.play(&"blast", -3.0)
	start_cooldown()


## Those nearest first.
func _numb(horde: HordeSim, here: Vector3, reach: float) -> void:
	var near: Array[int] = []
	near.assign(horde.query_circle(here, reach))
	near.sort_custom(func(a: int, b: int) -> bool: return horde.agents.positions[a].distance_squared_to(here) < horde.agents.positions[b].distance_squared_to(here))
	var shock: ShockRules = horde.status.shock
	var ticks: int = ceili(value("time", 2.0) * Engine.physics_ticks_per_second)
	for n in mini(near.size(), int(value("bodies", 60.0))):
		shock.make_numb(near[n], true)
		shock.let_through(near[n], ticks)
		shock.jolt(near[n], ticks)


func _listen() -> void:
	var rule: CountercurrentRule = CountercurrentRule.find(self)
	if rule == null:
		return
	rule.lift_limit(int(value("answers", 30.0)), value("time", 2.0))
	if rule != _rule:
		_rule = rule
		rule.ran_through.connect(_on_ran_through)


func _on_ran_through(foe: Foe) -> void:
	if _left > 0.0:
		_through[foe.get_key()] = foe


func _physics_process(delta: float) -> void:
	super(delta)
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0 and player.traits.has(&"struck_in_passing"):
		_strike_passed()


func _strike_passed() -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _PASS_WORTH, 4.0)
	hit.source = &"struck_in_passing"
	hit.status = Status.Kind.NONE
	var shown: int = 0
	for foe: Foe in _through.values():
		if not foe.is_alive():
			continue
		if shown < _MOST_SHOWN:
			shown += 1
			LightningFx.strike(self, foe.get_position(), 0.8, 0.7)
		foe.strike(hit, Vector3.UP)
	if shown > 0:
		Sfx.play(&"blast", -4.0)
	_through.clear()
