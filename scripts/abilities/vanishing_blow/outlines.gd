class_name Outlines
extends RefCounted
## Normal enemies that a heavy blow has knocked out of the world. Each leaves
## its outline where it stood and snaps back into it two seconds later. Owned
## by VanishingBlowRule. What they look like is in OutlineView.
##
##   outlines.take(index)           false if it cannot go now
##   outlines.take(index, true)     past the limit of twelve (Shattered Air)
##   outlines.all                   those out of the world now
##
## If another enemy stands in the outline, the two are pressed into one: both
## normal ones die, and Ruptured ones burst. A heavy one or a boss is hurt
## instead. With nobody there it comes back alive, on the floor for a second.

const MOST: int = 12
const GONE_TIME: float = 2.0
const AGAIN_AFTER: float = 3.0
## How close somebody must stand to be in the outline.
const FILL_REACH: float = 0.75
const DOWN_TIME: float = 1.0
const _RETRY: float = 0.25
const _KILL_FORCE: float = 6.0


class Outline:
	var store: RiftStore
	var place: Vector3
	var yaw: float
	var size: float
	var body: BodyKind
	var wait: float = GONE_TIME
	## Does not count toward the limit.
	var is_free: bool = false
	## Left Standing: it has thrown its one punch.
	var has_punched: bool = false


var all: Array[Outline] = []
## What it does to a heavy enemy or boss in the outline.
var damage: float = 30.0
## Counted for tests.
var pressed_count: int = 0

var _horde: HordeSim
var _ki: KiRules
## The tick until which each cannot go again, by serial.
var _spared_until: Dictionary = {}


func _init(horde: HordeSim, ki: KiRules) -> void:
	_horde = horde
	_ki = ki


func count_limited() -> int:
	var count: int = 0
	for outline in all:
		count += 0 if outline.is_free else 1
	return count


func take(index: int, is_free: bool = false) -> bool:
	if not is_free and count_limited() >= MOST:
		return false
	var agents: HordeAgents = _horde.agents
	if not _horde.status.rift.can_fold(index) or Engine.get_physics_frames() < int(_spared_until.get(agents.serials[index], 0)):
		return false
	var outline: Outline = Outline.new()
	outline.place = RiftSpots.on_floor(_horde, agents.positions[index])
	outline.yaw = agents.yaws[index]
	var type: EnemyType = _horde.enemy_types[agents.type_ids[index]]
	outline.size = type.body_scale
	outline.body = BodyKind.of(type)
	outline.is_free = is_free
	outline.store = RiftStore.new(_horde)
	if not outline.store.take(index):
		return false
	all.append(outline)
	VoidFx.mark(_horde, outline.place)
	return true


func step(delta: float) -> void:
	for n in range(all.size() - 1, -1, -1):
		var outline: Outline = all[n]
		outline.wait -= delta
		if outline.wait <= 0.0:
			if _snap_back(outline):
				all.remove_at(n)
			else:
				outline.wait = _RETRY
	if _spared_until.size() > 300:
		_forget_old()


## Everybody is back at once. For when the rule ends.
func let_out() -> void:
	for outline in all:
		outline.store.let_out(outline.place)
	all.clear()


## False while the swarm is full.
func _snap_back(outline: Outline) -> bool:
	var other: Foe = _find_inside(outline.place)
	var serials: Array[int] = outline.store.spill(outline.place, 1)
	if serials.is_empty():
		return outline.store.get_count() == 0
	var index: int = _horde.agents.find(serials[0])
	if index == -1:
		return true
	_spared_until[serials[0]] = Engine.get_physics_frames() + roundi(AGAIN_AFTER * Engine.physics_ticks_per_second)
	if other == null:
		KiFloor.knock_down(_horde, index, DOWN_TIME)
		VoidFx.mark(_horde, outline.place)
		return true
	_press(Foe.from_swarm(_horde, index), other, outline.place)
	return true


## The nearest one that stands in the outline, a boss before all others.
func _find_inside(place: Vector3) -> Foe:
	for enemy in Hits.get_big_enemies(_horde):
		if enemy.get_flat_distance_to(place) <= FILL_REACH + enemy.radius:
			return Foe.from_boss(enemy)
	var best: int = -1
	var nearest: float = INF
	for index in _horde.query_circle(place, FILL_REACH):
		var distance: float = RiftSpots.flat_distance(_horde.agents.positions[index], place)
		if _horde.agents.healths[index] > 0.0 and distance < nearest:
			nearest = distance
			best = index
	return Foe.from_swarm(_horde, best) if best != -1 else null


func _press(back: Foe, other: Foe, place: Vector3) -> void:
	pressed_count += 1
	VoidFx.implode(_horde, place, 1.4)
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	var index: int = other.get_index()
	if index == -1 or _horde.is_agent_heavy(index):
		var hit: HitInfo = _ki.make_hit(VanishingBlowRule.SOURCE, damage, 0.0)
		hit.is_secondary = true
		other.strike(hit, way)
		if back.is_alive():
			KiFloor.knock_down(_horde, back.get_index(), DOWN_TIME)
		return
	_kill(other, way)
	_kill(back, -way)
	Sfx.play(&"impact", -7.0)


func _kill(foe: Foe, way: Vector3) -> void:
	var index: int = foe.get_index()
	if index == -1:
		return
	var hit: HitInfo = HitInfo.new()
	hit.damage = _horde.agents.healths[index] + 1.0
	hit.execute_below = 1.0
	hit.school = Schools.School.VOID
	hit.force = _KILL_FORCE
	hit.is_secondary = true
	hit.source = VanishingBlowRule.SOURCE
	_horde.damage_agent(index, hit, way)


func _forget_old() -> void:
	var now: int = Engine.get_physics_frames()
	for serial: int in _spared_until.keys():
		if int(_spared_until[serial]) < now:
			_spared_until.erase(serial)
