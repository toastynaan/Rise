class_name StuckShards
extends Node3D
## Shards of Soul Shards that stick in tough enemies. When enough are in one
## they tear out together. All in one batch.

const _GROUP: String = "stuck_shards"
const _MOST: int = 60
const _TIME: float = 12.0


class Host:
	var foe: Foe
	var count: int = 0
	var left: float = _TIME
	var damage: float = 0.0


var _hosts: Dictionary = {}
var _batch: MultiMesh


static func of(source: Node) -> StuckShards:
	var stuck: StuckShards = source.get_tree().get_first_node_in_group(_GROUP) as StuckShards
	if stuck == null:
		stuck = StuckShards.new()
		Level.of(source).add_child(stuck)
	return stuck


func stick(foe: Foe, hit: HitInfo, needed: int, share: float) -> void:
	var host: Host = _hosts.get(foe.get_key())
	if host == null:
		host = Host.new()
		host.foe = foe
		_hosts[foe.get_key()] = host
	host.count += 1
	host.left = _TIME
	host.damage += hit.damage
	if host.count < needed:
		return
	_hosts.erase(foe.get_key())
	var tear: HitInfo = PortalShots.copy_hit(hit, 1.0)
	tear.damage = host.damage * share
	foe.strike(tear, Vector3.ZERO)
	SoulFx.bite(self, foe.get_position(), 1.5)
	SoulFx.ring(self, foe.get_position(), 2.4)
	Sfx.play(&"impact", -4.0)


func get_count(foe: Foe) -> int:
	return (_hosts[foe.get_key()] as Host).count if _hosts.has(foe.get_key()) else 0


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_batch = PooledBatch.add_to(self, SoulLook.shard(), SoulLook.wisp_material(), _MOST, false)


func _physics_process(delta: float) -> void:
	for key: int in _hosts.keys():
		var host: Host = _hosts[key]
		host.left -= delta
		if host.left <= 0.0 or not host.foe.is_alive():
			_hosts.erase(key)


func _process(_delta: float) -> void:
	var shown: int = 0
	for key: int in _hosts:
		var host: Host = _hosts[key]
		var place: Vector3 = host.foe.get_position()
		var size: float = _get_size(host.foe)
		for n in host.count:
			if shown >= _MOST:
				break
			var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, n * 2.4 + key)
			var at: Vector3 = place + (Vector3.UP * (1.05 + 0.2 * (n % 3)) - way * 0.45) * size
			_batch.set_instance_transform(shown, SoulLook.aim(at, way + Vector3.DOWN * 0.35, Vector3.ONE * 1.35 * size))
			_batch.set_instance_color(shown, SoulLook.TINT)
			_batch.set_instance_custom_data(shown, Color(0.0, 1.0, 0.0, 0.0))
			shown += 1
	_batch.visible_instance_count = shown


func _get_size(foe: Foe) -> float:
	if foe.get_boss() != null:
		return foe.get_boss().body_scale
	var horde: HordeSim = HordeSim.find(self)
	return horde.enemy_types[horde.agents.type_ids[foe.get_index()]].body_scale if foe.get_index() != -1 else 1.0
