class_name PartyPlan
extends Resource
## One party of adventurers: who is in it, and when it enters the floor.
## Used by AdventurerParties.

## Seconds into the raid.
@export var enters_at: float = 60.0
## The first one leads.
@export var members: Array[PackedScene] = []
## Multiplies their health and the harm they do to others than the player.
@export var strength: float = 1.0
@export var has_key: bool = false
