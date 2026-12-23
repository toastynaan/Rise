class_name HordeSeparation
extends RefCounted
## Works out how far each enemy must move to stop overlapping its
## neighbours. This is what makes the horde a crowd and not a single blob.
##
## Each pair of enemies is checked once. An enemy looks at the others in
## its own cell and in four of the eight cells around it. The enemies in
## the other four cells look back at it, so no pair is missed.
##
## A body with a radius below zero is in nobody's way. See OutOfBodyRule.
##
## Owned by HordeSim. HordeSteering applies the result.

## Own cell, east, south-west, south, south-east.
const _CELL_X: Array[int] = [0, 1, -1, 0, 1]
const _CELL_Z: Array[int] = [0, 0, 1, 1, 1]
## Enemies further apart in height than this do not push each other.
const _HEIGHT_LIMIT: float = 1.5

## How far each enemy should move this tick, in meters.
var push_x: PackedFloat32Array = PackedFloat32Array()
var push_z: PackedFloat32Array = PackedFloat32Array()

var _nav: NavGrid


func _init(nav: NavGrid, max_agents: int) -> void:
	_nav = nav
	push_x.resize(max_agents)
	push_z.resize(max_agents)


func step(agents: HordeAgents, grid: HordeGrid) -> void:
	push_x.fill(0.0)
	push_z.fill(0.0)
	var positions: PackedVector3Array = agents.positions
	var radii: PackedFloat32Array = agents.radii
	var cells: PackedInt32Array = agents.cells
	var heads: PackedInt32Array = grid.heads
	var nexts: PackedInt32Array = grid.nexts
	var width: int = _nav.width
	var depth: int = _nav.depth

	for i in agents.count:
		var position: Vector3 = positions[i]
		var radius: float = radii[i]
		var cell: int = cells[i]
		var cell_x: int = cell % width
		@warning_ignore("integer_division")
		var cell_z: int = cell / width

		for k in 5:
			var other_x: int = cell_x + _CELL_X[k]
			var other_z: int = cell_z + _CELL_Z[k]
			if other_x < 0 or other_x >= width or other_z >= depth:
				continue
			var j: int = heads[other_z * width + other_x]
			while j != -1:
				# In the enemy's own cell, only handle each pair once.
				if k > 0 or j > i:
					var other: Vector3 = positions[j]
					var offset_x: float = position.x - other.x
					var offset_z: float = position.z - other.z
					var reach: float = radius + radii[j]
					var distance_squared: float = offset_x * offset_x + offset_z * offset_z
					if distance_squared < reach * reach and absf(position.y - other.y) < _HEIGHT_LIMIT and reach > 0.0:
						if distance_squared < 0.0001:
							# Exactly on top of each other. Pick any direction.
							offset_x = 0.01 + 0.01 * float(i % 3)
							offset_z = 0.01 * float(j % 3) - 0.01
							distance_squared = offset_x * offset_x + offset_z * offset_z
						var distance: float = sqrt(distance_squared)
						var share: float = (reach - distance) / distance * 0.5
						push_x[i] += offset_x * share
						push_z[i] += offset_z * share
						push_x[j] -= offset_x * share
						push_z[j] -= offset_z * share
				j = nexts[j]
