class_name Riposte
extends RefCounted
## Cleave with the Shatterguard Fusion. The blade is held ready for up to three
## seconds. The first blow on the player is answered with the cut, on whoever
## struck. Used by cleave.gd:
##
##   if not riposte.may_cut(self): return false      # still waiting
##   target = riposte.get_target()                   # INF: choose as usual
##   hit.finds_gap = riposte.is_on_tough

const WAIT: float = 3.0
## The blade stands behind the player's shoulder.
const _HELD: Vector3 = Vector3(0.55, 1.75, 0.2)

## True while the cut that lands now answers a tough enemy.
var is_on_tough: bool = false

var _owner: Ability
var _ready_until: int = 0
var _striker: Foe
var _blade: MeshInstance3D


func is_waiting() -> bool:
	return _ready_until > 0


func may_cut(cleave: Ability) -> bool:
	if _owner == null:
		_owner = cleave
		cleave.player.barrier.struck.connect(_on_struck)
		_blade = BarrierSteel.make_sword()
		_blade.visible = false
		cleave.add_child(_blade)
	if _striker != null:
		return true
	var now: int = Engine.get_physics_frames()
	if _ready_until == 0:
		_ready_until = now + int(WAIT * Engine.physics_ticks_per_second)
	_show_blade()
	return now >= _ready_until


## Ends the wait.
func get_target() -> Vector3:
	var struck_by: Foe = _striker
	_striker = null
	_ready_until = 0
	_blade.visible = false
	is_on_tough = false
	if struck_by == null or not struck_by.is_alive():
		return Vector3.INF
	is_on_tough = struck_by.get_boss() != null or HordeSim.find(_owner).is_agent_heavy(struck_by.get_index())
	SlashFlash.along(Level.of(_owner), (_owner.global_position + struck_by.get_position()) * 0.5 + Vector3.UP, struck_by.get_position() - _owner.global_position + Vector3.FORWARD * 0.001, _owner.global_position.distance_to(struck_by.get_position()), 0.07, Schools.School.AEGIS)
	return struck_by.get_position()


func _on_struck(blow: AegisBlow) -> void:
	if not is_waiting() or _striker != null or blow.striker == null or not _owner.is_on("riposte"):
		return
	_striker = blow.striker
	_owner.make_ready()


func _show_blade() -> void:
	if _blade.visible:
		return
	_blade.visible = true
	_blade.position = _HELD
	_blade.rotation = Vector3(0.9, 0.0, 0.35)
	_blade.scale = Vector3.ONE * 1.5
	SteelSparks.glint(_owner, _owner.global_position + _HELD, 0.8, 3.0)
