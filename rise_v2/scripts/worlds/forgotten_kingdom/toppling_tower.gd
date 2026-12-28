class_name TopplingTower
extends RuinColumn
## Something very tall that falls over when its foot is shot away: a
## watchtower, or the statue of a king. It falls the way it was hit, crushes
## who stands there, and tears down the houses it lands on.
##
##   var tower: TopplingTower = TopplingTower.new()
##   tower.size = Vector3(6, 18, 6)
##   tower.mesh = KingdomShapes.get_tower(tower.size, true)
##
## Its origin is the middle of its foot.

const _SHARE: float = 1.1
const _BREAKS: float = 24.0
const _DUST: Color = Color(0.86, 0.76, 0.60)
## A place along it every so many meters where it breaks what is below.
const _BLOW_EVERY: float = 3.4

## It has come down. `end` is where its top lies.
signal came_down(end: Vector3)

var mesh: Mesh


func _build_chunk_meshes() -> void:
	_visual = MeshInstance3D.new()
	_visual.mesh = mesh
	add_child(_visual)


func _throw_pieces(origin: Vector3, force: float) -> void:
	super(origin, force)
	RockPieces.throw(self, global_position + Vector3.UP, size.x * 0.4, 8, _way * 4.0)
	Sfx.play(&"boss_roar", -14.0)


func _land() -> void:
	_visual.visible = false
	var end: Vector3 = global_position + _way * size.y
	Crush.line(self, global_position + _way, end, size.x * 0.5 + 0.8, _SHARE, &"falling_tower", {}, 12.0)
	var blows: int = ceili(size.y / _BLOW_EVERY)
	for n in blows:
		var place: Vector3 = global_position + _way * size.y * (n + 1.0) / blows
		RockPieces.throw(self, place + Vector3.UP * 0.9, size.x * 0.36, 4, _way * 5.0)
		ForestRemains.scatter(self, place, size.x * 1.3, 6)
		DustClouds.puff(self, place + Vector3.UP, 2.6, _DUST)
		Destruction.blast(get_tree(), place + Vector3.UP, size.x * 0.5, _BREAKS)
	GameEvents.camera_shake_requested.emit(0.6)
	Sfx.play(&"land_hard")
	var orbs: XpOrbs = get_tree().get_first_node_in_group(XpOrbs.GROUP) as XpOrbs
	if orbs != null:
		orbs.add_burst(end, find, 6)
	came_down.emit(end)
