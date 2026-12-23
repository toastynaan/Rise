class_name RiftSeam
extends Node3D
## A black cut in the floor that a Void Orb leaves. After a second it closes
## like a zip, from one end to the other, and folds the enemies on both
## sides into one line. It hurts them a little. Heavy ones are burdened.
##
##   RiftSeam.open(self, from, to, hit)

const _WAIT: float = 1.0
const _ZIP_TIME: float = 0.35
const _FADE_TIME: float = 0.25
const _REACH: float = 2.6
const _HOLD: float = 0.5
const _WIDTH: float = 0.9
const _MOST_OPEN: int = 6

var _from: Vector3
var _to: Vector3
var _hit: HitInfo
var _age: float = 0.0
var _closed_to: float = 0.0
var _done: Dictionary = {}
var _look: MeshInstance3D
var _horde: HordeSim


static func open(source: Node, from: Vector3, to: Vector3, hit: HitInfo) -> void:
	if source.get_tree().get_nodes_in_group(&"rift_seams").size() >= _MOST_OPEN:
		return
	var seam: RiftSeam = RiftSeam.new()
	seam._from = from
	seam._to = to
	seam._hit = hit
	Level.of(source).add_child(seam)


func _ready() -> void:
	add_to_group(&"rift_seams")
	_horde = HordeSim.find(self)
	var way: Vector3 = RiftSpots.flat(_to - _from)
	_look = VoidLook.make_seam()
	_look.scale = Vector3(_WIDTH, 1.0, way.length())
	add_child(_look)
	# UV.y runs along +Z, so its end lies at `to`.
	global_transform = Transform3D(Basis.looking_at(-way.normalized(), Vector3.UP), (_from + _to) * 0.5 + Vector3.UP * 0.1)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age < _WAIT:
		return
	var share: float = clampf((_age - _WAIT) / _ZIP_TIME, 0.0, 1.0)
	if share > _closed_to:
		_zip(_closed_to, share)
		_closed_to = share
	VoidLook.set_value(_look, &"shut", share)
	VoidLook.set_value(_look, &"fade", clampf(1.0 - (_age - _WAIT - _ZIP_TIME) / _FADE_TIME, 0.0, 1.0))
	if _age >= _WAIT + _ZIP_TIME + _FADE_TIME:
		queue_free()


## Folds everyone beside this piece of the seam onto it.
func _zip(start: float, end: float) -> void:
	var near: Vector3 = _from.lerp(_to, start)
	var far: Vector3 = _from.lerp(_to, end)
	var rift: RiftRules = _horde.status.rift
	var way: Vector3 = RiftSpots.flat(_to - _from)
	for foe in LightningTargets.along(self, near, far, _REACH, _done):
		var index: int = foe.get_index()
		if index == -1:
			rift.burden_boss(foe.get_boss())
		elif _horde.is_agent_heavy(index):
			rift.burden(index)
		else:
			var along: float = clampf(RiftSpots.flat(foe.get_position() - _from).dot(way) / way.length_squared(), 0.0, 1.0)
			rift.fold(index, _from.lerp(_to, along), _HOLD)
		foe.strike(_hit, Vector3.ZERO)
