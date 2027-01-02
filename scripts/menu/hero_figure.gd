class_name HeroFigure
extends Node3D
## One character standing still, outside a run, for the character screen. It faces
## +Z, towards the camera.
##
##   stand.add_child(HeroFigure.new(hero))
##
## A body that has a clip named "show" plays that one. The others stand as they
## do in the game.

var _hero: Hero


func _init(hero: Hero) -> void:
	_hero = hero
	# It is turned in frames and not in physics ticks.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	# The body asks its parent how far a slide tilts it, so it needs one that
	# never turns.
	var stand: Node3D = Node3D.new()
	stand.rotation.y = PI
	add_child(stand)
	var body: RisenBody = _hero.body.instantiate() as RisenBody
	stand.add_child(body)
	var clips: AnimationPlayer = body.get_node("Model/AnimationPlayer") as AnimationPlayer
	if clips.has_animation(&"show"):
		body.tree.active = false
		clips.play(&"show")
