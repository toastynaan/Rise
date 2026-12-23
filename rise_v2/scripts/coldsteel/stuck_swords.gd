class_name StuckSwords
extends Node3D
## Icicle Swords: the swords of Phantom Blades that stay in the enemies they
## stabbed. They keep their enemy Chilled until they melt or are pulled out.
##
##   swords.put(foe, direction)
##   swords.pull(key)      the Foe the sword was in, or null

const MOST: int = 12
const STAY_TIME: float = 3.0
const _CHILL_BEAT: float = 0.5
const _CHILL_TIME: float = 1.2
const _CHILL: float = 0.4
const _SIZE: float = 1.3
const _HEIGHT: float = 1.15
## The part of the blade that sticks out of the back.
const _DEPTH: float = 0.25

## Swords in bodies now, oldest first: [foe, direction, age].
var _swords: Array[Array] = []
var _beat: float = 0.0
var _batch: MultiMesh
var _ice: IceRules


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var sword: MeshInstance3D = SwordMesh.make_phantom()
	_batch = PooledBatch.add_to(self, sword.mesh, FrostLook.ice(), MOST, false)
	sword.free()


func get_count() -> int:
	return _swords.size()


func put(foe: Foe, direction: Vector3) -> void:
	for sword in _swords:
		if (sword[0] as Foe).get_key() == foe.get_key():
			sword[2] = 0.0
			return
	if _swords.size() >= MOST:
		_swords.pop_front()
	_swords.append([foe, direction, 0.0])


## Takes the sword out of the enemy with this key. See Foe.get_key().
func pull(key: int) -> Foe:
	for sword in _swords:
		var foe: Foe = sword[0]
		if foe.is_alive() and foe.get_key() == key:
			_swords.erase(sword)
			return foe
	return null


func _physics_process(delta: float) -> void:
	if _swords.is_empty():
		return
	if _ice == null:
		_ice = IceRules.find(self)
	_beat -= delta
	var is_beat: bool = _beat <= 0.0
	if is_beat:
		_beat = _CHILL_BEAT
	for n in range(_swords.size() - 1, -1, -1):
		var sword: Array = _swords[n]
		var foe: Foe = sword[0]
		sword[2] = float(sword[2]) + delta
		if not foe.is_alive() or float(sword[2]) >= STAY_TIME:
			FrostFx.chips(self, foe.get_position() + Vector3.UP * _HEIGHT)
			_swords.remove_at(n)
		elif is_beat and foe.get_index() != -1:
			_ice.chill(foe.get_index(), _CHILL_TIME, _CHILL)
		elif is_beat:
			_ice.chill_boss(foe.get_boss(), _CHILL_TIME, _CHILL)


func _process(_delta: float) -> void:
	var shown: int = 0
	for sword in _swords:
		var foe: Foe = sword[0]
		if not foe.is_alive():
			continue
		var way: Vector3 = ((sword[1] as Vector3) + Vector3.DOWN * 0.25).normalized()
		var size: float = _SIZE * clampf((STAY_TIME - float(sword[2])) * 4.0, 0.1, 1.0)
		var at: Vector3 = foe.get_position() + Vector3.UP * _HEIGHT - way * _DEPTH
		_batch.set_instance_transform(shown, Transform3D(Basis.looking_at(way).scaled(Vector3.ONE * size), at))
		_batch.set_instance_color(shown, FrostLook.TINT)
		_batch.set_instance_custom_data(shown, Color(shown * 0.13, 0.7, 0.0, 0.0))
		shown += 1
	_batch.visible_instance_count = shown
