extends TraitRule
## Divided Soul, the Twinsoul's Core step. A pale echo walks the player's own
## path, three seconds behind. It hurts and Marks each enemy it touches, once
## every three seconds. Made by SoulRules.
##
## Later steps, read here:
##   borrowed_curse  the echo leaves the last state of another school
##   crossfire       hit from both places, an enemy fades at half its health
##   two_bodies      the echo is a double at all times. See SoulDoubles

const SOURCE: StringName = &"divided_soul"
const DELAY: float = 3.0
const _DAMAGE: float = 14.0
const _REACH: float = 1.1
const _AGAIN: float = 3.0
const _TOUCH_EVERY: int = 4
const _CROSS_LINE: float = 0.5
const _CROSS_TIME: float = 1.0
const _CROSS_LASTS: float = 6.0

var _path: PackedVector3Array = PackedVector3Array()
var _at: int = 0
var _is_walking: bool = false
var _touched: Dictionary = {}
var _curse: SoulCurse
## The tick in which each enemy was last hit, by serial.
var _by_player: Dictionary = {}
var _by_double: Dictionary = {}
var _tick: int = 0


func _on_horde_ready() -> void:
	_curse = SoulCurse.new(horde)
	horde.status.marks.damage_listeners.append(_on_damage)
	horde.status.marks.boss_damage_listeners.append(_on_boss_damage)


func _end() -> void:
	horde.status.marks.damage_listeners.erase(_on_damage)
	horde.status.marks.boss_damage_listeners.erase(_on_boss_damage)
	var doubles: SoulDoubles = SoulDoubles.find(self) if is_inside_tree() else null
	if doubles != null:
		doubles.hide_echo()


func _step(_delta: float) -> void:
	_tick += 1
	var length: int = roundi(DELAY * Engine.physics_ticks_per_second)
	var place: Vector3 = player.global_position
	if _path.size() < length:
		_path.append(place)
	else:
		place = _path[_at]
		_path[_at] = player.global_position
		_at = (_at + 1) % length
		_is_walking = true
	if not _is_walking:
		return
	var doubles: SoulDoubles = SoulDoubles.of(self)
	doubles.show_echo(place, player.traits.has(&"two_bodies"))
	if _tick % _TOUCH_EVERY == 0:
		_touch(place)
	if _tick % 120 == 0:
		_forget_old()


func _touch(place: Vector3) -> void:
	var hit: HitInfo = SoulRules.make_hit(player, SOURCE, _DAMAGE)
	for foe in LightningTargets.around(self, place, _REACH):
		if int(_touched.get(foe.get_key(), 0)) > _tick:
			continue
		_touched[foe.get_key()] = _tick + roundi(_AGAIN * Engine.physics_ticks_per_second)
		foe.strike(hit, RiftSpots.flat(foe.get_position() - place).normalized())
		if player.traits.has(&"borrowed_curse"):
			_curse.leave_on(foe)


func _on_boss_damage(_enemy: BigEnemy, hit: HitInfo, _amount: float) -> void:
	_curse.note(hit)


func _on_damage(index: int, hit: HitInfo, _amount: float) -> void:
	_curse.note(hit)
	if not player.traits.has(&"crossfire") or horde.is_agent_heavy(index):
		return
	var is_other: bool = hit.is_double or hit.source == SOURCE
	if hit.is_secondary and not is_other:
		return
	var serial: int = horde.agents.serials[index]
	var own: Dictionary = _by_double if is_other else _by_player
	var others: Dictionary = _by_player if is_other else _by_double
	own[serial] = _tick
	if _tick - int(others.get(serial, -100000)) <= _CROSS_TIME * Engine.physics_ticks_per_second:
		var marks: MarkRules = horde.status.marks
		marks.mark(index)
		marks.raise_line(index, _CROSS_LINE, _CROSS_LASTS)


func _forget_old() -> void:
	for key: int in _touched.keys():
		if int(_touched[key]) < _tick:
			_touched.erase(key)
	for book: Dictionary in [_by_player, _by_double]:
		for key: int in book.keys():
			if _tick - int(book[key]) > 120:
				book.erase(key)
