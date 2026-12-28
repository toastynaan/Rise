class_name VoidEdge
extends Node
## Keeps everyone but the player from walking off an island. The player's own
## fall is the business of WorldHazard.
##
## NavGrid reads the last cell of a high island as a steep slope, because the
## ground falls away inside it. Here those cells become void, exactly where the
## land is no longer drawn. And a boss or a rival who falls is put back.

const _CHECK_EVERY: int = 10
## A fall costs this share of their health.
const _HARM: float = 0.06
const _LOST_BELOW: float = -1.0

var shape: WorldShape

var _nav: NavGrid
## The last safe place of every big enemy, by its instance id.
var _safe: Dictionary[int, Vector3] = {}
var _rim: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	for z in WorldShape.POINTS - 1:
		for x in WorldShape.POINTS - 1:
			var n: int = z * WorldShape.POINTS + x
			var deep: int = shape.pits[n] + shape.pits[n + 1] + shape.pits[n + WorldShape.POINTS] + shape.pits[n + WorldShape.POINTS + 1]
			if deep > 0 and deep < 4:
				_rim.append(z * (WorldShape.POINTS - 1) + x)
	_connect.call_deferred()


func _physics_process(_delta: float) -> void:
	if _nav == null or not _nav.is_built or Engine.get_physics_frames() % _CHECK_EVERY != 0:
		return
	for enemy in Hits.get_big_enemies(self):
		_watch(enemy)


func _connect() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	_nav = horde.nav
	_nav.changed.connect(_close_rim)
	if _nav.is_built:
		_close_rim()


func _close_rim() -> void:
	for cell in _rim:
		_nav.walkable[cell] = 0
		_nav.water[cell] = 1
		_nav.bare[cell] = 0
		_nav.heights[cell] = WorldShape.BOTTOM


func _watch(enemy: BigEnemy) -> void:
	var key: int = enemy.get_instance_id()
	var place: Vector3 = enemy.global_position
	if place.y > _LOST_BELOW:
		if enemy.is_on_floor() and _nav.is_walkable_at(place):
			_safe[key] = place
		return
	if not _safe.has(key):
		return
	enemy.global_position = _safe[key] + Vector3.UP * 0.3
	enemy.velocity = Vector3.ZERO
	enemy.reset_physics_interpolation()
	BlastRing.spawn(Level.of(self), _safe[key], 4.0, AstralLook.CYAN)
	enemy.health.take_damage(enemy.health.max_health * _HARM)
