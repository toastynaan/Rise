extends TrophyPower
## War Drum. More enemies: each one adds a tenth of what the floor sends, on
## top of the floor's own crowd.

const _SHARE: float = 0.1

var _owed: float = 0.0


func _physics_process(delta: float) -> void:
	var horde: HordeSim = HordeSim.find(player)
	if count == 0 or horde == null or not horde.is_running():
		return
	var spawner: HordeSpawner = horde.get_node_or_null("Spawner") as HordeSpawner
	if spawner == null or horde.get_count() >= spawner.target_count * (1.0 + _SHARE * count):
		return
	_owed += spawner.spawn_rate * _SHARE * count * delta
	while _owed >= 1.0:
		_owed -= 1.0
		_add_enemy(horde, spawner)


func _add_enemy(horde: HordeSim, spawner: HordeSpawner) -> void:
	var spot: Vector3 = spawner.find_spot()
	if spot.is_finite():
		horde.spawn(spawner.pick_type(), spot)
