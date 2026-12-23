class_name PortalMarch
extends ArmyOrder
## Lets summons use portals, both ways. One with nobody to fight walks into
## a mouth close to it if enemies stand at the other. Made by PortalTraffic,
## which calls think() a few times a second.

const THINK_TICKS: int = 10
const _FIGHT_REACH: float = 4.5
const _WALK: float = 9.0
const _CROWD_REACH: float = 5.0
const _LEASH: float = 23.0
const _ENTER: float = 0.9
const _AGAIN_TICKS: int = 180

var portals: Portals

## Where each summon is going: [mouth, other mouth], by instance id.
var _ways: Dictionary = {}
var _traveled_at: Dictionary = {}


func is_active() -> bool:
	return not _ways.is_empty()


func get_place(summon: Summon) -> Vector3:
	var way: Array = _ways.get(summon.get_instance_id(), [])
	return way[0] if not way.is_empty() else Vector3.INF


func step(_delta: float) -> void:
	if _ways.is_empty():
		return
	if portals.all.is_empty():
		_ways.clear()
		return
	for summon in army.summons:
		var key: int = summon.get_instance_id()
		if not _ways.has(key) or not summon.is_up() or summon.is_led:
			continue
		var way: Array = _ways[key]
		if RiftSpots.flat_distance(summon.position, way[0]) > _ENTER:
			continue
		VoidFx.blink(portals, summon.position, way[1])
		summon.position = way[1]
		summon.previous_position = way[1]
		summon.goal = way[1]
		_traveled_at[key] = Engine.get_physics_frames()
		_ways.erase(key)


func think() -> void:
	_ways.clear()
	var now: int = Engine.get_physics_frames()
	var player: Vector3 = army.player.global_position
	for portal in portals.all:
		var ends: Array[Vector3] = [portal.near, portal.far]
		for n in 2:
			var goal: Vector3 = ends[1 - n]
			if goal.distance_to(player) > _LEASH or army.horde.query_circle(goal, _CROWD_REACH).size() < 2:
				continue
			for summon in army.summons:
				var key: int = summon.get_instance_id()
				if _ways.has(key) or not summon.is_up() or summon.type.attack == SummonType.Attack.RANGED:
					continue
				if summon.position.distance_to(ends[n]) > _WALK or now - int(_traveled_at.get(key, -_AGAIN_TICKS)) < _AGAIN_TICKS:
					continue
				if army.horde.query_circle(summon.position, _FIGHT_REACH).is_empty():
					_ways[key] = [ends[n], goal]
