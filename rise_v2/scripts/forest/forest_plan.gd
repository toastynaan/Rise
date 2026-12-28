class_name ForestPlan
extends RefCounted
## What one run's forest looks like: which spot holds which place. Made by
## ForestDealer and carried out by ForestDeal.

## Name of a node to the place it stands at.
var places: Dictionary = {}
## The open spots that hold something, as x, y, z and width. The others are
## overgrown.
var open_spots: Array[Vector4] = []
## Where the forest is thin this time, as x, y, z and width.
var glades: Array[Vector4] = []
## For each room: the name of what is in it, and the name of its gate.
var room_contents: Array[String] = []
var room_gates: Array[String] = []
## Where the loose boulders stand. Boulder1 is the first.
var boulders: PackedVector3Array = PackedVector3Array()
## The large spots with a ruin on them, and where the great rocks and then
## the standing stones are.
var ruins: PackedVector3Array = PackedVector3Array()
var rocks: PackedVector3Array = PackedVector3Array()
## Where parties of adventurers can come in this time.
var entries: PackedVector3Array = PackedVector3Array()
var mood: int = 0
