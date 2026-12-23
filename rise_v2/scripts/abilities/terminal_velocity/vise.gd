class_name Vise
extends RefCounted
## Vise: a Psychic Bolt pushes its target from the front and, through a tear,
## from the back at the same moment. A light target is crushed where it
## stands. Something too heavy to throw takes both pushes.
##
##   Vise.close_on(self, foe, hit, direction)

const _CRUSH: float = 2.4
const _GAP: float = 1.5
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)
const _TEAR_SIZE: float = 1.8


static func close_on(source: Node, foe: Foe, hit: HitInfo, direction: Vector3) -> void:
	var horde: HordeSim = HordeSim.find(source)
	var place: Vector3 = foe.get_position()
	var index: int = foe.get_index()
	var behind: Vector3 = place + direction * _GAP
	SpaceTear.open(source, behind + _CHEST, -direction, _TEAR_SIZE, 0.12)
	ForceFx.beam(source, behind + _CHEST, place + _CHEST, 0.34)
	ForceFx.beam(source, place - direction * _GAP + _CHEST, place + _CHEST, 0.34)
	VoidFx.implode(source, place, 1.5, false)
	if index == -1 or horde.is_agent_heavy(index):
		foe.strike(hit, direction)
		foe.strike(hit, -direction)
		return
	var crush: HitInfo = PortalShots.copy_hit(hit, _CRUSH)
	crush.force = 0.0
	crush.throws = false
	crush.shreds = true
	foe.strike(crush, direction)
	index = foe.get_index()
	if index != -1 and horde.agents.healths[index] > 0.0:
		horde.agents.knock_x[index] = 0.0
		horde.agents.knock_z[index] = 0.0
		horde.bodies.put_down(index)
