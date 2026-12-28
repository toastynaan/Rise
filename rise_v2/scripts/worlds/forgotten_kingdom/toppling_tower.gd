class_name TopplingTower
extends RuinColumn
## Something tall that falls over when its foot is shot away: a watchtower, the
## statue of a king, or a column. It falls the way it was hit, crushes who
## stands there, and tears down what it lands on.
##
##   TopplingTower.raise_tower(world, Vector2(20, 4), Vector3(6, 18, 6), true)
##   TopplingTower.raise_king(world, Vector2(8, 4), 9.0, 0.0)
##   TopplingTower.raise_column(world, Vector2(3, 4), 7.0, 1.5)
##
## Its origin is the middle of its foot.

const _SHARE: float = 1.1
const _BREAKS: float = 24.0
const _DUST: Color = Color(0.86, 0.76, 0.60)
## A place along it every so many meters where it breaks what is below.
const _BLOW_EVERY: float = 3.4
## Only what is wider than this groans when it goes.
const _GREAT: float = 3.0

## It has come down. `end` is where its top lies.
signal came_down(end: Vector3)

var mesh: Mesh


static func raise_tower(world: WorldFloor, at: Vector2, size: Vector3, has_roof: bool) -> TopplingTower:
	return _raise(world, at, 0.0, size, KingdomShapes.get_tower(size.snapped(Vector3(0.4, 2.0, 0.4)), has_roof), 14)


## `yaw` is the way he looks. 0 is towards -Z.
static func raise_king(world: WorldFloor, at: Vector2, height: float, yaw: float) -> TopplingTower:
	var size: Vector3 = Vector3(height * 0.36, height, height * 0.36)
	return _raise(world, at, yaw, size, KingdomShapes.get_king(size), 8)


static func raise_column(world: WorldFloor, at: Vector2, height: float, width: float) -> TopplingTower:
	var size: Vector3 = Vector3(width, snappedf(height, 1.0), width)
	return _raise(world, at, 0.0, size, KingdomShapes.get_column(size, posmod(roundi(at.x + at.y), 3)), 3)


static func _raise(world: WorldFloor, at: Vector2, yaw: float, size_now: Vector3, look: Mesh, worth: int) -> TopplingTower:
	var tower: TopplingTower = TopplingTower.new()
	tower.size = size_now
	tower.mesh = look
	tower.find = worth
	return world.put(world.add(tower, "Tower"), at, yaw) as TopplingTower


func _build_chunk_meshes() -> void:
	_visual = MeshInstance3D.new()
	_visual.mesh = mesh
	add_child(_visual)


func _throw_pieces(origin: Vector3, force: float) -> void:
	super(origin, force)
	RockPieces.throw(self, global_position + Vector3.UP, size.x * 0.4, 6, _way * 4.0)
	if size.x > _GREAT:
		Sfx.play(&"boss_roar", -14.0)


func _land() -> void:
	_visual.visible = false
	var end: Vector3 = global_position + _way * size.y
	Crush.line(self, global_position + _way, end, size.x * 0.5 + 0.8, _SHARE, &"falling_tower", {}, 12.0)
	var blows: int = ceili(size.y / _BLOW_EVERY)
	for n in blows:
		var place: Vector3 = global_position + _way * size.y * (n + 1.0) / blows
		RockPieces.throw(self, place + Vector3.UP * 0.9, maxf(size.x * 0.36, 0.9), 4, _way * 5.0)
		ForestRemains.scatter(self, place, maxf(size.x * 1.3, 2.4), 5)
		DustClouds.puff(self, place + Vector3.UP, minf(1.0 + size.x * 0.3, 2.6), _DUST)
		Destruction.blast(get_tree(), place + Vector3.UP, maxf(size.x * 0.5, 1.2), _BREAKS)
	GameEvents.camera_shake_requested.emit(minf(0.15 + size.x * 0.08, 0.6))
	Sfx.play(&"land_hard")
	var orbs: XpOrbs = get_tree().get_first_node_in_group(XpOrbs.GROUP) as XpOrbs
	if orbs != null:
		orbs.add_burst(end, find, 6)
	came_down.emit(end)
