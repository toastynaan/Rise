class_name UpgradeEffect
extends Resource
## One thing an upgrade does. An upgrade has a list of these.
##
## This is the base class. It does nothing by itself. Each kind of effect is
## a script that extends this one and overrides apply(). See
## modify_value_effect.gd for the first kind.
##
## Add a new kind of effect only when a real upgrade needs it.


## Applies the effect to the player. Called once each time the upgrade is taken.
func apply(_player: Node) -> void:
	push_error("UpgradeEffect.apply() was not overridden in %s" % resource_path)
