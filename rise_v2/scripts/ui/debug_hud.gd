class_name DebugHud
extends CanvasLayer
## A developer readout: frame rate, simulation cost, enemy and gore counts.
## Hidden until the "debug_overlay" action (F3) is pressed.
##
## Attach to the root of scenes/ui/debug_hud.tscn:
##
##   DebugHud (CanvasLayer)   <- this script
##   └── Stats (Label)
##
## Debug keys, which work whether or not the readout is showing:
##   debug_god_mode (G)             the player cannot be hurt
##   debug_more_enemies (])         only in a level with no RunDirector
##   debug_fewer_enemies ([)        only in a level with no RunDirector

## Seconds between text updates. Updating every frame is hard to read.
@export var refresh_interval: float = 0.25
## How much one key press changes the enemy target.
@export var count_step: int = 100
@export var start_visible: bool = false

var _time_left: float = 0.0
var _horde: HordeSim
var _spawner: HordeSpawner
var _gore: DeathDirector
var _player: PlayerController
var _has_run: bool = false

@onready var _stats: Label = $Stats


func _ready() -> void:
	visible = start_visible
	# Other parts of the level may load after the HUD.
	_find_nodes.call_deferred()


func _process(delta: float) -> void:
	_time_left -= delta
	if visible and _time_left <= 0.0 and _horde != null:
		_time_left = refresh_interval
		_stats.text = _build_text()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_overlay"):
		visible = not visible
	elif event.is_action_pressed("debug_god_mode") and _player != null:
		_player.health.invulnerable = not _player.health.invulnerable
	elif _spawner == null or _has_run:
		return
	elif event.is_action_pressed("debug_more_enemies"):
		_spawner.target_count = mini(_spawner.target_count + count_step, _horde.max_agents)
	elif event.is_action_pressed("debug_fewer_enemies"):
		_spawner.target_count = maxi(_spawner.target_count - count_step, 0)


func _find_nodes() -> void:
	_horde = HordeSim.find(self)
	if _horde != null:
		_spawner = _horde.get_node_or_null("Spawner") as HordeSpawner
	_gore = get_tree().get_first_node_in_group("gore") as DeathDirector
	_player = get_tree().get_first_node_in_group("player") as PlayerController
	_has_run = RunDirector.find(self) != null


func _build_text() -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("%d fps   horde step %.2f ms" % [Engine.get_frames_per_second(), _horde.step_msec])
	lines.append("enemies %d / %d" % [_horde.get_count(), _spawner.target_count])
	if _gore != null:
		lines.append("ragdolls %d   pieces %d   splats %d   chunks %d" % [
			_gore.ragdolls.get_active_count(), _gore.gibs.get_count(), _gore.splats.get_count(), WallChunk.live_count])
	if _player != null and _player.health.invulnerable:
		lines.append("GOD MODE")
	lines.append("F3 hide   G god mode   [ ] enemy count (sandbox only)")
	return "\n".join(lines)
