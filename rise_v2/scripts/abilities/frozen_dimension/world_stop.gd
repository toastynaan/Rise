class_name WorldStop
extends Node
## The world stands still and only the player moves. For Step Outside.
##
##   var stop: WorldStop = WorldStop.begin(player, 2.0)    null if it stands still already
##   stop.ended.connect(...)       the world runs again. Not sent when the
##                                 whole level goes
##   stop.finish()                 let it go on before the time is up
##   WorldStop.is_on(self)         ManualSkill asks this
##
## It does not pause the tree. It switches off every other child of the level
## (process_mode), so the camera, the player's movement, the HUD and this node
## run on. Enemies, bosses, the run clock, shots, summons, ragdolls and the
## player's own abilities all stop. Nodes that are added meanwhile stop too.
##
## A menu pauses the tree as always, and then this node waits as well. The
## world runs again when the time is up, when the player dies, and when this
## node leaves the tree with its level. finish() puts everything back and may
## be called more than once.

signal ended

const GROUP: StringName = &"world_stop"
## The children of the player that go on. All others are switched off.
const _PLAYER_KEEPS: Array[StringName] = [
	&"Input", &"CollisionShape3D", &"VisualRoot", &"CameraPivot", &"Walk", &"Jump", &"CrowdPush", &"Health", &"Death",
	&"Stats", &"Traits", &"Offense", &"Experience", &"Skills", &"DamageLog", &"Fusions", &"Classes", &"LevelUp",
]

var time_left: float = 2.0

var _player: PlayerController
var _level: Node
var _is_over: bool = false
var _ticks: int = 0
var _started_at: int = 0
## Node to the process mode it had.
var _modes: Dictionary = {}
## Fixed bodies to the disable mode they had. They stay solid.
var _solid: Dictionary = {}
## Loose bodies to their mode, speed and spin.
var _loose: Dictionary = {}


static func is_on(node: Node) -> bool:
	return node.is_inside_tree() and node.get_tree().get_first_node_in_group(GROUP) != null


static func begin(player: PlayerController, seconds: float) -> WorldStop:
	if is_on(player) or player.health.is_dead():
		return null
	var stop: WorldStop = WorldStop.new()
	stop._player = player
	stop.time_left = seconds
	stop._level = Level.of(player)
	stop._level.add_child(stop)
	return stop


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_started_at = Engine.get_physics_frames()
	for node in _level.get_children():
		_halt(node)
	for node in _player.get_children():
		if node.name not in _PLAYER_KEEPS:
			_switch_off(node)
	_level.child_entered_tree.connect(_on_node_added)
	GameEvents.player_died.connect(finish)


func _exit_tree() -> void:
	_put_back()


func _physics_process(delta: float) -> void:
	_ticks += 1
	time_left -= delta
	if time_left <= 0.0:
		finish()


## Everything goes on.
func finish() -> void:
	if _is_over:
		return
	_put_back()
	ended.emit()
	queue_free()


func _put_back() -> void:
	if _is_over:
		return
	_is_over = true
	remove_from_group(GROUP)
	if GameEvents.player_died.is_connected(finish):
		GameEvents.player_died.disconnect(finish)
	if is_instance_valid(_level) and _level.child_entered_tree.is_connected(_on_node_added):
		_level.child_entered_tree.disconnect(_on_node_added)
	for node: Variant in _modes:
		if is_instance_valid(node):
			(node as Node).process_mode = _modes[node]
	for body: Variant in _solid:
		if is_instance_valid(body):
			(body as CollisionObject3D).disable_mode = _solid[body]
	_let_go_of_bodies()
	_shift_clocks()


func _on_node_added(node: Node) -> void:
	if not _is_over and node.get_parent() == _level:
		# It is not ready yet, and its own children are not there.
		_halt_later.call_deferred(node)


func _halt_later(node: Variant) -> void:
	if not _is_over and is_instance_valid(node) and (node as Node).is_inside_tree():
		_halt(node)


## Stops one child of the level. Screens and the player's body go on.
func _halt(node: Node) -> void:
	if node == self or node == _player or node is CanvasLayer or _modes.has(node):
		return
	_keep_bodies(node)
	_switch_off(node)


func _switch_off(node: Node) -> void:
	_modes[node] = node.process_mode
	node.process_mode = Node.PROCESS_MODE_DISABLED


## The engine takes the body of a node that is switched off out of the world.
## Floors and walls must stay, and ragdolls must not lose their speed.
func _keep_bodies(node: Node) -> void:
	var bodies: Array[Node] = node.find_children("*", "PhysicsBody3D", true, false)
	bodies.append(node)
	for body in bodies:
		if body is StaticBody3D:
			_solid[body] = (body as StaticBody3D).disable_mode
			(body as StaticBody3D).disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
		elif body is RigidBody3D:
			var loose: RigidBody3D = body
			_loose[loose] = [loose.disable_mode, loose.linear_velocity, loose.angular_velocity, loose.sleeping]
			loose.disable_mode = CollisionObject3D.DISABLE_MODE_MAKE_STATIC


func _let_go_of_bodies() -> void:
	for body: Variant in _loose:
		if not is_instance_valid(body):
			continue
		var loose: RigidBody3D = body
		var held: Array = _loose[body]
		loose.disable_mode = held[0]
		loose.linear_velocity = held[1]
		loose.angular_velocity = held[2]
		loose.sleeping = held[3]


## Some rules of the swarm end on a certain tick. That tick comes later now.
func _shift_clocks() -> void:
	var horde: HordeSim = HordeSim.find(self) if is_inside_tree() else null
	if horde == null or horde.agents == null or _ticks == 0:
		return
	for clock: PackedInt32Array in [horde.agents.thaw_ticks, horde.agents.numb_ends, horde.agents.numb_guards]:
		for index in horde.agents.count:
			if clock[index] > _started_at:
				clock[index] += _ticks
