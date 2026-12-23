extends TraitRule
## The Long Yard, the Voidheart's Mythic step. The last 4 m around the player
## are three times as long for enemies: whatever brings one closer, it only
## gets a third of the way. Bosses cross them at two thirds speed. Made by
## VoidRules.

const _REACH: float = 4.0
const _SHARE: float = 1.0 / 3.0
const _BOSS_PACE: float = 0.667

var _look: MeshInstance3D


func _on_horde_ready() -> void:
	horde.status.rift.settlers.append(_stretch)
	_look = VoidLook.make_floor(0.12, -0.25)
	VoidLook.set_value(_look, &"fade", 0.4)
	_look.scale = Vector3(_REACH, 1.0, _REACH)
	_look.position.y = 0.07
	player.add_child(_look)


func _end() -> void:
	horde.status.rift.settlers.erase(_stretch)
	for enemy in Hits.get_big_enemies(horde):
		enemy.status.rift_pace = 1.0
	if is_instance_valid(_look):
		_look.queue_free()


func _step(_delta: float) -> void:
	for enemy in Hits.get_big_enemies(self):
		var is_near: bool = enemy.get_flat_distance_to(player.global_position) <= _REACH + enemy.radius
		enemy.status.rift_pace = _BOSS_PACE if is_near else 1.0


## Takes back two thirds of every step inward.
func _stretch(_delta: float) -> void:
	var agents: HordeAgents = horde.agents
	var rift: RiftRules = horde.status.rift
	var origin: Vector3 = player.global_position
	for index in horde.query_circle(origin, _REACH + 0.3):
		if rift.is_folding(index) or agents.body_flags[index] & HordeSteering.IN_AIR:
			continue
		var place: Vector3 = agents.positions[index]
		var out: Vector3 = RiftSpots.flat(place - origin)
		var distance: float = out.length()
		var gained: float = RiftSpots.flat_distance(agents.previous_positions[index], origin) - distance
		if gained <= 0.0 or distance > _REACH or distance < 0.05:
			continue
		place += out / distance * gained * (1.0 - _SHARE)
		if horde.nav.is_walkable_at(place) and horde.nav.cell_at(place) != -1:
			agents.positions[index] = Vector3(place.x, agents.positions[index].y, place.z)
