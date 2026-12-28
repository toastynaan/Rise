class_name RuleShift
extends Node
## One of the ways the world can change its rules for a while. RuleShifts says
## when. A rule overrides begin(), step() and end(), and end() must put
## everything back as it was.

var title: String = ""
## What the player can do with it, in a few words.
var hint: String = ""
var color: Color = Color.WHITE
## The colours of the light in the shade and of the moon while it lasts.
var shade_color: Color = Color.WHITE
var moon_color: Color = Color.WHITE
var seconds: float = 13.0

var player: PlayerController
var horde: HordeSim


func begin() -> void:
	pass


func step(_delta: float) -> void:
	pass


func end() -> void:
	pass


## Turns the sky. `share` goes up to 1 and back to 0.
func paint(_sky: ShaderMaterial, _share: float) -> void:
	pass
