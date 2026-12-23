class_name BodyImpacts
extends Node
## Bodies that hurt the enemies they land on.
##
## Add as a child of Player, named "Impacts".
##
## A thrown or launched body follows a known arc, so nothing needs to track
## it. Whoever throws it works out where and when it lands and calls
## schedule(). When the time comes, this node hits that spot.
##
## Impact hits are always secondary, so a body killed by an impact never
## causes another impact.
##
## With the "sword_dominion" trait every landing is a cut, so it slices.

## More than this many waiting impacts and new ones are dropped.
@export var max_pending: int = 60

var _positions: Array[Vector3] = []
var _delays: Array[float] = []
var _hits: Array[HitInfo] = []
var _radii: Array[float] = []

@onready var _traits: PlayerTraits = $"../Traits"


## Books a hit at `position` after `delay` seconds.
func schedule(position: Vector3, delay: float, hit: HitInfo, radius: float) -> void:
	if _positions.size() >= max_pending:
		return
	hit.is_secondary = true
	if _traits.has(&"sword_dominion"):
		hit.kind = HitInfo.Kind.CUT
		# What a body slices is not thrown.
		hit.throws = false
		hit.cut_height = SliceRules.random_cut_height()
	_positions.append(position)
	_delays.append(delay)
	_hits.append(hit)
	_radii.append(radius)


func _physics_process(delta: float) -> void:
	for index in range(_positions.size() - 1, -1, -1):
		_delays[index] -= delta
		if _delays[index] > 0.0:
			continue
		_land(_positions[index], _hits[index], _radii[index])
		_positions.remove_at(index)
		_delays.remove_at(index)
		_hits.remove_at(index)
		_radii.remove_at(index)


func _land(position: Vector3, hit: HitInfo, radius: float) -> void:
	Hits.circle(self, position, radius, hit)
	# A heavy enough body goes through a breakable wall.
	Destruction.blast(get_tree(), position, radius, hit.force)
	if hit.school == Schools.School.FORCE:
		ForceFx.burst(self, position, radius)
	else:
		BlastRing.spawn(Level.of(self), position, radius)
	DustClouds.puff(self, position + Vector3.UP * 0.2, clampf(radius * 0.4, 0.5, 1.6))
	Sfx.play(&"impact")
