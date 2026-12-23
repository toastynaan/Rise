class_name GlacialCataclysmRule
extends TraitRule
## The rule of the Glacial Cataclysm Fusion (Force + Frost). Runs while the
## player has the "glacial_cataclysm" trait. See FrostRules.
##
## A Frozen enemy that Force pushes does not fly. It slides, and sets the
## Frozen enemies it strikes sliding too. IceSlides does all of it. Others
## reach it as `horde.bodies.force.slides`, which is null without the
## Fusion.

var _trails: SlideTrails


func _on_horde_ready() -> void:
	var slides: IceSlides = IceSlides.new(horde, player)
	horde.bodies.force.slides = slides
	_trails = SlideTrails.new()
	_trails.slides = slides
	Level.of(horde).add_child(_trails)


func _end() -> void:
	horde.bodies.force.slides = null
	if is_instance_valid(_trails):
		_trails.queue_free()


func _step(delta: float) -> void:
	horde.bodies.force.slides.step(delta)
