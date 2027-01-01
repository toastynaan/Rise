class_name HudMap
extends Control
## The small round map at the top right. Up is where the camera looks.
##
## Attach to a full-screen Control in the HUD, named "Map". It builds its two
## halves in code and turns the ground under the player:
##
##   Map (Control)            <- this script
##   ├── Disc (Panel)         the dark glass, cuts the ground to a circle
##   │   └── HudMapGround     terrain and enemies
##   ├── HudMapMarks          rim, north, places, rivals, the way down
##   └── Keys (Label)

const RADIUS: float = 76.0
const MARGIN: Vector2 = Vector2(34.0, 34.0)
## How many meters the map shows from its middle to its rim.
const RANGE: float = 62.0

var player: PlayerController

var _rig: CameraRig
var _world: WorldMap
var _disc: Panel = Panel.new()
var _ground: HudMapGround = HudMapGround.new()
var _marks: HudMapMarks = HudMapMarks.new()
var _keys: Label


func _ready() -> void:
	visible = false
	_build()
	_connect.call_deferred()


func _process(_delta: float) -> void:
	if not visible:
		return
	var middle: Vector2 = get_middle()
	_disc.position = middle - Vector2.ONE * RADIUS
	_marks.position = middle
	var scale_factor: float = RADIUS / RANGE
	var here: Vector2 = Vector2(player.global_position.x, player.global_position.z)
	var turned: Transform2D = Transform2D(get_yaw(), Vector2.ONE * scale_factor, 0.0, Vector2.ZERO)
	turned.origin = Vector2.ONE * RADIUS - turned.basis_xform(here)
	_ground.transform = turned
	_marks.queue_redraw()
	_keys.visible = _world != null and _world.keys > 0
	if _keys.visible:
		_keys.text = "Keys  %d" % _world.keys
		_keys.position = middle + Vector2(-_keys.size.x * 0.5, RADIUS + 8.0)


func get_middle() -> Vector2:
	return Vector2(size.x - RADIUS - MARGIN.x, RADIUS + MARGIN.y)


func get_yaw() -> float:
	return _rig.get_yaw()


## Where a place is on the map, in pixels from its middle.
func get_offset_of(place: Vector3) -> Vector2:
	var gap: Vector3 = place - player.global_position
	return Vector2(gap.x, gap.z).rotated(get_yaw()) / RANGE * RADIUS


func _connect() -> void:
	player = PlayerController.find(self)
	if player == null:
		return
	_rig = player.get_node("CameraPivot") as CameraRig
	_world = WorldMap.find(self)
	_ground.show_floor(HordeSim.find(self))
	_marks.show_floor(self, _world, RunDirector.find(self))
	visible = true


func _build() -> void:
	var glass: StyleBoxFlat = UiKit.box(Color(UiKit.INK, 0.86))
	glass.set_corner_radius_all(roundi(RADIUS))
	glass.corner_detail = 16
	_disc.add_theme_stylebox_override("panel", glass)
	_disc.size = Vector2.ONE * RADIUS * 2.0
	_disc.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_disc)
	_disc.add_child(_ground)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_marks)
	_keys = UiKit.outlined("", 16, UiKit.GOLD)
	add_child(_keys)
