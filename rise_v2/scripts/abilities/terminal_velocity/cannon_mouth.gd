class_name CannonMouth
extends RefCounted
## Cannon Mouth: enemies that run into the near mouth of a Rift Portal are
## shot out of the far one at full speed, as thrown bodies. Each mows down
## some of those in its way.
##
##   portal.on_enemy = CannonMouth.make(self, portal, impact)

const _SPEED: float = 21.0
const _LIFT: float = 3.6
const _HEIGHT: float = 1.0
const _REACH: float = 13.0
const _PLOWS: int = 3
const _PLOW_SHARE: float = 0.5
const _FAN: float = 0.22


## What a portal calls for every enemy that has just come out.
static func make(source: Node, portal: Portal, impact: float) -> Callable:
	return func(index: int) -> void: _fire(source, portal, impact, index)


static func _fire(source: Node, portal: Portal, impact: float, index: int) -> void:
	var horde: HordeSim = HordeSim.find(source)
	var agents: HordeAgents = horde.agents
	if portal.passed % 4 == 1:
		VoidFx.ring(source, portal.far, portal.width)
		GameEvents.camera_shake_requested.emit(0.08)
		Sfx.play(&"grasp", -8.0)
	var way: Vector3 = portal.far_way
	var target: Foe = LightningTargets.nearest(source, portal.far + way * 2.0, _REACH, {agents.serials[index]: true})
	if target != null and RiftSpots.flat_distance(target.get_position(), portal.far) > 0.5:
		way = RiftSpots.flat(target.get_position() - portal.far).normalized()
	way = way.rotated(Vector3.UP, randf_range(-_FAN, _FAN))
	agents.positions[index].y += _HEIGHT
	agents.previous_positions[index] = agents.positions[index]
	var velocity: Vector3 = way * _SPEED + Vector3.UP * _LIFT
	horde.bodies.force.throw(index, velocity, impact, portal.source)
	horde.bodies.force.plow(index, velocity, _PLOWS, impact * _PLOW_SHARE, portal.source)
	VoidFx.thread(source, portal.far + Vector3.UP, portal.far + Vector3.UP + way * 5.0, 0.12)
