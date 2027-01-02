class_name PoolGrave
extends Node3D
## Red Grave, what Blood Pool becomes with Bloodbound: warriors climb out of the pool
## for the enemies that die in it. blood_pool.gd counts the dead.
##
## A child of the BloodPoolZone, which adds it.

## Called for each enemy that dies in the pool. True means that a warrior climbs out.
var on_drowned: Callable

var _owed: int = 0
var _zone: BloodPoolZone


func _ready() -> void:
	_zone = get_parent() as BloodPoolZone
	HordeSim.find(self).agent_killed.connect(_on_killed)


func _physics_process(_delta: float) -> void:
	if _owed > 0:
		_raise_warrior()


func _on_killed(death: DeathInfo) -> void:
	if not _zone.is_open() or (death.position - global_position).slide(Vector3.UP).length() > _zone.radius:
		return
	BloodFx.tendril(self, death.position + Vector3.UP * death.body_scale, global_position + Vector3.UP * 0.1, 0.12)
	if on_drowned.call():
		_owed += 1


## One warrior climbs out of the middle, red from head to foot. With 36
## standing nobody does.
func _raise_warrior() -> void:
	_owed -= 1
	var army: ArmySim = ArmySim.find(self)
	if army == null:
		return
	var spot: Vector3 = global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * _zone.radius * 0.3
	var warrior: Summon = army.raise(ArmySim.Unit.WARRIOR, spot)
	if warrior == null:
		return
	warrior.look = SummonLooks.Look.THRALL
	BloodFx.burst(self, warrior.position, 1.8)
	for n in 5:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 5.0)
		BloodFx.tendril(self, warrior.position + way * _zone.radius * 0.8 + Vector3.UP * 0.1, warrior.position + Vector3.UP * 1.3, 0.13)
