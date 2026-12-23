class_name IceOpens
extends Node3D
## Statues of ice that split down the middle, one shortly after the other.
## A dead soldier steps out of each. Made by The Ice Opens.

const SOURCE: StringName = &"the_ice_opens"
const _GAP: float = 0.07
const _FALL_TIME: float = 0.75
const _SHELL: Vector3 = Vector3(0.5, 1.9, 0.55)
const _CAPACITY: int = 24


## The two halves of one statue.
class Shell:
	var place: Vector3
	var side: Vector3
	var age: float = 0.0
	var look_seed: float = randf()


var serials: Array[int] = []
## How long the soldiers fight.
var seconds: float = 8.0

var _horde: HordeSim
var _shells: Array[Shell] = []
var _wait: float = 0.0
var _batch: MultiMesh


func release(source: Node) -> void:
	_horde = HordeSim.find(source)
	Level.of(source).add_child(self)
	Sfx.play(&"spell", -3.0)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_batch = PooledBatch.add_to(self, FrostLook.get_chunk(), FrostLook.ice(), _CAPACITY, true)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 and not serials.is_empty():
		_wait = _GAP
		_open(_horde.agents.find(serials.pop_back()))
	for n in range(_shells.size() - 1, -1, -1):
		_shells[n].age += delta
		if _shells[n].age >= _FALL_TIME:
			_shells.remove_at(n)
	if serials.is_empty() and _shells.is_empty():
		queue_free()


func _open(index: int) -> void:
	if index == -1 or _horde.agents.healths[index] <= 0.0:
		return
	var place: Vector3 = _horde.agents.positions[index]
	var yaw: float = _horde.agents.yaws[index]
	var hit: HitInfo = HitInfo.new()
	hit.damage = _horde.agents.healths[index] * 3.0 + 1.0
	hit.school = Schools.School.NECROMANCY
	hit.source = SOURCE
	hit.is_secondary = true
	_horde.damage_agent(index, hit, Vector3.ZERO)
	var shell: Shell = Shell.new()
	shell.place = Vector3(place.x, _horde.nav.height_at(place), place.z)
	shell.side = Vector3.RIGHT.rotated(Vector3.UP, yaw)
	_shells.append(shell)
	FrostFx.ring(self, shell.place, 1.5)
	FrostFx.chips(self, place + Vector3.UP)
	Sfx.play(&"impact", -7.0)
	var plates: IcePlates = IcePlates.of(self)
	if plates == null:
		return
	var soldier: Summon = plates.step_out(shell.place, seconds, SOURCE)
	if soldier != null:
		soldier.yaw = yaw


## Each half tips over to its own side and sinks away.
func _process(_delta: float) -> void:
	var shown: int = 0
	for shell in _shells:
		var share: float = shell.age / _FALL_TIME
		for hand: float in [-1.0, 1.0]:
			if shown >= _CAPACITY:
				break
			var tip: float = minf(share * share * 1.9, 1.0) * PI * 0.5
			var turn: Basis = Basis(shell.side.cross(Vector3.UP).normalized(), -tip * hand)
			var size: Vector3 = _SHELL * (1.0 - smoothstep(0.7, 1.0, share))
			var foot: Vector3 = shell.place + shell.side * hand * (0.2 + share * 0.45)
			var at: Transform3D = Transform3D(turn, foot + turn.y * 0.9)
			at.basis = at.basis * Basis(Vector3.UP, atan2(shell.side.z, shell.side.x) * -1.0).scaled_local(size.max(Vector3.ONE * 0.01))
			_batch.set_instance_transform(shown, at)
			_batch.set_instance_color(shown, FrostLook.TINT)
			_batch.set_instance_custom_data(shown, Color(shell.look_seed + hand, 0.8 * (1.0 - share), 0.0, 0.0))
			shown += 1
	_batch.visible_instance_count = shown
