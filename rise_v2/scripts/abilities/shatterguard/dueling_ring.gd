class_name DuelingRing
extends Node3D
## The ring of Trial by Combat, with a sword of light standing at every step of
## its line. A normal enemy that crosses the line is cut once. While the player
## stands inside, each blow of the duelist is answered with a cut that opens
## its armor on the side facing them.
##
## Set the fields, add it to the level and place it. It frees itself.

const _LINE: float = 0.55
const _MARGIN: float = 0.6
const _SWORDS: int = 12
const _DRAW_TIME: float = 0.3
const _FADE: float = 0.3
const _SIZE: float = 1.25

var player: PlayerController
## The tough enemy it was drawn around, or null.
var duelist: Foe
var radius: float = 5.0
var left: float = 6.0
var line_hit: HitInfo
var opening_hit: HitInfo

var opened_count: int = 0

var _age: float = 0.0
var _flare: float = 0.0
var _cut: Dictionary = {}
var _due: int = 0
var _ground: MeshInstance3D
var _look: ShaderMaterial
var _batch: MultiMesh
var _horde: HordeSim


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_look = AegisLook.ground()
	_ground = SoulLook.show(AegisLook.plane(), _look)
	add_child(_ground)
	_batch = BarrierSteel.make_batch(self, _SWORDS)
	player.barrier.struck.connect(_on_struck)


func holds(place: Vector3) -> bool:
	return RiftSpots.flat_distance(place, global_position) <= radius


func _physics_process(delta: float) -> void:
	_age += delta
	left -= delta
	_flare = move_toward(_flare, 0.0, delta * 3.0)
	if left > 0.0 and _age >= _DRAW_TIME:
		_cut_line()
	for n in _due:
		_open_armor()
	_due = 0
	if left <= -_FADE:
		queue_free()


func _cut_line() -> void:
	for index in _horde.query_circle(global_position, radius + _LINE):
		var way: Vector3 = RiftSpots.flat(_horde.agents.positions[index] - global_position)
		var serial: int = _horde.agents.serials[index]
		if way.length() < radius - _LINE or _cut.has(serial) or _horde.is_agent_heavy(index):
			continue
		_cut[serial] = true
		var along: Vector3 = way.normalized().cross(Vector3.UP)
		SlashFlash.along(Level.of(self), _horde.agents.positions[index] + Vector3.UP, along, 1.6, 0.05, Schools.School.AEGIS)
		_horde.damage_agent(index, line_hit, along)


func _on_struck(blow: AegisBlow) -> void:
	if duelist != null and blow.striker != null and blow.striker.get_key() == duelist.get_key() and holds(player.global_position):
		_due += 1


func _open_armor() -> void:
	if left <= 0.0 or not duelist.is_alive():
		return
	var way: Vector3 = RiftSpots.flat(duelist.get_position() - player.global_position).normalized()
	duelist.strike(opening_hit, way)
	opened_count += 1
	_flare = 1.0
	SlashFlash.along(Level.of(self), duelist.get_position() + Vector3.UP * 1.3, way.cross(Vector3.UP) + Vector3.UP * 0.5, 3.4, SlashFlash.THICKNESS, Schools.School.AEGIS)
	SteelSparks.glint(self, duelist.get_position() + Vector3.UP * 1.3, 1.4, 4.0)
	Sfx.play(&"cleave", -8.0)


## The line is drawn round once, a sword at a time.
func _process(_delta: float) -> void:
	var drawn: float = clampf(_age / _DRAW_TIME, 0.0, 1.0)
	var shown: float = clampf((left + _FADE) / _FADE, 0.0, 1.0)
	_ground.scale = Vector3(radius + _MARGIN * 0.1, 1.0, radius + _MARGIN * 0.1)
	_ground.position.y = 0.06
	_look.set_shader_parameter("radius", radius)
	_look.set_shader_parameter("strength", drawn * shown)
	_look.set_shader_parameter("flare", _flare)
	for n in _SWORDS:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _SWORDS)
		var up: float = clampf(drawn * _SWORDS - n, 0.0, 1.0) * shown
		var lean: Vector3 = (Vector3.DOWN + way * -0.18).normalized()
		_batch.set_instance_transform(n, StormSteel.aim(lean, way * radius + Vector3.UP * (0.75 * up), maxf(_SIZE * up, 0.01)))
	_batch.visible_instance_count = _SWORDS
