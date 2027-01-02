class_name SnowboundSheet
extends HangingCloth
## The sheet over the Snowbound: three chains behind, two in front of the legs and
## one on each arm. It lies under the snowboard while that is on his back.
##
## A child of his Skeleton3D, named "Sheet", after "Board". The bones are made by
## art_source/the_snowbound/sheet_bones.py.

## How far the cloth stays away from the board.
const _BOARD_ROOM: float = 0.05

@onready var _board: SnowboundBoard = $"../Board"


func _get_chains() -> Array[Array]:
	return [
		["cape_m", 3, 9.0, 0.05], ["cape_l", 3, 9.0, 0.04], ["cape_r", 3, 9.0, 0.04],
		["apron_l", 2, 20.0, 0.06], ["apron_r", 2, 20.0, 0.06],
		["wing_l", 3, 7.0, 0.03], ["wing_r", 3, 7.0, 0.03],
	]


func _get_limbs() -> Array[Array]:
	return [
		["thigh.L", "shin.L", 0.125], ["thigh.R", "shin.R", 0.125], ["shin.L", "foot.L", 0.115], ["shin.R", "foot.R", 0.115], ["hips", "chest", 0.14],
		["upper_arm.L", "forearm.L", 0.07], ["upper_arm.R", "forearm.R", 0.07], ["forearm.L", "hand.L", 0.07], ["forearm.R", "hand.R", 0.07],
	]


func _keep_out(joint: Vector3) -> Vector3:
	return _board.keep_in_front(joint, _BOARD_ROOM)
