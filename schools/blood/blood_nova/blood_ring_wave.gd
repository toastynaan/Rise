class_name BloodRingWave
extends Node3D
## A ring of blood that runs outward from where it starts and wounds what
## it reaches, each enemy once. Made in code by Blood Nova and Offering:
##
##   BloodRingWave.release(player, place, 4.0, hit, heal_per_kill)
##
## With `returns` set on what release() gives back, it stops at its edge for a
## moment and rushes back in. It then hits those who ran in behind it (Double
## Beat).

const _TIME: float = 0.22
const _HOLD: float = 0.45
const _BACK_TIME: float = 0.3

var returns: bool = false

var _radius: float = 3.0
var _hit: HitInfo
var _heal_per_kill: float = 0.0
var _player: PlayerController
var _age: float = 0.0
var _cuts: CutOnce = CutOnce.new()
var _horde: HordeSim
var _wave: NovaWave


static func release(player: PlayerController, place: Vector3, radius: float, hit: HitInfo, heal_per_kill: float = 0.0) -> BloodRingWave:
	var ring: BloodRingWave = BloodRingWave.new()
	ring._radius = radius
	ring._hit = hit
	ring._heal_per_kill = heal_per_kill
	ring._player = player
	Level.of(player).add_child(ring)
	ring.global_position = place
	ring._wave = NovaWave.new()
	ring.add_child(ring._wave)
	BloodFx.ring(player, place, radius)
	return ring


func _physics_process(delta: float) -> void:
	if _horde == null:
		_horde = HordeSim.find(self)
	_age += delta
	if returns and _age > _TIME:
		_run_back()
		return
	var reach: float = _radius * minf(_age / _TIME, 1.0)
	var alive: int = _horde.query_circle(global_position, reach).size()
	_cuts.ring(self, global_position, 0.0, reach, _hit)
	if _heal_per_kill > 0.0:
		var killed: int = alive - _horde.query_circle(global_position, reach).size()
		_player.blood.heal(killed * _heal_per_kill)
	_wave.show_at(reach)
	if _age >= _TIME and not returns:
		_wave.break_up()
		queue_free()


func _run_back() -> void:
	var share: float = clampf((_age - _TIME - _HOLD) / _BACK_TIME, 0.0, 1.0)
	var reach: float = _radius * (1.0 - share * share)
	_wave.show_at(maxf(reach, 0.1))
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
		_wave.break_up()
		BloodFx.burst(self, global_position, _radius * 0.45)
		Sfx.play(&"cleave", -6.0)
		queue_free()

