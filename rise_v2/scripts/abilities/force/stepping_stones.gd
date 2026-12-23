extends Node
## Stepping Stones, a Kineticist step. A player who comes down on an enemy
## that is on its back kicks it away and bounces back into the air, up to
## three times in a row. With the "third_step" trait the third bounce makes
## the class skill ready.
##
## Made by ForceTraits while the player has the trait.

const _MAX_BOUNCES: int = 3
const _REACH: float = 1.5
## Close enough to the floor to step on a body, in meters.
const _STEP_HEIGHT: float = 0.75
const _BOUNCE_SPEED: float = 10.5
const _KICK_SPEED: float = 17.0
const _KICK_DAMAGE: float = 25.0

var _bounces: int = 0

@onready var _player: PlayerController = PlayerController.find(self)


func get_bounces() -> int:
	return _bounces


func _physics_process(_delta: float) -> void:
	if _player.is_on_floor():
		# The bounce happens just above the floor. Standing ends the row.
		_bounces = 0
		return
	if _player.velocity.y > -2.0 or _bounces >= _MAX_BOUNCES or _player.skills.blocks_jump():
		return
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or _player.global_position.y - horde.nav.height_at(_player.global_position) > _STEP_HEIGHT:
		return
	var stone: int = _find_stone(horde)
	if stone != -1:
		_kick(horde, stone)


## The nearest enemy that lies under the player.
func _find_stone(horde: HordeSim) -> int:
	var best: int = -1
	var best_distance: float = INF
	for index in horde.query_circle(_player.global_position, _REACH):
		if not horde.bodies.has(index, HordeBodies.Flag.DOWN):
			continue
		var distance: float = _player.global_position.distance_squared_to(horde.get_agent_position(index))
		if distance < best_distance:
			best_distance = distance
			best = index
	return best


func _kick(horde: HordeSim, index: int) -> void:
	_bounces += 1
	_player.velocity.y = _BOUNCE_SPEED
	var away: Vector3 = -_player.get_facing_direction()
	var hit: HitInfo = _player.offense.make_hit(HitInfo.Kind.BLUNT, _KICK_DAMAGE, _KICK_SPEED, Schools.School.FORCE)
	hit.throws = true
	hit.impact_damage = hit.damage
	hit.lift = 0.35
	hit.source = &"stepping_stones"
	horde.damage_agent(index, hit, away)
	ForceFx.burst(self, _player.global_position, 1.2 + 0.5 * _bounces)
	GameEvents.camera_shake_requested.emit(0.15)
	Sfx.play(&"impact")
	if _bounces == _MAX_BOUNCES and _player.traits.has(&"third_step"):
		var skill: ManualSkill = _player.skills.get_skill(SkillSlots.Slot.PRIMARY)
		if skill != null:
			skill.make_ready()
		ForceFx.ring(self, _player.global_position + Vector3.UP, 3.5)
