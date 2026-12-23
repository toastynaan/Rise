extends AegisStep
## Friendly Fire, passive: the blow of a Branded enemy also hits every enemy
## within 2 m of it. A blow from a heavy one hits as hard as three.

const _RADIUS: float = 2.0
const _FORCE: float = 4.0


func _on_struck(blow: AegisBlow) -> void:
	if not blow.was_branded or not blow.striker.is_alive():
		return
	var place: Vector3 = blow.striker.get_position()
	var hit: HitInfo = aegis.make_hit(&"friendly_fire", aegis.get_answer_damage() * blow.get_weight(), _FORCE)
	for foe in LightningTargets.around(self, place, _RADIUS):
		if foe.get_key() != blow.striker.get_key():
			foe.strike(hit, RiftSpots.flat(foe.get_position() - place).normalized())
	AegisFx.ring(self, place, _RADIUS)
