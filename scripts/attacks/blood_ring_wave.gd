class_name BloodRingWave
extends Node3D
## A ring of blood that runs outward from where it starts and wounds what
## it reaches, each enemy once. Made in code by Blood Rite and Offering:
##
##   BloodRingWave.release(player, place, 4.0, hit, heal_per_kill)
##
## With `returns` set on what release() gives back, it stops at its edge for a
## moment and rushes back in. It then hits those who ran in behind it (Double
## Beat).

const _TIME: float = 0.22
const _HOLD: float = 0.45
const _BACK_TIME: float = 0.3

static var _hoop: TorusMesh

var returns: bool = false

var _radius: float = 3.0
var _hit: HitInfo
var _heal_per_kill: float = 0.0
var _player: PlayerController
var _age: float = 0.0
var _cuts: CutOnce = CutOnce.new()
var _horde: HordeSim


static func release(player: PlayerController, place: Vector3, radius: float, hit: HitInfo, heal_per_kill: float = 0.0) -> BloodRingWave:
	var ring: BloodRingWave = BloodRingWave.new()
	ring._radius = radius
	ring._hit = hit
	ring._heal_per_kill = heal_per_kill
	ring._player = player
	Level.of(player).add_child(ring)
	ring.global_position = place
	BloodFx.burst(player, place, radius)
	return ring


func _physics_process(delta: float) -> void:
	if _horde == null:
		_horde = HordeSim.find(self)
	_age += delta
	if _age > _TIME:
		_run_back()
		return
	var reach: float = _radius * minf(_age / _TIME, 1.0)
	var alive: int = _horde.query_circle(global_position, reach).size()
	_cuts.ring(self, global_position, 0.0, reach, _hit)
	if _heal_per_kill > 0.0:
		var killed: int = alive - _horde.query_circle(global_position, reach).size()
		_player.blood.heal(killed * _heal_per_kill)
	if _age >= _TIME and not returns:
		queue_free()


func _run_back() -> void:
	var share: float = clampf((_age - _TIME - _HOLD) / _BACK_TIME, 0.0, 1.0)
	var reach: float = _radius * (1.0 - share * share)
	_show_hoop(reach)
	if share <= 0.0:
		return
	var alive: int = _horde.query_circle(global_position, _radius).size()
	for foe in LightningTargets.around(self, global_position, _radius):
		var away: Vector3 = RiftSpots.flat(foe.get_position() - global_position)
		if away.length() >= reach and not _cuts.was_cut(foe.get_key()):
			_cuts.spare(foe.get_key())
			foe.strike(_hit, -away.normalized())
	if _heal_per_kill > 0.0:
		_player.blood.heal((alive - _horde.query_circle(global_position, _radius).size()) * _heal_per_kill)
	if share >= 1.0:
		BloodFx.burst(self, global_position, _radius * 0.45)
		Sfx.play(&"cleave", -6.0)
		queue_free()


## The ring itself, low over the floor, while it waits and comes back.
func _show_hoop(reach: float) -> void:
	if get_child_count() == 0:
		if _hoop == null:
			_hoop = TorusMesh.new()
			_hoop.inner_radius = 0.95
			_hoop.outer_radius = 1.0
			_hoop.rings = 64
			_hoop.ring_segments = 6
		add_child(BloodLook.make_visual(_hoop, BloodLook.liquid(0.025, 0.0, 0.5)))
	var hoop: MeshInstance3D = get_child(0)
	hoop.position.y = 0.3 + 0.05 * sin(_age * 30.0)
	hoop.scale = Vector3(maxf(reach, 0.05), 3.0, maxf(reach, 0.05))
