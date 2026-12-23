class_name WoundRules
extends RefCounted
## The numbers about wounds that passives, classes and Blood Rite change.
##
## Owned by Wounds (`horde.wounds.rules`). Whoever changes a number puts it
## back when the rule ends.

## At this many wounds an enemy bursts open. Bosses hold twice as many.
var limit: int = 10
var boss_limit: int = 20
## How many each wound counts for. 2 during a Blood Moon.
var weight: int = 1
## Thin Blood: an enemy with another school's state takes two wounds for one.
var thins_blood: bool = false
var thin_wounds: int = 2
## Ripe: a normal enemy that is full of wounds dies, and wounds others.
var is_ripe: bool = false
## How many wounds it opens on each of them.
var ripe_wounds: int = 1
## Open Wounds: what an enemy with `open_from` wounds walks at. It then
## also drips twice as much.
var open_pace: float = 1.0
var open_from: int = 5
## Hellfire: every Bleeding enemy drips at each step, in an unbroken trail.
var drips_freely: bool = false
