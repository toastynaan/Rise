class_name WhitePillar
extends Node3D
## A pillar of white fire that comes down from above: White Heat and what its
## class steps add. It hurts everyone under it as it lands. With `walk_time` it
## stays, and walks through the crowd.
##
##   var pillar: WhitePillar = WhitePillar.new()
##   pillar.radius = 2.0
##   pillar.hit = hit
##   pillar.fall(self, place)

const _FALL: float = 0.14
const _STAND: float = 0.3
const _FADE: float = 0.3
const _HEIGHT: float = 13.0
const _WALK_SPEED: float = 5.0
const _WALK_REACH: float = 14.0
const _GROUP: float = 2.5
const _LOOK_GAP: float = 0.4
const _BEAT: float = 0.1

var radius: float = 1.5
var hit: HitInfo
## Seconds it goes on walking after it has landed, and what it does to those
## it meets.
var walk_time: float = 0.0
var walk_hit: HitInfo
var is_small: bool = false

var _age: float = 0.0
var _has_landed: bool = false
var _way: Vector3 = Vector3.ZERO
var _look_wait: float = 0.0
var _beat: float = 0.0
var _cuts: CutOnce = CutOnce.new()
var _shells: Array[MeshInstance3D] = []


func fall(source: Node, place: Vector3) -> void:
	Level.of(source).add_child(self)
	global_position = place


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cuts.again_after = 0.6
	for n in 1 if is_small else 2:
		var look: ShaderMaterial = FireLook.wall(maxf(radius * 5.0, 6.0), 2.0, 0.85)
		FireLook.make_holy(look)
		look.set_shader_parameter("speed", 3.4)
		look.set_shader_parameter("brightness", 0.6 if is_small else 0.95)
		var shell: MeshInstance3D = FireLook.make_visual(FireLook.tube(), look)
		add_child(shell)
		_shells.append(shell)
	_draw()


func _physics_process(delta: float) -> void:
	_age += delta
	if not _has_landed:
		if _age >= _FALL:
			_land()
		return
	if _is_walking():
		_walk(delta)
	elif _age >= _FALL + walk_time + _STAND + _FADE:
		queue_free()


func _process(_delta: float) -> void:
	_draw()
	FireLights.offer(self, global_position + Vector3.UP * 1.5, 2.0 if not is_small else 0.8)


func _is_walking() -> bool:
	return _age < _FALL + walk_time


func _land() -> void:
	_has_landed = true
	Hits.circle(self, global_position, radius, hit)
	FireFx.ring(self, global_position, radius * 1.5)
	FireFx.glow(self, global_position, radius * 1.1, 1.6)
	FireFx.embers(self, global_position + Vector3.UP)
	if is_small:
		return
	Destruction.blast(get_tree(), global_position, radius, 12.0)
	GameEvents.camera_shake_requested.emit(0.25 + 0.1 * radius)
	Sfx.play(&"blast", -2.0)


## Toward the thickest group, a new look every so often. It never slows down,
## so it goes back and forth through a crowd.
func _walk(delta: float) -> void:
	_look_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = _LOOK_GAP
		var goal: Vector3 = Targeting.densest(self, global_position, _WALK_REACH, _GROUP)
		if Targeting.found(goal):
			var offset: Vector3 = RiftSpots.flat(_get_middle(goal) - global_position)
			_way = offset.normalized() if offset.length() > 0.3 else _way
	var to: Vector3 = global_position + _way * _WALK_SPEED * delta
	var horde: HordeSim = HordeSim.find(self)
	if horde.nav.is_walkable_at(to):
		global_position = RiftSpots.on_floor(horde, to)
	_beat -= delta
	if _beat <= 0.0:
		_beat = _BEAT
		_cuts.ring(self, global_position, 0.0, radius, walk_hit)


## The middle of those who stand around a place.
func _get_middle(place: Vector3) -> Vector3:
	var foes: Array[Foe] = LightningTargets.around(self, place, _GROUP)
	var sum: Vector3 = Vector3.ZERO
	for foe in foes:
		sum += foe.get_position() / foes.size()
	return sum if not foes.is_empty() else place


func _draw() -> void:
	var fallen: float = clampf(_age / _FALL, 0.0, 1.0)
	var fade: float = clampf((_age - _FALL - walk_time - _STAND) / _FADE, 0.0, 1.0)
	var room: float = lerpf(0.15, 1.0, ClearView.get_room(self, global_position + Vector3.UP, radius, radius + 1.5))
	for n in _shells.size():
		var wide: float = radius * (1.0 if n == 0 else 0.55) * (1.0 - fade * 0.6)
		var tall: float = _HEIGHT * (0.3 if is_small else 1.0)
		_shells[n].scale = Vector3(wide, tall, wide)
		_shells[n].position.y = tall * (0.5 + 1.0 - fallen)
		(_shells[n].material_override as ShaderMaterial).set_shader_parameter("opacity", (1.0 - fade) * room)
