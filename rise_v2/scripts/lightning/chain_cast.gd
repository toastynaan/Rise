class_name ChainCast
extends RefCounted
## What the chains of one Chain Lightning cast share. See ChainRun.

## Keys of the enemies struck so far. Nobody is struck twice.
var struck: Dictionary = {}
## The same enemies in order, for The Grid.
var line: Array[Foe] = []
## Chains still running.
var runs: int = 0
## The leap back to the player has not been made yet.
var has_circuit: bool = false
## Living Current: jumps left for all chains together. -1 if it has none.
var living_left: int = -1
## The Grid: the last strike on everyone in the line. Null if it has none.
var grid_hit: HitInfo
## Hot Wire, with Plasma: seconds that beams stay between those it hit.
var wire_time: float = 0.0
## Spirit Storm: how the chains go over standing souls. Null without it.
var spirits: SpiritCurrent
