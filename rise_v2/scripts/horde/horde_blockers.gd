class_name HordeBlockers
extends RefCounted
## Solid things standing in the swarm that enemies must walk around. The
## player's summons use it to hold a front line.
##
## Owned by HordeSim (`horde.blockers`). Whoever owns a Blocker adds it to
## `list`, moves it, and takes it out again. Every tick each blocker
## pushes the enemies out of itself and a little to the side, so a crowd
## parts around it. It also writes down which enemies touch it, so its
## owner needs no search of its own.
##
## The path of the swarm never changes. Only bodies in the way matter.

class Blocker:
	extends RefCounted
	var position: Vector3
	var radius: float = 0.35
	## Extra radius while it braces, so that a row of blockers has no gaps.
	var brace: float = 0.0
	## The enemies touching it since the last horde tick. They stay valid
	## until the next one. Some may have died: check their health.
	var touching: PackedInt32Array = PackedInt32Array()

## Closer than this to the edge counts as touching, in meters.
const _TOUCH: float = 0.3
## Share of an overlap put right each tick. HordeSteering applies half.
const _FIRMNESS: float = 1.7
## How fast a blocked enemy slides around, in meters a tick. Doubled for
## the same reason.
const _SLIDE: float = 0.05
const _LARGEST_ENEMY: float = 0.7
const _HEIGHT_LIMIT: float = 1.6

var list: Array[Blocker] = []


## Adds the pushes to those of HordeSeparation. `player` is where the
## crowd is heading.
func step(agents: HordeAgents, grid: HordeGrid, nav: NavGrid, separation: HordeSeparation, player: Vector3) -> void:
	if list.is_empty():
		return
	var positions: PackedVector3Array = agents.positions
	var radii: PackedFloat32Array = agents.radii
	var flags: PackedInt32Array = agents.body_flags
	var heads: PackedInt32Array = grid.heads
	var nexts: PackedInt32Array = grid.nexts
	var push_x: PackedFloat32Array = separation.push_x
	var push_z: PackedFloat32Array = separation.push_z
	var inverse_cell: float = 1.0 / nav.cell_size
	var width: int = nav.width

	for blocker in list:
		blocker.touching.clear()
		var place: Vector3 = blocker.position
		var solid: float = blocker.radius + blocker.brace
		var search: float = solid + _LARGEST_ENEMY + _TOUCH
		var low_x: int = maxi(int((place.x - search - nav.origin.x) * inverse_cell), 0)
		var high_x: int = mini(int((place.x + search - nav.origin.x) * inverse_cell), width - 1)
		var low_z: int = maxi(int((place.z - search - nav.origin.z) * inverse_cell), 0)
		var high_z: int = mini(int((place.z + search - nav.origin.z) * inverse_cell), nav.depth - 1)
		for cell_z in range(low_z, high_z + 1):
			for cell_x in range(low_x, high_x + 1):
				var i: int = heads[cell_z * width + cell_x]
				while i != -1:
					var enemy: Vector3 = positions[i]
					var x: float = enemy.x - place.x
					var z: float = enemy.z - place.z
					var reach: float = solid + radii[i]
					var gap: float = x * x + z * z
					if gap < (reach + _TOUCH) * (reach + _TOUCH) and flags[i] & HordeSteering.IN_AIR == 0 and absf(enemy.y - place.y) < _HEIGHT_LIMIT:
						blocker.touching.append(i)
						if gap < reach * reach:
							var distance: float = sqrt(maxf(gap, 0.0001))
							x /= distance
							z /= distance
							var share: float = (reach - distance) * _FIRMNESS
							# Slide toward the side that leads to the player.
							var slide: float = _SLIDE
							if blocker.brace > 0.0:
								slide = 0.0
							elif z * (player.x - enemy.x) - x * (player.z - enemy.z) < 0.0:
								slide = -_SLIDE
							push_x[i] += x * share + z * slide
							push_z[i] += z * share - x * slide
					i = nexts[i]
