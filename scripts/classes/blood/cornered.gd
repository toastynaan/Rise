extends TraitRule
## Cornered (Bloodrager, Rare). Under 40% health the crowd cannot push the
## player, and every kill heals.
##
## With the "nothing_to_lose" trait (Epic) Blood abilities are also free
## then.

const _BELOW: float = 0.4
const _HEAL_SHARE: float = 0.01
const _PULSE_GAP: float = 0.8

var is_active: bool = false

var _pulse_wait: float = 0.0
var _crowd: PlayerCrowdPush


func _ready() -> void:
	_crowd = player.get_node("CrowdPush")


func _exit_tree() -> void:
	super()
	_set_active(false)


func _on_horde_ready() -> void:
	horde.agent_killed.connect(_on_killed)


func _step(delta: float) -> void:
	_set_active(player.health.get_ratio() < _BELOW)
	if not is_active:
		return
	_pulse_wait -= delta
	if _pulse_wait <= 0.0:
		_pulse_wait = _PULSE_GAP
		BloodFx.ring(self, player.global_position, 1.3)


func _set_active(is_on: bool) -> void:
	if is_on != is_active:
		_crowd.is_ignored = is_on
	is_active = is_on
	player.blood.is_free = is_on and player.traits.has(&"nothing_to_lose")


func _on_killed(death: DeathInfo) -> void:
	if not is_active:
		return
	player.blood.heal_share(_HEAL_SHARE)
	BloodFx.draw_in(self, death.position + Vector3.UP, player, 0.14)
