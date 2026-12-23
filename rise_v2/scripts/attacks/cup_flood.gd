class_name CupFlood
extends RedTide
## The flood of The Spilled Cup: a RedTide with a pale crest of souls, that
## heals the player for everyone it passes.
##
## Made by the skill, which sets the values.

const _LIFE_EACH: float = 0.008
const _EBB_SPEED: float = 15.0
const _EBB_TIME: float = 1.8
const _HOME_REACH: float = 1.6
const _MOST_DROPS: int = 14
const _CREST: float = 1.05

var player: PlayerController
## The most it heals, as a share of full health.
var most_healing: float = 0.1
var ebbs: bool = false
var has_whirlpool: bool = false

var _healed: float = 0.0
var _drops: int = 0
var _is_ebbing: bool = false
var _ebb_left: float = _EBB_TIME


func launch(from: Vector3, direction: Vector3) -> void:
	super(from, direction)
	var look: ShaderMaterial = SoulLook.ghost_material(true)
	look.set_shader_parameter("body", 0.05)
	look.set_shader_parameter("outline", 0.55)
	look.set_shader_parameter("single_strength", 0.8)
	# Only its upper half has the glow of souls.
	look.set_shader_parameter("fray", Vector2(0.7, 1.7))
	var crest: MeshInstance3D = SoulLook.show(_build_wave(), look)
	crest.scale = Vector3(1.0, _CREST, _CREST)
	add_child(crest)


func _physics_process(delta: float) -> void:
	if not _is_ebbing:
		var before: int = _cuts.get_cut().size()
		super(delta)
		_drink(_cuts.get_cut().size() - before)
		return
	_ebb_left -= delta
	var gap: Vector3 = RiftSpots.flat(player.global_position - global_position)
	if gap.length() < _HOME_REACH or _ebb_left <= 0.0:
		_is_ebbing = false
		super._break()
		return
	_direction = gap.normalized()
	global_position += _direction * _EBB_SPEED * delta
	global_position.y = lerpf(global_position.y, _horde.nav.height_at(global_position), 0.25)
	look_at_from_position(global_position, global_position + _direction)
	scale.y = move_toward(scale.y, 0.85, delta * 5.0)
	var side: Vector3 = _direction.cross(Vector3.UP) * half_width
	_drink(_cuts.strip(self, global_position - side, global_position + side, _REACH, hit, _direction))
	_carry_along(side)


## It takes light enemies along on its way back.
func _carry_along(side: Vector3) -> void:
	var agents: HordeAgents = _horde.agents
	for index in _horde.query_circle(global_position, half_width + 1.0):
		if _horde.is_agent_heavy(index) or Hits.distance_to_line(agents.positions[index], global_position - side, global_position + side) > 1.2:
			continue
		agents.knock_x[index] = _direction.x * _EBB_SPEED * 0.75
		agents.knock_z[index] = _direction.z * _EBB_SPEED * 0.75


func _drink(count: int) -> void:
	if count <= 0:
		return
	var share: float = minf(count * _LIFE_EACH, most_healing - _healed)
	if share > 0.0:
		_healed += share
		player.blood.heal_share(share)
	for n in mini(count, 3):
		if _drops < _MOST_DROPS:
			_drops += 1
			BloodFx.draw_in(self, global_position + Vector3(randf_range(-1.0, 1.0), 1.0, randf_range(-1.0, 1.0)), player, 0.24, n * 0.05)


## Called where the flood has run its way.
func _break() -> void:
	if has_whirlpool:
		var pool: BottomlessCup = BottomlessCup.new()
		pool.player = player
		pool.hit = hit
		pool.radius = maxf(half_width * 1.6, 4.5)
		Level.of(self).add_child(pool)
		pool.global_position = RiftSpots.on_floor(_horde, global_position - _direction)
	if not ebbs:
		super()
		return
	_is_ebbing = true
	_cuts.forget()
	BloodFx.burst(self, global_position, half_width)
	Sfx.play(&"well", -3.0)
