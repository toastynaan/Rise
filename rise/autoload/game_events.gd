extends Node
## Game-wide events. Registered as the autoload "GameEvents".
##
## Use this when the sender and the listener should not know about each
## other. Example: an enemy announces its death here, and the player's
## heal-on-kill listens here. Neither needs a reference to the other.
##
## Keep this file to signals only. No state and no logic.

signal enemy_died(enemy: Node3D)
