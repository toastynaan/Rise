class_name PathCut
extends Node3D
## The Way You Came, the Mythic step of the Empty Sword line. A cut runs back
## along the path the player has just run, corners and all, and cuts everyone
## on it once.
##
##   PathCut.follow(self, path, hit)   oldest point first

const _HALF_WIDTH: float = 1.1
const _POINTS_PER_TICK: int = 2
const _HEIGHT: Vector3 = Vector3(0.0, 1.0, 0.0)

var hit: HitInfo
var path: PackedVector3Array

var _cuts: CutOnce = CutOnce.new()
var _next: int = 0


static func follow(source: Node, run: PackedVector3Array, cut: HitInfo) -> void:
	if run.size() < 2:
		return
	var made: PathCut = PathCut.new()
	made.hit = cut
	made.path = run.duplicate()
	made.path.reverse()
	Level.of(source).add_child(made)


func _physics_process(_delta: float) -> void:
	for n in _POINTS_PER_TICK:
		if _next >= path.size() - 1:
			queue_free()
			return
		_cut_piece(path[_next], path[_next + 1])
		_next += 1


func _cut_piece(from: Vector3, to: Vector3) -> void:
	var way: Vector3 = RiftSpots.flat(to - from)
	if way.length() < 0.05:
		return
	_cuts.strip(self, from, to, _HALF_WIDTH, hit, way.normalized())
	SlashFlash.along(Level.of(self), (from + to) * 0.5 + _HEIGHT, to - from, way.length() * 2.2, 0.1, Schools.School.KI)
	if _next % 4 == 0:
		SteelSparks.fire(self, to, -way.normalized())
