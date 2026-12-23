class_name BrittleIce
extends RefCounted
## The ice on one Brittle enemy: a heavy enemy of the swarm, or a boss. Made
## by IceRules.make_brittle() and make_boss_brittle().
##
## It stores a share of the damage the enemy takes. When its time is up, or
## when something breaks it, the enemy takes what is stored in one blow.
## Whoever made it may change `share`, `pace` and `on_break`.

var time_left: float = 3.0
var age: float = 0.0
## The share of the enemy's losses that it stores, and how much it holds.
var share: float = 0.3
var stored: float = 0.0
var limit: float = 0.0
## What the enemy's walking speed is multiplied by.
var pace: float = 0.5
## Optional. Called with the place and the damage when the ice breaks.
var on_break: Callable
## The boss it lies on. Null on a heavy enemy of the swarm.
var boss: BigEnemy


## How full it is, from 0 to 1. The cracks show it.
func get_fill() -> float:
	return clampf(stored / maxf(limit, 1.0), 0.0, 1.0)
