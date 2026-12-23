extends Ability
## Martyr's Ring (Blood + Aegis). With enough enemies close and the barrier up,
## the player stands fast for a moment and takes every blow into the barrier.
## It cannot break in that time. Everyone who struck it is wounded. A jump ends
## it at once.
##
## Values read from the data file: damage, wounds, radius (how near is close),
## crowd (how many enemies it takes), time, cooldown.

const _FADE: float = 0.35

var _left: float = 0.0
var _strikers: Array[Foe] = []
var _keys: Dictionary = {}
var _thorns: MeshInstance3D

@onready var _walk: PlayerWalk = player.get_node("Walk")
@onready var _crowd: PlayerCrowdPush = player.get_node("CrowdPush")


func _ready() -> void:
	player.barrier.struck.connect(_on_struck)
	(player.get_node("Jump") as PlayerJump).jumped.connect(_on_jumped)


func _exit_tree() -> void:
	if _left > 0.0:
		_stand_fast(false)
		player.barrier.hold(0.0)
	if _thorns != null:
		_thorns.queue_free()


func is_standing() -> bool:
	return _left > 0.0


func _activate() -> bool:
	if get_parent() != player.loadout or is_standing() or not player.barrier.is_up() or not player.is_on_floor():
		return false
	if _count_close() < int(value("crowd", 5.0)):
		return false
	_left = value("time", 0.5)
	_strikers.clear()
	_keys.clear()
	# One tick longer: blows are told in the tick after they land.
	player.barrier.hold(_left + 0.05)
	_stand_fast(true)
	_show_thorns()
	BloodFx.ring(self, player.global_position, 1.8)
	Sfx.play(&"grasp", -4.0)
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_standing():
		return
	_left -= delta
	if _left <= 0.0:
		_finish()


func _stand_fast(is_fast: bool) -> void:
	_walk.is_rooted = is_fast
	if is_fast:
		_crowd.ignored_by[&"martyrs_ring"] = true
	else:
		_crowd.ignored_by.erase(&"martyrs_ring")


func _count_close() -> int:
	return LightningTargets.around(self, player.global_position, value("radius", 3.5)).size()


func _on_struck(blow: AegisBlow) -> void:
	if not is_standing() or blow.striker == null or _keys.has(blow.striker.get_key()):
		return
	_keys[blow.striker.get_key()] = true
	_strikers.append(blow.striker)


func _on_jumped() -> void:
	if is_standing():
		player.barrier.hold(0.0)
		_finish()


func _finish() -> void:
	_left = 0.0
	_stand_fast(false)
	var here: Vector3 = player.global_position
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 4.0)
	hit.wounds = int(value("wounds", 3.0))
	for foe in _strikers:
		if not foe.is_alive():
			continue
		var place: Vector3 = foe.get_position()
		var way: Vector3 = RiftSpots.flat(place - here).normalized()
		BloodFx.tendril(self, here + Vector3.UP * 1.1, place + Vector3.UP, 0.16)
		BloodFx.spray(self, place + Vector3.UP, way, 1.0)
		foe.strike(hit, way)
	if not _strikers.is_empty():
		GameEvents.camera_shake_requested.emit(0.25)
		Sfx.play(&"cleave", -4.0)
	_strikers.clear()


func _show_thorns() -> void:
	if _thorns == null:
		_thorns = BloodLook.make_visual(ThornLook.crown(16, 1.15, 0.6, 0.02), BloodLook.liquid(0.01, 0.0, 0.45))
		player.add_child(_thorns)
	_thorns.visible = true
	_thorns.scale = Vector3(0.7, 0.05, 0.7)
	var motion: Tween = _thorns.create_tween()
	motion.tween_property(_thorns, "scale", Vector3.ONE, 0.1)
	motion.tween_interval(value("time", 0.5))
	motion.tween_property(_thorns, "scale", Vector3(1.3, 0.02, 1.3), _FADE)
	motion.tween_callback(_thorns.hide)
