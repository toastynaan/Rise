class_name StreetTrap
extends Node3D
## Base of the traps in the streets. A trap has a bronze plate on the ground.
## The player steps on it, it clicks and shows where it will strike, and then
## it strikes everyone who is there: the swarm as hard as the player. A player
## who runs on is gone by then, and whoever ran after them is not. That is how
## a trap becomes a weapon.
##
## A trap overrides _build(), _warn() and _strike(). The plate looks along its
## -Z.

enum State { READY, WARNING, RESTING }

## From the click to the strike. Long enough to run off the plate.
const WARNING_SECONDS: float = 0.62
const _REST_SECONDS: float = 2.6
const _SINK: float = 0.10

## Width and depth of the plate.
@export var plate: Vector2 = Vector2(6.0, 4.5)

var state: State = State.READY
## Enemies that this trap has hit in this run.
var caught: int = 0

var _wait: float = 0.0
var _player: PlayerController
var _panel: MeshInstance3D


func _ready() -> void:
	_panel = MeshInstance3D.new()
	_panel.mesh = _make_panel()
	_panel.material_override = KingdomLook.get_bronze()
	add_child(_panel)
	_build()


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = PlayerController.find(self)
		return
	_wait -= delta
	match state:
		State.READY:
			if _is_on_plate(_player.global_position):
				_click()
		State.WARNING:
			if _wait <= 0.0:
				state = State.RESTING
				_wait = _REST_SECONDS
				_strike()
		State.RESTING:
			if _wait <= 0.0 and not _is_on_plate(_player.global_position):
				state = State.READY
				create_tween().tween_property(_panel, "position:y", 0.0, 0.25)


## Never strikes again.
func disarm() -> void:
	set_physics_process(false)


func get_way() -> Vector3:
	return -global_basis.z


func _click() -> void:
	state = State.WARNING
	_wait = WARNING_SECONDS
	create_tween().tween_property(_panel, "position:y", -_SINK, 0.06)
	Sfx.play(&"ui_pick", 2.0)
	DustClouds.puff(self, global_position + Vector3.UP * 0.2, 0.8)
	_warn()


func _is_on_plate(place: Vector3) -> bool:
	var at: Vector3 = to_local(place)
	return absf(at.x) < plate.x * 0.5 and absf(at.z) < plate.y * 0.5 and absf(at.y) < 0.7


## Hits everyone on a strip that begins at `from`. `share` is the part of an
## enemy's health it takes, `harm` what it takes from the player.
func hit_strip(from: Vector3, way: Vector3, length: float, half_width: float, share: float, harm: float, force: float) -> void:
	caught += Crush.line(self, from, from + way * length, half_width, share, &"street_trap", {}, force)
	EnemyAttacks.hit_line(self, from, way, length, half_width, harm)


## Override. Adds what the trap has beside its plate.
func _build() -> void:
	pass


## Override. Shows where it will strike.
func _warn() -> void:
	pass


## Override.
func _strike() -> void:
	pass


## A frame and a sunken panel with a row of dark slots.
func _make_panel() -> Mesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	for side: float in [-1.0, 1.0]:
		blocks.add_box(Vector3(side * (plate.x * 0.5 - 0.15), 0.02, 0.0), Vector3(0.3, 0.22, plate.y))
		blocks.add_box(Vector3(0.0, 0.02, side * (plate.y * 0.5 - 0.15)), Vector3(plate.x, 0.22, 0.3))
	var bars: int = roundi(plate.x / 0.75)
	for n in bars:
		var x: float = (n + 0.5) * plate.x / bars - plate.x * 0.5
		blocks.add_box(Vector3(x, 0.0, 0.0), Vector3(plate.x / bars - 0.16, 0.14, plate.y - 0.5))
	return blocks.make()
