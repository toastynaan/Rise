extends TraitRule
## Too Angry to Die (Bloodrager, Mythic). At zero health the player fights
## on for five seconds. Thirty kills in that time bring them back at 30%
## health. Once a floor: every floor has a new player node.

const _TIME: float = 5.0
const _KILLS: int = 30
const _BACK_AT: float = 0.3
const _PULSE_GAP: float = 0.5

var _time_left: float = 0.0
var _kills: int = 0
var _pulse_wait: float = 0.0
var _is_used: bool = false


func _ready() -> void:
	player.health.refuse_death = _refuse


func _exit_tree() -> void:
	super()
	player.health.refuse_death = Callable()


func _on_horde_ready() -> void:
	horde.agent_killed.connect(_on_killed)


func _step(delta: float) -> void:
	if _time_left <= 0.0:
		return
	_time_left -= delta
	_pulse_wait -= delta
	if _pulse_wait <= 0.0:
		_pulse_wait = _PULSE_GAP
		BloodFx.burst(self, player.global_position, 3.0)
	if _time_left <= 0.0:
		player.health.kill()


## HealthComponent asks this when a blow would kill.
func _refuse() -> bool:
	if _is_used:
		return false
	_is_used = true
	_time_left = _TIME
	_kills = 0
	player.health.block_damage_for(_TIME + 0.5)
	GameEvents.announced.emit("TOO ANGRY TO DIE  ·  %d KILLS IN %d SECONDS" % [_KILLS, int(_TIME)])
	Sfx.play(&"boss_roar", -4.0)
	return true


func _on_killed(_death: DeathInfo) -> void:
	if _time_left <= 0.0:
		return
	_kills += 1
	if _kills < _KILLS:
		return
	_time_left = 0.0
	player.blood.give_back(player.health.max_health * _BACK_AT - player.health.get_current_health())
	GameEvents.announced.emit("NOT YET")
	BloodFx.burst(self, player.global_position, 5.0)
