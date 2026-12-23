extends Node
## Fourth Hand, a Telekinetic step. Plucks an armored enemy that closes in
## on the player off its feet and holds it in the air, once every ten
## seconds. It drops where it hangs.
##
## Made by ForceTraits while the player has the trait.

const _EVERY: float = 10.0
const _REACH: float = 7.5
const _HOLD_TIME: float = 2.0
const _HEIGHT: float = 2.4
const _DROP_DAMAGE: float = 30.0

var _wait: float = 0.5

@onready var _player: PlayerController = PlayerController.find(self)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.2
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	var best: int = -1
	var best_distance: float = INF
	for index in horde.query_circle(_player.global_position, _REACH):
		if not horde.is_agent_heavy(index) or horde.agents.move_scales[index] <= 0.0:
			continue
		var distance: float = _player.global_position.distance_to(horde.get_agent_position(index))
		if distance < best_distance:
			best_distance = distance
			best = index
	if best == -1:
		return
	_wait = _EVERY
	var place: Vector3 = horde.get_agent_position(best)
	var damage: float = _player.offense.make_hit(HitInfo.Kind.BLUNT, _DROP_DAMAGE, 0.0, Schools.School.FORCE).damage
	horde.bodies.hang(best, _HEIGHT, _HOLD_TIME, damage, &"fourth_hand")
	ForceFx.beam(self, _player.global_position + Vector3.UP * 1.3, place + Vector3.UP * 2.0, 0.15)
	ForceFx.burst(self, place, 1.8)
	Sfx.play(&"grasp")
