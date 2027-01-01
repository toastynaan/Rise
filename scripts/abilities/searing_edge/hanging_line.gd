class_name HangingLine
extends RefCounted
## One glowing line that a cut left in the air. It is made of straight
## pieces, so it can also be an arc or a ring. See SearingEdgeRule.

enum Shape {
	## Burns whoever stands close to it.
	LINE,
	## Two lines side by side. They snap shut on whatever is between them.
	WALLS,
	## A closed ring. It burns everyone inside.
	RING,
}

const _DRAW_TIME: float = 0.16
const _RING_DRAW_TIME: float = 0.4

var shape: Shape = Shape.LINE
## Start and end of every piece, in turn.
var pieces: PackedVector3Array = PackedVector3Array()
## What the line does when it ignites.
var hit: HitInfo
## How close to the line an enemy burns, in meters.
var reach: float = 1.0
var middle: Vector3 = Vector3.ZERO
var ring_radius: float = 0.0
var age: float = 0.0


static func make(from: Vector3, to: Vector3) -> HangingLine:
	var line: HangingLine = HangingLine.new()
	line.pieces = PackedVector3Array([from, to])
	line.middle = (from + to) * 0.5
	return line


## An arc, or a ring when `sweep` is a full turn. Angles are in radians,
## counted from +X toward +Z.
static func make_arc(center: Vector3, radius: float, from: float, sweep: float) -> HangingLine:
	var line: HangingLine = HangingLine.new()
	var steps: int = maxi(ceili(absf(sweep) * radius / 0.7), 3)
	for n in steps:
		for at: int in [n, n + 1]:
			var angle: float = from + sweep * at / steps
			line.pieces.append(center + Vector3(cos(angle), 0.0, sin(angle)) * radius)
	line.middle = center
	if absf(sweep) >= TAU:
		line.shape = Shape.RING
		line.ring_radius = radius
	else:
		line.middle = line.pieces[(steps / 2) * 2]
	return line


func get_piece_count() -> int:
	return pieces.size() / 2


## The pieces drawn so far. A cut runs along its line, it does not appear
## all at once.
func get_shown_count() -> int:
	var time: float = _RING_DRAW_TIME if shape == Shape.RING else _DRAW_TIME
	return mini(ceili(get_piece_count() * age / time), get_piece_count())


func get_length() -> float:
	var length: float = 0.0
	for n in get_piece_count():
		length += pieces[n * 2].distance_to(pieces[n * 2 + 1])
	return length


## A copy, turned and scaled about `pivot` and then moved to `place`.
func copy_to(pivot: Vector3, place: Vector3, turn: float, size: float) -> HangingLine:
	var copy: HangingLine = HangingLine.new()
	copy.shape = shape
	copy.hit = hit
	copy.reach = reach
	copy.ring_radius = ring_radius * size
	copy.middle = _move(middle, pivot, place, turn, size)
	copy.pieces.resize(pieces.size())
	for n in pieces.size():
		copy.pieces[n] = _move(pieces[n], pivot, place, turn, size)
	return copy


## True if the flat way from one point to the other crosses this line.
func is_crossed(from: Vector3, to: Vector3) -> bool:
	var a: Vector2 = Vector2(from.x, from.z)
	var b: Vector2 = Vector2(to.x, to.z)
	for n in get_piece_count():
		var c: Vector3 = pieces[n * 2]
		var d: Vector3 = pieces[n * 2 + 1]
		if Geometry2D.segment_intersects_segment(a, b, Vector2(c.x, c.z), Vector2(d.x, d.z)) != null:
			return true
	return false


## Heights stay as they are above the ground.
static func _move(point: Vector3, pivot: Vector3, place: Vector3, turn: float, size: float) -> Vector3:
	var offset: Vector3 = point - pivot
	var flat: Vector3 = Vector3(offset.x, 0.0, offset.z).rotated(Vector3.UP, turn) * size
	return place + flat + Vector3.UP * offset.y
