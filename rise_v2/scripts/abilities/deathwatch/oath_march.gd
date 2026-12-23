class_name OathMarch
extends Node3D
## The row of Break the Oath. The dead lock their shields in front of the player
## and march. They push light enemies ahead of them, then plant themselves as
## shield-bearers. Made by DeathwatchRule, which sets the values.

const LENGTH: float = 10.0
const _SPEED: float = 8.5
const _MOST_PUSHED: int = 30
const _SPACING: float = 0.95
const _START: float = 1.5
const _SETTLE: float = 0.18
const _WORTH: float = 1.6
const _TOSS: float = 9.0
const _HEAVY_PUSH: float = 7.0

var rule: DeathwatchRule
var row: Array[Summon] = []
var way: Vector3 = Vector3.FORWARD

## Enemies it has gathered up.
var pushed: Array[int] = []

var _age: float = 0.0
var _walked: float = 0.0
var _middle: Vector3
var _struck: Dictionary = {}
var _shields: Array[MeshInstance3D] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_middle = rule.player.global_position + way * _START
	for n in row.size():
		var summon: Summon = row[n]
		GraveFlash.spawn(self, summon.position, 1.2, 0.4)
		summon.is_led = true
		summon.set_state(Summon.State.STANDING)
		summon.march_to = Vector3.INF
		summon.position = _get_slot(n)
		summon.previous_position = summon.position
		summon.face(way)
		rule.army.bones.dirt(summon.position, 4, 3.0)
		var shield: MeshInstance3D = SoulLook.show(AegisLook.tower(), AegisLook.light())
		add_child(shield)
		_shields.append(shield)
	Sfx.play(&"raise", -3.0)


func _exit_tree() -> void:
	_let_go(0.0)
	for summon in row:
		summon.is_led = false


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > _SETTLE:
		var step: float = minf(_SPEED * delta, LENGTH - _walked)
		_walked += step
		_middle += way * step
		_gather()
		_carry()
	for n in row.size():
		_lead(n)
	if _walked >= LENGTH - 0.001:
		_plant()


func _lead(n: int) -> void:
	var summon: Summon = row[n]
	if not summon.is_alive() or not rule.army.summons.has(summon):
		_shields[n].visible = false
		return
	var slot: Vector3 = _get_slot(n)
	if rule.horde.nav.is_walkable_at(slot):
		summon.position = slot
	summon.goal = summon.position
	summon.face(way)
	summon.walk_phase += _SPEED / Engine.physics_ticks_per_second * 2.0
	_shields[n].global_transform = SoulLook.aim(summon.position + way * 0.62 + Vector3.UP * 0.95, way, Vector3(1.75, 1.75, 1.75) * minf(_age / _SETTLE + 0.05, 1.0))


func _get_slot(n: int) -> Vector3:
	var place: Vector3 = _middle + way.cross(Vector3.UP) * (n - (row.size() - 1) * 0.5) * _SPACING
	return RiftSpots.on_floor(rule.horde, place)


## Light enemies come along. Heavy ones and bosses are struck once.
func _gather() -> void:
	var half: Vector3 = way.cross(Vector3.UP) * row.size() * _SPACING * 0.5
	var front: Vector3 = _middle + way * 0.9
	var hit: HitInfo = rule.make_hit(rule.aegis.get_answer_damage() * _WORTH, 3.0)
	for foe in LightningTargets.along(self, front - half, front + half, 0.8, _struck):
		var index: int = foe.get_index()
		if index != -1 and not rule.horde.is_agent_heavy(index) and pushed.size() < _MOST_PUSHED:
			pushed.append(foe.get_key())
			continue
		foe.strike(hit, way)
		index = foe.get_index()
		if index != -1:
			rule.horde.agents.knock_x[index] = way.x * _HEAVY_PUSH
			rule.horde.agents.knock_z[index] = way.z * _HEAVY_PUSH


func _carry() -> void:
	var columns: int = maxi(row.size() * 2, 4)
	for n in pushed.size():
		var index: int = rule.horde.agents.find(pushed[n])
		if index == -1:
			continue
		@warning_ignore("integer_division")
		var line: int = n / columns
		var side: Vector3 = way.cross(Vector3.UP) * ((n % columns) - (columns - 1) * 0.5) * _SPACING * 0.5
		var slot: Vector3 = _middle + side + way * (1.25 + line * 0.5)
		slot.y = rule.horde.nav.height_at(slot) + 0.12 + 0.1 * (n % 3)
		if rule.horde.nav.is_walkable_at(slot):
			rule.horde.bodies.carry(index, slot, _SPEED * 2.0)


func _plant() -> void:
	set_physics_process(false)
	_let_go(_TOSS)
	for summon in row:
		summon.is_led = false
		if summon.is_up() and rule.barrier.is_broken():
			rule.bearers.plant(summon)
	row.clear()
	AegisFx.ring(self, _middle, 3.0)
	DustClouds.puff(self, _middle + way, 1.4)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"impact", -4.0)
	queue_free()


func _let_go(speed: float) -> void:
	if not is_instance_valid(rule) or not is_instance_valid(rule.horde):
		return
	var hit: HitInfo = rule.make_hit(rule.aegis.get_answer_damage() * _WORTH, 3.0)
	for serial in pushed:
		var index: int = rule.horde.agents.find(serial)
		if index == -1:
			continue
		if speed <= 0.0:
			rule.horde.bodies.set_on_floor(index)
			continue
		rule.horde.damage_agent(index, hit, way)
		if rule.horde.agents.healths[index] > 0.0:
			rule.horde.bodies.toss(index, way * speed * randf_range(0.8, 1.1) + Vector3.UP * randf_range(3.0, 5.0), hit.damage * 0.5, DeathwatchRule.SOURCE)
	pushed.clear()
