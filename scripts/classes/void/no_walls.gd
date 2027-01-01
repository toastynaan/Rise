extends TraitRule
## No Walls, the Riftwalker's Mythic step. A shot about to hit a wall comes
## out of the wall opposite and flies on, up to three times. PortalShots does
## it. Made by VoidRules.


func _on_horde_ready() -> void:
	# The rule runs where portals do, even before one has opened.
	Portals.of(self)
	PortalShots.walls_open = true


func _exit_tree() -> void:
	PortalShots.walls_open = false
	super()
