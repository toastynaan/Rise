class_name SoulPatch
extends Node3D
## Ground that burns with soul fire for a while and hurts whoever stands in it. Soul Fire,
## a form of Skull Bomb.
##
##   SoulPatch.light(self, place, 1.5, 2.5, hit)

const _BEAT: float = 0.4
const _MOST: int = 8
const _GROUP: String = "soul_patches"
## Flames a second for each square meter.
const _FLAMES: float = 3.2

var _radius: float
var _left: float
var _hit: HitInfo
var _beat_wait: float = 0.0
var _flames_owed: float = 1.0


static func light(source: Node, place: Vector3, radius: float, seconds: float, hit: HitInfo) -> void:
	var others: Array[Node] = source.get_tree().get_nodes_in_group(_GROUP)
	if others.size() >= _MOST:
		others[0].free()
	var patch: SoulPatch = SoulPatch.new()
	patch._radius = radius
	patch._left = seconds
	patch._hit = hit
	patch.add_to_group(_GROUP)
	Level.of(source).add_child(patch)
	patch.global_position = place


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	_beat_wait -= delta
	if _beat_wait <= 0.0:
		_beat_wait = _BEAT
		Hits.circle(self, global_position, _radius, _hit)
	_burn(delta)


func _burn(delta: float) -> void:
	_flames_owed += _FLAMES * PI * _radius * _radius * delta
	while _flames_owed >= 1.0:
		_flames_owed -= 1.0
		var out: Vector3 = NecroFx.around(randf() * TAU) * _radius * sqrt(randf()) * 0.95
		SoulFlames.of(self).add(global_position + out, randf_range(0.25, 0.42), randf_range(0.3, 0.62), out * 0.08, 0.42)
