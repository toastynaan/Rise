extends AegisStep
## Through the Gap, passive: for two seconds after the barrier breaks the
## player runs straight through enemies, and everyone they pass is Branded.
## The player can still be hurt.

const _TIME: float = 2.0
const _REACH: float = 1.7
const _WHO: StringName = &"out_through_the_gap"

var _left: float = 0.0

@onready var _crowd: PlayerCrowdPush = player.get_node("CrowdPush") as PlayerCrowdPush


func _on_broke(_broken: BarrierBreak) -> void:
	_left = _TIME
	_crowd.ignored_by[_WHO] = true


func _step(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	AegisBrand.put_near(self, player.global_position, _REACH)
	if _left <= 0.0:
		_crowd.ignored_by.erase(_WHO)


func _end() -> void:
	_crowd.ignored_by.erase(_WHO)
