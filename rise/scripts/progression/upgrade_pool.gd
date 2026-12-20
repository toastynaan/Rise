class_name UpgradePool
extends Resource
## The list of upgrades that can be offered on level-up.
##
## The pool file is resources/upgrades/upgrade_pool.tres. An upgrade that is
## not in the pool never appears in the game.

@export var upgrades: Array[UpgradeDefinition] = []
