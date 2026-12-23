class_name Drumroll
extends Node3D
## Drumroll, Spirit Fists with the Heartbeat Fusion. The fists do not fly at
## once. They wait in a circle around the player, and each beat of the heart
## sends one out. Made by Spirit Fists as its own child, which calls add().

const STRENGTH: float = 2.0
const _MOST_SHOWN: int = 12
const _OUT: float = 1.45
const _HEIGHT: float = 1.35
const _SPIN: float = 0.7

## Spirit Fists itself. It has send_from().
var ability: Ability
var waiting: int = 0

var _rule: HeartbeatRule
var _angle: float = 0.0
var _pulse: float = 0.0
var _fists: Array[MeshInstance3D] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	var look: ShaderMaterial = KiLook.ghost(0.25)
	for n in _MOST_SHOWN:
		var fist: MeshInstance3D = SoulLook.show(KiLook.fist(), look)
		fist.hide()
		add_child(fist)
		_fists.append(fist)


## More fists join the circle. False if it is full.
func add(count: int) -> bool:
	var most: int = mini(int(ability.value("drumroll")), _MOST_SHOWN)
	if waiting >= most:
		return false
	waiting = mini(waiting + count, most)
	return true


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_rule):
		_rule = HeartbeatRule.find(self)
		if _rule != null:
			_rule.beat.connect(_on_beat)


func _on_beat() -> void:
	_pulse = 1.0
	if waiting > 0 and ability.is_on("drumroll") and ability.send_from(_get_spot(waiting - 1), STRENGTH):
		waiting -= 1


func _process(delta: float) -> void:
	_angle += _SPIN * delta
	_pulse = maxf(_pulse - delta * 4.0, 0.0)
	for n in _fists.size():
		_fists[n].visible = n < waiting
		if n < waiting:
			var spot: Vector3 = _get_spot(n)
			_fists[n].global_transform = SoulLook.aim(spot, RiftSpots.flat(spot - ability.player.get_global_transform_interpolated().origin), Vector3.ONE * (1.0 + 0.25 * _pulse))


func _get_spot(n: int) -> Vector3:
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, _angle + TAU * n / maxf(waiting, 1.0))
	return ability.player.get_global_transform_interpolated().origin + way * (_OUT + 0.2 * _pulse) + Vector3.UP * _HEIGHT
