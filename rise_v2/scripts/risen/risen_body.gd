class_name RisenBody
extends Node3D
## The body of the Risen, the main character.
##
## The root of scenes/player/the_risen.tscn, which tools/build_risen.gd
## writes. In the player it is VisualRoot/Body. The model comes from
## art_source/the_risen_crewneck/. Hiding this node hides all of him.
##
##   Body (Node3D)                      <- this script, finds the player
##   ├── Model                          the_risen.glb, turned to face -Z
##   │   └── TheRisen/Skeleton3D        changed after the clips, in this order:
##   │       ├── Lean                   <- risen_lean.gd, weight and landings
##   │       ├── Gaze                   <- risen_gaze.gd, where he looks
##   │       ├── Feet                   <- risen_feet.gd, soles on the ground
##   │       └── Springs                <- risen_springs.gd, chain and cloth
##   ├── AnimationTree                  blends the clips
##   ├── Motion (Node)                  <- risen_motion.gd, legs and stances
##   ├── Gestures (Node)                <- risen_gestures.gd, casts and fidgets
##   ├── Look (Node)                    <- risen_look.gd, glow and hit flash
##   └── Dust (Node3D)                  <- risen_dust.gd, puffs under the feet
##
## In the skeleton's own space he faces +Z and his left is +X.

const _CATCH_UP: float = 16.0
const _MOST_BEHIND: float = 0.7

## Null when he stands somewhere without a player around him.
var player: PlayerController

var skeleton: Skeleton3D
var tree: AnimationTree
var motion: RisenMotion
var feet: RisenFeet
var gaze: RisenGaze
var look: RisenLook

## From where he is seen to where the player is, in the world, in meters.
var _behind: Vector3 = Vector3.ZERO


## The parts below ask for these in their _ready(), which runs before the one
## of this node. So they are found as soon as he enters the scene.
func _enter_tree() -> void:
	skeleton = $Model/TheRisen/Skeleton3D
	tree = $AnimationTree
	motion = $Motion
	feet = skeleton.get_node("Feet")
	gaze = skeleton.get_node("Gaze")
	look = $Look
	var node: Node = get_parent()
	while node != null and not node is PlayerController:
		node = node.get_parent()
	player = node as PlayerController


func _ready() -> void:
	if player == null:
		return
	# These three read the player, who is ready only after his body is. They
	# are saved switched off.
	await player.ready
	for part: String in ["Lean", "Gaze", "Feet"]:
		(skeleton.get_node(part) as SkeletonModifier3D).active = true


## The body that `node` is a part of.
static func of(node: Node) -> RisenBody:
	while node != null and not node is RisenBody:
		node = node.get_parent()
	return node as RisenBody


## The player has just been put this much further, onto a step. He catches up
## with it softly instead of jumping there.
func catch_up(way: Vector3) -> void:
	_behind = (_behind + way).limit_length(_MOST_BEHIND)
	_stay_behind()


func _physics_process(delta: float) -> void:
	# SlideLook tilts VisualRoot, for the ghosts that copy it. His own slide is
	# a clip, so he stays level.
	rotation.x = -(get_parent() as Node3D).rotation.x
	if _behind != Vector3.ZERO:
		_behind = (_behind * exp(-_CATCH_UP * delta)).move_toward(Vector3.ZERO, 0.05 * delta)
		_stay_behind()


func _stay_behind() -> void:
	position = (get_parent() as Node3D).global_basis.inverse() * -_behind
