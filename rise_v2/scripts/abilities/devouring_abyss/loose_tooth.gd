class_name LooseTooth
extends Node3D
## Loose Tooth, what Void Orb becomes with the Devouring Abyss: a small hole
## that stays for four seconds where the orb implodes. It does what the big
## one does. When the big one reaches it, the two become one at full width.
## There is one at a time.

const GROUP: String = "loose_tooth"
const RADIUS: float = 0.95
const _TIME: float = 4.0
const _FADE: float = 0.3
const _TOUCH_TICKS: int = 4
const _MEET: float = 0.4

var _age: float = 0.0
var _tick: int = 0
var _view: AbyssView


static func open(source: Node, place: Vector3) -> void:
	if AbyssRule.get_hole(source) == null:
		return
	for other in source.get_tree().get_nodes_in_group(GROUP):
		other.queue_free()
	var tooth: LooseTooth = LooseTooth.new()
	Level.of(source).add_child(tooth)
	tooth.global_position = place


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_view = AbyssView.new()
	add_child(_view)


func _physics_process(delta: float) -> void:
	_age += delta
	_tick += 1
	var rule: AbyssRule = AbyssRule.find(self)
	if rule == null or not is_instance_valid(rule.hole) or _age >= _TIME:
		queue_free()
		return
	if RiftSpots.flat_distance(global_position, rule.hole.global_position) <= rule.hole.radius + RADIUS + _MEET:
		_join(rule.hole)
	elif _tick % _TOUCH_TICKS == 0:
		rule.touch(global_position, RADIUS)


func _join(hole: HungryHole) -> void:
	hole.fill_up()
	VoidFx.implode(self, global_position, HungryHole.WIDE + 1.0)
	SoulFx.ring(self, hole.global_position, HungryHole.WIDE + 1.0)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"breach", -9.0)
	queue_free()


func _process(_delta: float) -> void:
	_view.show_hole(RADIUS, clampf(minf(_age, _TIME - _age) / _FADE, 0.0, 1.0), 0.35)
