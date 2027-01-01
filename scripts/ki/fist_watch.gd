class_name FistWatch
extends Node
## Tells when the player's own fists strike, whatever Ki ability throws them.
## `KiRules.punched` knows Flurry only. Add it as a child and connect.
##
##   var watch: FistWatch = FistWatch.new()
##   watch.player = player
##   watch.struck.connect(_on_struck)     func(way: Vector3)
##
## One strike a tick at most. What a double throws does not count.

signal struck(way: Vector3)

var player: PlayerController
## An ability that must not count, such as the one that listens.
var ignored: Ability

var _tick: int = -1
var _ki: KiRules


func _ready() -> void:
	_ki = KiRules.find(self)
	_ki.punched.connect(_on_punched)
	_ki.heavy_landed.connect(_on_heavy)
	player.offense.after_fire.append(_on_fired)


func _exit_tree() -> void:
	if is_instance_valid(player):
		player.offense.after_fire.erase(_on_fired)


func _on_punched(_place: Vector3, way: Vector3) -> void:
	_tell(way)


## A skill's heavy blow. An ability has told of its own when it fired.
func _on_heavy(blow: HeavyBlow) -> void:
	var pool: AbilityDefinition = player.ability_pool.find(blow.hit.source)
	if pool != null and pool.kind == AbilityDefinition.Kind.MANUAL:
		_tell(blow.way)


func _on_fired(ability: Ability) -> void:
	if ability != ignored and ability.definition.school == Schools.School.KI and ability.get_parent() == player.loadout:
		_tell(player.get_facing_direction())


func _tell(way: Vector3) -> void:
	var now: int = Engine.get_physics_frames()
	if now != _tick and way.length_squared() > 0.01:
		_tick = now
		struck.emit(way.normalized())
