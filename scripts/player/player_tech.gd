class_name PlayerTech
extends Node
## The moves that take skill. Everyone has them from the first minute, and
## the speed they give always fades back to running speed.
##
## The root of scenes/player/player_tech.tscn. In the player it is "Tech":
##
##   Tech (Node)            <- this script, tells everyone when a move is done
##   ├── Landing (Node)     <- player_landing.gd, clean landings
##   ├── Corners (Node)     <- player_corners.gd, slipping past an edge
##   ├── Steps (Node)       <- player_steps.gd, onto low things without a stop
##   ├── AirMoves (Node)    <- air_moves.gd, kicks, head hops, extra jumps
##   ├── Footing (Node)     <- player_footing.gd, no staying out of reach
##   ├── Bash (Node)        <- slide_bash.gd, what a slide hits and breaks
##   ├── SlideLook (Node)   <- slide_look.gd, the lean and the dust of a slide
##   ├── SchoolSlides (Node)<- slides/school_slides.gd, what schools do to a slide
##   ├── Signs (Node)       <- move_signs.gd, the sound and sign of each move
##   └── Hum (Node)         <- move_hum.gd, the scrape of a slide and the wind
##
## A part that sees a move calls report(). Sounds, signs, tips and trophies
## listen to `done`.

## `place` is where it happened, `way` the flat direction the player moves in
## afterwards. For HEAD_HOP `place` is the head, for KICK_OFF the wall.
signal done(move: Move, place: Vector3, way: Vector3)

enum Move {
	## Jumping out of a slide.
	SLIDE_HOP,
	## Turning a dash into a slide.
	DASH_SLIDE,
	## Pressing slide just as the feet touch the ground.
	CLEAN_LANDING,
	HEAD_HOP,
	KICK_OFF,
	## An extra jump in the air. This one is growth, but it shows the same way.
	AIR_JUMP,
}

const NAMES: Array[String] = ["Slide hop", "Dash slide", "Clean landing", "Head hop", "Kick off", "Air jump"]

var _last_tick: int = -1


## Tells everyone that a move is done. At most one in a tick: the first one
## counts, so that one press never sounds like two moves.
func report(move: Move, place: Vector3, way: Vector3) -> void:
	var tick: int = Engine.get_physics_frames()
	if tick == _last_tick:
		return
	_last_tick = tick
	done.emit(move, place, way)
