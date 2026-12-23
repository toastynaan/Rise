extends AegisStep
## First Blow, passive: the first blow on a full barrier is answered with a
## ring of light that throws light enemies within 6 m.

const _RADIUS: float = 6.0
const _FORCE: float = 12.0
const _WORTH: float = 0.5


func _on_struck(blow: AegisBlow) -> void:
	if not blow.was_full or blow.landing != AegisBlow.Landing.BARRIER:
		return
	var hit: HitInfo = aegis.make_hit(&"first_blow", aegis.get_answer_damage() * _WORTH, _FORCE)
	hit.throws = true
	Hits.circle(self, player.global_position, _RADIUS, hit)
	AegisFx.ring(self, player.global_position, _RADIUS)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"grasp", -5.0)
