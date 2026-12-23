class_name CrushLater
extends Node3D
## Space that closes on a place a few ticks from now. For heaps of enemies
## that have just been put there: the swarm finds them from the next tick on.
##
##   CrushLater.book(self, place, 3.0, hit)
##
## `tough_hit` is what heavy enemies and bosses take instead, if it is given.

const _TICKS: int = 5

var _left: int = _TICKS
var _radius: float
var _hit: HitInfo
var _tough_hit: HitInfo


static func book(source: Node, place: Vector3, radius: float, hit: HitInfo, tough_hit: HitInfo = null, ticks: int = _TICKS) -> void:
	var crush: CrushLater = CrushLater.new()
	crush._radius = radius
	crush._hit = hit
	crush._tough_hit = tough_hit
	crush._left = ticks
	Level.of(source).add_child(crush)
	crush.global_position = place


func _physics_process(_delta: float) -> void:
	_left -= 1
	if _left > 0:
		return
	if _tough_hit == null:
		Hits.circle(self, global_position, _radius, _hit)
	else:
		_strike_apart()
	VoidFx.implode(self, global_position, _radius)
	Sfx.play(&"blast", -3.0)
	queue_free()


func _strike_apart() -> void:
	var horde: HordeSim = HordeSim.find(self)
	for index in horde.query_circle(global_position, _radius):
		var away: Vector3 = RiftSpots.flat(horde.agents.positions[index] - global_position).normalized()
		horde.damage_agent(index, _tough_hit if horde.is_agent_heavy(index) else _hit, away)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= _radius + enemy.radius:
			enemy.take_hit(_tough_hit, RiftSpots.flat(enemy.global_position - global_position).normalized())
