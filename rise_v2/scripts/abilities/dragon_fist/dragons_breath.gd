extends Ability
## Dragon's Breath (Fire + Ki). Every tenth punch from any Ki ability lets a
## dragon of flame go. It flies from one Burning enemy to the next and burns
## everyone along the way. See FlyingDragon.
##
## A blow that strikes several enemies is one punch. With nobody Burning in
## range the count waits at its end.
##
## Values read from the data file: damage, cooldown (shortest time between two
## dragons), punches, leaps, width, range, force, status_time, status_power.

const _REMEMBERED: int = 16

var punches: int = 0

var _horde: HordeSim
## The last hits that were counted, so that none counts twice.
var _counted: Array[HitInfo] = []


func _exit_tree() -> void:
	if is_instance_valid(_horde):
		_horde.status.rift.hit_listeners.erase(_on_hit)
		_horde.status.marks.boss_damage_listeners.erase(_on_boss_hit)


func _physics_process(delta: float) -> void:
	if _horde == null:
		_listen()
	super(delta)


## How far the count is, for the HUD.
func get_cooldown_ratio() -> float:
	return 1.0 - clampf(punches / _get_needed(), 0.0, 1.0)


func _activate() -> bool:
	if punches < _get_needed():
		return false
	var first: Foe = FlyingDragon.find_burning(self, global_position, value("range", 14.0), {})
	if first == null:
		return false
	punches = 0
	var way: Vector3 = RiftSpots.flat(first.get_position() - global_position)
	way = way.normalized() if way.length() > 0.1 else player.get_facing_direction()
	var dragon: FlyingDragon = FlyingDragon.new()
	dragon.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 5.0))
	dragon.leaps = int(value("leaps", 8.0))
	dragon.reach = value("range", 14.0)
	dragon.half_width = scaled_area(value("width", 1.3))
	Level.of(self).add_child(dragon)
	dragon.launch(global_position + way * 0.8, way)
	Sfx.play(&"boss_roar", -16.0)
	Sfx.play(&"blast", -8.0)
	return true


func _get_needed() -> float:
	return maxf(value("punches", 10.0), 1.0)


func _listen() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or horde.status == null or get_parent() != player.loadout:
		return
	_horde = horde
	horde.status.rift.hit_listeners.append(_on_hit)
	horde.status.marks.boss_damage_listeners.append(_on_boss_hit)


func _on_hit(_index: int, hit: HitInfo) -> void:
	_count_punch(hit)


func _on_boss_hit(_enemy: BigEnemy, hit: HitInfo, _amount: float) -> void:
	_count_punch(hit)


func _count_punch(hit: HitInfo) -> void:
	if hit.school != Schools.School.KI or hit.is_secondary or hit in _counted:
		return
	punches += 1
	_counted.append(hit)
	if _counted.size() > _REMEMBERED:
		_counted.pop_front()
