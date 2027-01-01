class_name ReboundBall
extends RefCounted
## One body that flies to and fro between the player and what it bounces off.
## See ReboundRule, which moves it.
##
## While its enemy lives, the enemy itself is carried along. Once it has
## died a plain body of the same look takes its place, so the rally goes on.

enum Leg {
	## Away from the player.
	OUT,
	## Back to them.
	BACK,
	## Straight on through everything, until a wall. Smash and Home Run.
	DRIVEN,
}

const HEIGHT: float = 0.45
## Away from the player it flies this much higher, over the heads of the
## crowd, where it can be followed.
const _RISE: float = 1.1
const _RISE_WITHIN: float = 4.5
const _CARRY_SPEED: float = 60.0
const _SPIN: float = 13.0
const _TRAIL: float = 4.5
const _CHEST: Vector3 = Vector3(0.0, 0.95, 0.0)

var serial: int = -1
var place: Vector3
var way: Vector3
var leg: Leg = Leg.OUT
var goal: Vector3 = Vector3.INF
var speed: float = 15.0
var half_width: float = 0.85
var returns: int = 0
var travelled: float = 0.0
var is_heavy: bool = false
## Hit of a driven ball. Null for the hits of the rally.
var hit: HitInfo
var bounces_left: int = 0
var time_left: float = 4.0
## Who was struck on this leg, by key.
var struck: Dictionary = {}
var images: Dictionary = {}
var panes: Dictionary = {}
## Set once its enemy has died.
var death: DeathInfo
var burst: RuptureRules.Burst
var is_over: bool = false

## How far above the floor its feet are.
var lift: float = HEIGHT

var _spin: float = 0.0
var _size: float = 1.0
var _body: MannequinDisplay
var _trail: MeshInstance3D


func is_dead() -> bool:
	return death != null


func get_chest() -> Vector3:
	return place + _CHEST + Vector3.UP * lift


## Starts a new leg from where it is.
func turn_to(new_leg: Leg, new_way: Vector3) -> void:
	leg = new_leg
	way = new_way
	travelled = 0.0
	struck = {serial: true}
	images.clear()


## Moves the picture along. `host` is what the pictures hang on.
func show(host: Node, horde: HordeSim, delta: float) -> void:
	_spin += _SPIN * delta
	lift = HEIGHT
	if leg != Leg.DRIVEN and goal.is_finite():
		lift += _RISE * smoothstep(0.5, _RISE_WITHIN, RiftSpots.flat_distance(place, goal))
	if _trail == null:
		_trail = ForceLook.make_visual(_make_cone(), ForceLook.glow(0.75))
		_trail.top_level = true
		host.add_child(_trail)
	_trail.global_transform = ForceLook.stretch(get_chest(), get_chest() - way * _TRAIL, 1.0)
	if not is_dead():
		var index: int = horde.agents.find(serial)
		if index != -1:
			horde.bodies.carry(index, place + Vector3.UP * lift, _CARRY_SPEED)
			horde.agents.spins[index] = _SPIN
		return
	if _body == null:
		_make_body(host)
	var turn: Basis = Basis.looking_at(way, Vector3.UP) * Basis(Vector3.RIGHT, -_spin)
	_body.global_transform = Transform3D(turn.scaled(Vector3.ONE * _size), get_chest() - turn * Vector3.UP * _size * 0.95)


## One meter long, wide at the ball and a point at its end.
func _make_cone() -> CylinderMesh:
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.2
	cone.height = 1.0
	cone.radial_segments = 10
	cone.cap_bottom = false
	return cone


func _make_body(host: Node) -> void:
	_size = death.body_scale
	_body = MannequinDisplay.new()
	_body.top_level = true
	_body.tint = death.tint
	_body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	host.add_child(_body)
	_body.show_missing(death.missing)


func free_pictures() -> void:
	if is_instance_valid(_trail):
		_trail.queue_free()
	if is_instance_valid(_body):
		_body.queue_free()
