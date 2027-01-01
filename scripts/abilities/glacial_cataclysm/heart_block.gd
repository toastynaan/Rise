class_name HeartBlock
extends Node3D
## The block of Glacier Heart: Frozen enemies drawn together, iced over and
## shoved across the floor at the toughest enemy. It breaks on it, and the
## bodies slide on in every direction. See IceSlides.

const _GATHER_TIME: float = 0.5
const _SPEED: float = 19.0
const _DRAW_SPEED: float = 26.0
const _REACH: float = 1.5
const _MAX_TIME: float = 3.0
const _BREAK_RADIUS: float = 2.6
const _CHUNKS: int = 7
const _SLIDE_SPEED: float = 17.0

## Serials of the enemies in it.
var bodies: Array[int] = []
## For the one it breaks on, and for those it passes.
var hit: HitInfo
var brush_hit: HitInfo
## Where it goes when nobody is there to hit.
var direction: Vector3 = Vector3.FORWARD
var reach: float = 18.0

var _horde: HordeSim
var _player: PlayerController
var _target: Foe
var _age: float = 0.0
var _travelled: float = 0.0
## Serials of those it has hit, and of the bodies in it.
var _touched: Dictionary = {}
var _ice: MultiMesh
var _dust_wait: float = 0.0


func release(source: Ability) -> void:
	_horde = HordeSim.find(source)
	_player = source.player
	# In the middle of the bodies, but never on top of the player.
	var middle: Vector3 = Vector3.ZERO
	for serial in bodies:
		middle += _horde.agents.positions[_horde.agents.find(serial)]
		_touched[serial] = true
	middle /= bodies.size()
	var away: Vector3 = (middle - _player.global_position).slide(Vector3.UP)
	if away.length() < 3.0:
		var spot: Vector3 = _player.global_position + (away.normalized() if away.length() > 0.3 else direction) * 3.0
		if _horde.nav.is_walkable_at(spot):
			middle = spot
	Level.of(source).add_child(self)
	global_position = Vector3(middle.x, _horde.nav.height_at(middle), middle.z)
	reset_physics_interpolation()
	_target = _find_target()
	Sfx.play(&"well", -5.0)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var material: ShaderMaterial = FrostLook.ice_block()
	material.set_shader_parameter("near_fade", 6.0)
	_ice = PooledBatch.add_to(self, FrostLook.get_chunk(), material, _CHUNKS, true)
	_ice.visible_instance_count = _CHUNKS


func _find_target() -> Foe:
	for foe in Foe.toughest(self, _player.global_position, reach, bodies.size() + 1, 0.0):
		var index: int = foe.get_index()
		if index == -1 or _horde.agents.serials[index] not in bodies:
			return foe
	return null


func _physics_process(delta: float) -> void:
	_age += delta
	_hold_bodies()
	if _age < _GATHER_TIME:
		return
	if _target != null and _target.is_alive():
		var gap: Vector3 = (_target.get_position() - global_position).slide(Vector3.UP)
		var room: float = _REACH + (_target.get_boss().radius if _target.get_boss() != null else 0.3)
		if gap.length() <= room:
			_break(_target)
			return
		direction = gap.normalized()
	var step: float = _SPEED * delta
	_travelled += step
	var next: Vector3 = global_position + direction * step
	if not _horde.nav.is_walkable_at(next + direction * 0.8) or _travelled > reach or _age > _MAX_TIME:
		_break(null)
		return
	next.y = lerpf(global_position.y, _horde.nav.height_at(next), minf(delta * 12.0, 1.0))
	global_position = next
	_brush(_REACH)
	_dust_wait -= delta
	if _dust_wait <= 0.0:
		_dust_wait = 0.07
		FrostFx.mist(self, global_position, 0.8)
		FrostFx.chips(self, global_position + Vector3.UP * 0.3)


## Throws aside those it reaches, each one once.
func _brush(radius: float) -> void:
	var agents: HordeAgents = _horde.agents
	for index in _horde.query_circle(global_position, radius):
		if not _touched.has(agents.serials[index]):
			_touched[agents.serials[index]] = true
			var away: Vector3 = (agents.positions[index] - global_position).slide(Vector3.UP).normalized()
			_horde.damage_agent(index, brush_hit, (away + direction * 0.5).normalized())


## Keeps the bodies in two rings, one above the other, and Frozen.
func _hold_bodies() -> void:
	var agents: HordeAgents = _horde.agents
	for n in bodies.size():
		var index: int = agents.find(bodies[n])
		if index == -1:
			continue
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * (n % 4) / 4.0 + (0.8 if n >= 4 else 0.0))
		var slot: Vector3 = global_position + out * (0.75 if n < 4 else 0.5) + Vector3.UP * (0.1 if n < 4 else 1.0)
		_horde.bodies.carry(index, slot, _DRAW_SPEED)
		var time: int = index * Status.COUNT + Status.Kind.FROZEN
		agents.status_times[time] = maxf(agents.status_times[time], 0.5)


func _process(_delta: float) -> void:
	var grown: float = smoothstep(_GATHER_TIME * 0.3, _GATHER_TIME, _age)
	for n in _CHUNKS:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, n * 2.4)
		var height: float = 0.35 + 1.5 * n / _CHUNKS
		var size: float = lerpf(1.25, 0.65, float(n) / _CHUNKS) * grown
		var turn: Basis = Basis.from_euler(Vector3(n * 1.3, n * 2.1, n * 0.7)).scaled(Vector3.ONE * maxf(size, 0.01))
		_ice.set_instance_transform(n, Transform3D(turn, out * 0.35 + Vector3.UP * height))
		_ice.set_instance_color(n, FrostLook.TINT)
		_ice.set_instance_custom_data(n, Color(n * 0.13, 0.15 + 0.6 * (1.0 - grown), 0.0, 0.0))


func _break(foe: Foe) -> void:
	if foe != null:
		foe.strike(hit, direction)
	_brush(_BREAK_RADIUS)
	Destruction.blast(get_tree(), global_position + direction, _BREAK_RADIUS, hit.force * 1.6)
	_scatter()
	FrostFx.burst(self, global_position, _BREAK_RADIUS + 0.8)
	IceSpikes.ring(self, global_position, 1.3, 1.3, 0.2)
	GameEvents.camera_shake_requested.emit(0.35)
	HitStop.stop(0.04)
	Sfx.play(&"blast", -4.0)
	queue_free()


## The bodies slide on, evenly over the whole circle.
func _scatter() -> void:
	var slides: IceSlides = IceSlides.of(self)
	var first: float = randf() * TAU
	var push: IceSlides.Push = null if slides == null else slides.make_push(hit.source)
	for n in bodies.size():
		var index: int = _horde.agents.find(bodies[n])
		if index == -1 or _horde.agents.healths[index] <= 0.0:
			continue
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, first + TAU * n / bodies.size())
		if slides == null:
			_horde.bodies.let_go(index)
			continue
		_horde.bodies.set_on_floor(index)
		slides.forgive(bodies[n])
		slides.start(index, way, push, _SLIDE_SPEED)
