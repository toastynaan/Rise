class_name DrivenBlades
extends Node3D
## Thunder Verdict: the blades that Cleave leaves in its targets. Each time
## lightning strikes an enemy with a blade in it, the blade is driven in
## again, which is another cut. Up to four times in two seconds.
##
## Owned by StormEdgeRule, which reports the lightning.
##
##   rule.blades.stab(foe, direction, hit, 2.0)

const MOST: int = 6
const MOST_DRIVES: int = 4
## Ticks between two blows on the same blade.
const _GAP: int = 7
const _SIZE: float = 1.75
const _SKY: float = 2.2
const _START_DEPTH: float = 0.95
const _DEPTH_PER_BLOW: float = 0.2


class Blade:
	var foe: Foe
	var way: Vector3
	var hit: HitInfo
	var time_left: float
	var drives_left: int = MOST_DRIVES
	## Blows of lightning it has not answered yet.
	var owed: int = 0
	var wait: int = 0


## Times a blade was driven in, since the level began.
var drive_count: int = 0

var _blades: Array[Blade] = []
var _batch: MultiMesh


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_batch = StormSteel.make_batch(self, MOST)


func count() -> int:
	return _blades.size()


## Leaves a blade in `foe`. One that is already in it starts anew.
func stab(foe: Foe, way: Vector3, hit: HitInfo, seconds: float) -> void:
	for n in _blades.size():
		if _blades[n].foe.get_key() == foe.get_key():
			_blades.remove_at(n)
			break
	if _blades.size() >= MOST:
		_blades.pop_front()
	var blade: Blade = Blade.new()
	blade.foe = foe
	blade.way = way
	blade.hit = hit
	blade.time_left = seconds
	_blades.append(blade)


func note_lightning(key: int) -> void:
	for blade in _blades:
		if blade.foe.get_key() == key:
			blade.owed += 1


func _physics_process(delta: float) -> void:
	for n in range(_blades.size() - 1, -1, -1):
		var blade: Blade = _blades[n]
		blade.time_left -= delta
		blade.wait -= 1
		if blade.owed > 0 and blade.wait <= 0 and blade.foe.is_alive():
			_drive(blade)
		if not blade.foe.is_alive() or blade.time_left <= 0.0 or blade.drives_left <= 0:
			LightningFx.sparks(self, blade.foe.get_position() + Vector3.UP * 1.3)
			_blades.remove_at(n)


func _drive(blade: Blade) -> void:
	blade.owed -= 1
	blade.wait = _GAP
	blade.drives_left -= 1
	drive_count += 1
	var place: Vector3 = blade.foe.get_position() + Vector3.UP * _get_height(blade)
	blade.foe.strike(blade.hit, blade.way)
	LightningBolts.draw(self, place + Vector3.UP * _SKY - blade.way * 0.5, place - blade.way * 0.7, 0.42, 0.2, 0.3)
	SlashFlash.along(Level.of(self), place, blade.way + Vector3.DOWN * 0.3, 3.4, 0.09, Schools.School.LIGHTNING)
	SteelSparks.fire(self, place, blade.way)
	Sfx.play(&"slash", -6.0)


func _process(_delta: float) -> void:
	var shown: int = 0
	for blade in _blades:
		if not blade.foe.is_alive():
			continue
		var way: Vector3 = (blade.way + Vector3.DOWN * 0.35).normalized()
		var depth: float = _START_DEPTH - _DEPTH_PER_BLOW * (MOST_DRIVES - blade.drives_left)
		var at: Vector3 = blade.foe.get_position() + Vector3.UP * _get_height(blade) - way * depth
		_batch.set_instance_transform(shown, StormSteel.aim(way, at, _SIZE))
		shown += 1
	_batch.visible_instance_count = shown


func _get_height(blade: Blade) -> float:
	var boss: BigEnemy = blade.foe.get_boss()
	if boss != null:
		return boss.body_scale * 1.2
	var horde: HordeSim = HordeSim.find(self)
	var index: int = blade.foe.get_index()
	if index == -1:
		return 1.2
	return horde.enemy_types[horde.agents.type_ids[index]].body_scale * 1.2
