class_name AdventurerWave
extends Resource
## One arrival of adventurers on the raid clock: when, who, and how tough.
##
## MiniBossSchedule holds a list of these.

## The clock reading, in seconds left, at which they arrive.
@export var time_left: float = 420.0
## The adventurers. Each scene's root must be a BigEnemy.
@export var scenes: Array[PackedScene] = []
## Multiplies each adventurer's health.
@export var health_scale: float = 1.0
@export var text: String = "AN ADVENTURER HAS ENTERED THE FLOOR"
