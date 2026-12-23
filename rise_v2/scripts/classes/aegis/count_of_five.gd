extends AegisStep
## Count of Five, the Bulwark's Core: every fifth blow without a pause of three
## seconds is answered with a wave that hits everything within 5 m. A break
## starts the count again, but not with Still Standing (Epic).

const _COUNT: int = 5
const _PAUSE: float = 3.0
const _RADIUS: float = 5.0
const _WORTH: float = 2.0
const _FORCE: float = 9.0

var _blows: int = 0
var _calm: float = 0.0


func get_count() -> int:
	return _blows


func _step(delta: float) -> void:
	_calm += delta
	if _calm > _PAUSE:
		_blows = 0


func _on_broke(_broken: BarrierBreak) -> void:
	if not player.traits.has(&"still_standing"):
		_blows = 0


func _on_struck(blow: AegisBlow) -> void:
	_calm = 0.0
	if blow.is_broken and not player.traits.has(&"still_standing"):
		return
	_blows += 1
	if _blows < _COUNT:
		return
	_blows = 0
	Hits.circle(self, player.global_position, _RADIUS, aegis.make_hit(&"count_of_five", aegis.get_answer_damage() * _WORTH, _FORCE))
	AegisFx.ring(self, player.global_position, _RADIUS)
	AegisFx.ring(self, player.global_position, _RADIUS * 0.6)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"judgement", -9.0)
