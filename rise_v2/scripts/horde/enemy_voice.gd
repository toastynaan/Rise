class_name EnemyVoice
extends Resource
## The sounds of one kind of swarm enemy. Name it in the enemy's EnemyType.
##
## A sound is a file in assets/audio/ without ".wav". HordeVoices plays them.
## The crowd shares them: it is never one sound for each enemy.

## What it says while it hunts.
@export var chatter: Array[StringName] = []
## Seconds between two of those when only one is near, and in a full crowd.
@export var chatter_gap: float = 2.2
@export var crowd_gap: float = 0.13
## This many near the player are a full crowd.
@export var crowd_size: int = 40
@export var chatter_volume: float = -13.0
## How much louder a full crowd is, in decibels.
@export var crowd_volume: float = 3.0
## When it is hurt and lives, and when it dies.
@export var yelps: Array[StringName] = []
@export var squeals: Array[StringName] = []
@export var hurt_volume: float = -9.0
## When a pack of them arrives: a howl, a hiss from above.
@export var arrival: StringName = &""
@export var arrival_volume: float = 4.0
## 1 is the pitch of the file. Each sound is a little higher or lower.
@export var pitch: float = 1.0
@export var pitch_spread: float = 0.16
