class_name ForestSpots
extends Resource
## The hand-checked spots of the forest, over which ForestDealer deals the
## places of a run. Written by tools/build_forest.gd from
## tools/forest_layout.gd. Change them there.

@export var large: PackedVector3Array = PackedVector3Array()
@export var large_width: float = 10.0
@export var small: PackedVector3Array = PackedVector3Array()
@export var small_width: float = 4.5
## Where loose boulders can stand. The first one always has a boulder.
@export var boulders: PackedVector3Array = PackedVector3Array()
## Where great rocks and standing stones can stand.
@export var rocks: PackedVector3Array = PackedVector3Array()
@export var rock_width: float = 5.0
@export var entries: PackedVector3Array = PackedVector3Array()
## The rooms of rock, and which way the gate of each faces, in quarter
## turns: 0 is east and 1 is south.
@export var rooms: PackedVector3Array = PackedVector3Array()
@export var room_gates: PackedInt32Array = PackedInt32Array()
@export var room_radius: float = 10.5
