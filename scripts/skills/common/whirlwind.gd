extends ManualSkill
## Whirlwind, the Berserker's skill. The player spins with the blade out,
## cutting everyone around again and again. The crowd cannot push them.
##
## Values read from the data file: cooldown, damage, reach, time, gap
## (seconds before the same enemy is cut again).

const _TURN: float = 17.0
const _SHOW_TICKS: int = 5

var _left: float = 0.0
var _angle: float = 0.0
var _cuts: CutOnce = CutOnce.new()


func _on_pressed() -> void:
	_left = value("time", 1.6)
	_cuts.forget()
	_cuts.again_after = value("gap", 0.35)
	start_cooldown()


func ignores_crowd() -> bool:
	return _left > 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if _left <= 0.0:
		return
	_left -= delta
	_angle += _TURN * delta
	var reach: float = value("reach", 3.6) * player.stats.get_area_multiplier()
	_cuts.ring(self, player.global_position, 0.0, reach, make_hit(HitInfo.Kind.CUT, value("damage"), 5.0))
	if Engine.get_physics_frames() % _SHOW_TICKS == 0:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, _angle)
		BladeArc.spawn(Level.of(self), player.global_position + Vector3.UP * randf_range(0.8, 1.4), way, way.cross(Vector3.UP), reach)
		player.offense.report_cut(way)
		Sfx.play(&"cleave", -9.0)
