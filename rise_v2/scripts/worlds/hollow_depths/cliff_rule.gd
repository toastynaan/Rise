class_name CliffRule
extends Node
## Tells the swarm's map what a cliff is. By itself NavGrid sees a cliff of 6 m
## as two steps of 3 m, and the swarm runs against it. With this, everybody has
## to come round by the ramps, and high ground is worth holding.
##
## A cell that is too steep to walk counts as deep water: nobody walks in, but a
## body that is thrown falls down it. Cells behind the wall of the cave are
## closed.
##
## Add to the world before the Horde, with `shape` and `cavern` set.

## More than this much height inside one cell of 1.5 m is a cliff.
const _MOST_RISE: float = 1.55
## Who leans against the wall must still stand on a cell that is open.
const _WALL_EDGE: float = 1.0

var shape: WorldShape
var cavern: DepthsShape

var _nav: NavGrid
var _cliffs: PackedInt32Array = PackedInt32Array()
var _lows: PackedFloat32Array = PackedFloat32Array()
var _outside: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	_find_cells()
	_connect.call_deferred()


func _find_cells() -> void:
	var wide: int = WorldShape.POINTS
	for z in wide - 1:
		for x in wide - 1:
			var n: int = z * wide + x
			var cell: int = z * (wide - 1) + x
			var middle: Vector2 = shape.get_place(n) + Vector2.ONE * WorldShape.CELL * 0.5
			if middle.length() > cavern.get_wall(middle.normalized()) + _WALL_EDGE:
				_outside.append(cell)
				continue
			if shape.pits[n] + shape.pits[n + 1] + shape.pits[n + wide] + shape.pits[n + wide + 1] > 0:
				continue
			var a: float = shape.heights[n]
			var b: float = shape.heights[n + 1]
			var c: float = shape.heights[n + wide]
			var d: float = shape.heights[n + wide + 1]
			var low: float = minf(minf(a, b), minf(c, d))
			if maxf(maxf(a, b), maxf(c, d)) - low > _MOST_RISE:
				_cliffs.append(cell)
				_lows.append(low)


func _connect() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	_nav = horde.nav
	_nav.changed.connect(_close)
	if _nav.is_built:
		_close()


func _close() -> void:
	for cell in _outside:
		_nav.walkable[cell] = 0
	for n in _cliffs.size():
		var cell: int = _cliffs[n]
		# Something else stands there already.
		if _nav.walkable[cell] == 0 and _nav.water[cell] == 0:
			continue
		_nav.walkable[cell] = 0
		_nav.water[cell] = 1
		_nav.heights[cell] = _lows[n]
		_nav.slopes_x[cell] = 0.0
		_nav.slopes_z[cell] = 0.0
