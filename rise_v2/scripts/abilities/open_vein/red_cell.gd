class_name RedCell
extends RefCounted
## Red Cell, what Rift Prison becomes with Open Vein. Once a second the
## prison pulls in the most wounded enemy in view, up to eight. It must have
## five wounds. Heavy enemies and bosses are not pulled.
##
## Owned by a RiftCell, which calls step() on every tick.

const TINT: Color = Color(0.95, 0.06, 0.1)
const _BEAT: float = 1.0
const _VIEW: float = 25.0
const _SPACING: float = 0.7

var pulls_left: int = 8

var _wait: float = 0.4


func _init(pulls: int) -> void:
	pulls_left = pulls


func step(cell: RiftCell, delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or pulls_left <= 0:
		return
	_wait = _BEAT if _pull(cell) else 0.15


func _pull(cell: RiftCell) -> bool:
	var horde: HordeSim = HordeSim.find(cell)
	var player: PlayerController = PlayerController.find(cell)
	var best: int = -1
	var most: int = OpenVeinRule.LEAST_WOUNDS - 1
	for index in horde.query_circle(player.global_position, _VIEW):
		var place: Vector3 = horde.agents.positions[index]
		if horde.agents.wounds[index] == 0 or horde.wounds.get_count(index) <= most or cell.is_inside(place):
			continue
		if horde.status.rift.can_relocate(index) and Wounded.is_in_view(cell, place):
			best = index
			most = horde.wounds.get_count(index)
	if best == -1:
		return false
	var from: Vector3 = horde.agents.positions[best]
	var to: Vector3 = cell.global_position + RiftSpots.slot(pulls_left, _SPACING)
	if not horde.status.rift.relocate(best, to):
		return false
	pulls_left -= 1
	horde.status.rift.corrupt(best, cell.tick_hit.status_time, cell.tick_hit.status_power)
	VeinTears.open(cell, from + Vector3.UP * 1.1, 1.1)
	VeinTears.open(cell, to + Vector3.UP * 1.1, 1.1)
	BloodFx.tendril(cell, cell.global_position + Vector3.UP * 0.3, to + Vector3.UP * 1.2, 0.12)
	SpilledBlood.of(cell).spill(from, 0.8)
	SpilledBlood.of(cell).spill(to, 0.8)
	Sfx.play(&"grasp", -10.0)
	return true
