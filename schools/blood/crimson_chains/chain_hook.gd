class_name ChainHook
extends Node3D
## One chain of Crimson Chains. A barbed hook of hard blood is shot at an enemy and pulls
## its chain behind it. Where it hits, chains shoot out of the body into the ground. The
## enemy cannot walk away, and the chains cut it twice a second.
##
## Made in code by crimson_chains.gd: set the values below, add it to the level at the
## hand that shoots it, and call shoot(). How it looks is in look/chain_bonds.gd.

enum State { FLYING, HOLDING, GONE }

const WOUND_GAP: float = 0.5
const _SPEED: float = 42.0
const _HIT_REACH: float = 0.5
const _LONGEST_FLIGHT: float = 1.2
const _CHEST: float = 1.05
const _LINK_WIDTH: float = 0.1
## How far the enemy can strain against its chains.
const _LEASH: float = 0.4
## Short Leash: how near to the others it is pulled, and how fast.
const _REELED: float = 0.9
const _REEL_PACE: float = 3.5
const _MOST_PULL: float = 12.0
## Razor Links: how close to a chain it cuts.
const _RAZOR_WIDTH: float = 0.45
## How far it looks for another enemy, when its own is gone.
const _NEXT_RANGE: float = 6.0

var hit: HitInfo
## Razor Links: what the chains do to those who run into them. Null for none.
var razor_hit: HitInfo
var duration: float = 3.5
## One Flesh: this share of what its enemy suffers goes to those on the other chains.
var shares: float = 0.0
var is_short: bool = false
## Takes hold of another enemy when its own dies.
var is_greedy: bool = false
## Heartstring: called with its enemy when the time is up.
var on_burst: Callable
## All chains of the same volley, this one too.
var volley: Array[ChainHook] = []
var player: PlayerController
var prey: Prey
var state: State = State.FLYING

var _way: Vector3 = Vector3.FORWARD
var _age: float = 0.0
var _flown_for: float = 0.0
var _wound_wait: float = 0.0
## Where its enemy is nailed down.
var _spot: Vector3 = Vector3.ZERO
## Where the chain behind the hook begins, once it is no longer the hand.
var _tied_to: Vector3 = Vector3.INF
var _health: float = 0.0
var _razor: CutOnce = CutOnce.new()
var _horde: HordeSim
var _head: MeshInstance3D
var _line: BloodStrand
var _bonds: ChainBonds


func shoot(at: Prey) -> void:
	prey = at
	_horde = HordeSim.find(self)
	_razor.again_after = WOUND_GAP
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_head = BloodLook.make_visual(BloodCrystal.get_spear_head(), BloodSpearLook.get_crystal())
	_head.scale = Vector3.ONE * 0.62
	_head.set_instance_shader_parameter("heat", 1.0)
	add_child(_head)
	_throw_line()
	_way = (_get_chest() - global_position).normalized()
	BloodSplash.hit(self, global_position, _way, 0.6)


## Two strings that cross look like the links of a chain.
func _throw_line() -> void:
	_line = BloodStrand.make(_LINK_WIDTH, 2, 0.0)
	add_child(_line)


func _physics_process(delta: float) -> void:
	match state:
		State.FLYING:
			_fly(delta)
		State.HOLDING:
			_hold(delta)


# --- In flight ----------------------------------------------------------------

func _fly(delta: float) -> void:
	_flown_for += delta
	if not prey.is_alive() and not _find_next() or _flown_for > _LONGEST_FLIGHT:
		_end()
		return
	var goal: Vector3 = _get_chest()
	var gap: Vector3 = goal - global_position
	var step: float = _SPEED * delta
	if gap.length() <= step + _HIT_REACH * prey.get_size():
		_catch()
		return
	_way = gap.normalized()
	global_position += _way * step


func _find_next() -> bool:
	var skip: Dictionary = {}
	for other in volley:
		if is_instance_valid(other) and other.prey != null:
			skip[other.prey.key] = true
	var next: Prey = Prey.nearest(self, global_position, _NEXT_RANGE, skip)
	if next == null:
		return false
	prey = next
	return true


func _catch() -> void:
	state = State.HOLDING
	_spot = prey.get_place()
	_wound_wait = 0.0
	_health = prey.get_health()
	_line.let_go(0.3)
	BloodSplash.hit(self, global_position, _way, 1.2)
	BloodFx.ring(self, _spot, 1.1 * prey.get_size())
	if is_instance_valid(_bonds):
		_bonds.let_go()
	_bonds = ChainBonds.new()
	_bonds.has_heart = on_burst.is_valid()
	add_child(_bonds)
	_bonds.nail(_horde, _spot, _way, prey.get_size())
	Sfx.play(&"impact", -9.0)


# --- While it holds -----------------------------------------------------------

func _hold(delta: float) -> void:
	_age += delta
	if _age >= duration:
		if on_burst.is_valid() and prey.is_alive():
			on_burst.call(prey)
		_end()
		return
	if not prey.is_alive():
		_lose_prey()
		return
	global_position = _get_chest()
	if shares > 0.0:
		_share_pain()
	if is_short:
		_reel_in(delta)
	_hold_back()
	_wound_wait -= delta
	if _wound_wait <= 0.0:
		_wound_wait = WOUND_GAP
		_bonds.pull_tight()
		prey.strike(hit, Vector3.ZERO)
	if razor_hit != null:
		_razor.spare(prey.key)
		for end in _bonds.get_ends():
			_razor.strip(self, _spot, end, _RAZOR_WIDTH, razor_hit, Vector3.ZERO)
	_health = prey.get_health()


## Its enemy is dead. Greedy: the hook flies on out of the body, to the next one.
func _lose_prey() -> void:
	if not is_greedy or not _find_next():
		_end()
		return
	_bonds.let_go()
	_bonds = null
	state = State.FLYING
	_flown_for = 0.0
	_tied_to = global_position
	_throw_line()


## An enemy that strains against its chains is pulled back.
func _hold_back() -> void:
	var index: int = prey.get_index()
	if index == -1:
		prey.boss_slow(0.5, WOUND_GAP)
		return
	var gap: Vector3 = (_spot - prey.get_place()).slide(Vector3.UP)
	if gap.length() <= _LEASH:
		return
	var agents: HordeAgents = _horde.agents
	var pace: float = minf((gap.length() - _LEASH) * 9.0 + 2.5, _MOST_PULL) * minf(_horde.enemy_types[agents.type_ids[index]].knockback_scale * 1.5, 1.0)
	agents.knock_x[index] = gap.normalized().x * pace
	agents.knock_z[index] = gap.normalized().z * pace


## Short Leash. Everyone on the chains of one volley is pulled to their middle.
func _reel_in(delta: float) -> void:
	var middle: Vector3 = Vector3.ZERO
	var count: int = 0
	for other in volley:
		if is_instance_valid(other) and other.state == State.HOLDING:
			middle += other._spot
			count += 1
	middle /= maxi(count, 1)
	var gap: Vector3 = (middle - _spot).slide(Vector3.UP)
	if gap.length() <= _REELED:
		return
	var next: Vector3 = _spot + gap.normalized() * minf(_REEL_PACE * delta, gap.length() - _REELED)
	if _horde.nav.is_walkable_at(next):
		_spot = next
		_bonds.move_to(_horde, _spot)


## One Flesh. What the chains have dealt themselves does not count.
func _share_pain() -> void:
	var lost: float = _health - prey.get_health()
	if lost < 0.5:
		return
	var echo: HitInfo = HitInfo.new()
	echo.damage = lost * shares
	echo.school = hit.school
	echo.source = hit.source
	echo.is_secondary = true
	for other in volley:
		if is_instance_valid(other) and other != self and other.state == State.HOLDING and other.prey.is_alive():
			other.prey.strike(echo, Vector3.ZERO)
			# That is no pain to hand on again.
			other._health = other.prey.get_health()


func _end() -> void:
	state = State.GONE
	set_physics_process(false)
	if is_instance_valid(_line):
		_line.let_go()
	if is_instance_valid(_bonds):
		_bonds.let_go()
	BloodSplash.shatter(self, global_position, Vector3.UP, 7, 0.2)
	queue_free()


func _get_chest() -> Vector3:
	return prey.get_place() + Vector3.UP * _CHEST * prey.get_size()


# --- What one sees of it ------------------------------------------------------

func _process(_delta: float) -> void:
	if absf(_way.y) < 0.98:
		_head.look_at(global_position + _way)
		_head.scale = Vector3.ONE * 0.62
	if state == State.HOLDING:
		_bonds.show_on(global_position, _age)
	elif state == State.FLYING and is_instance_valid(_line):
		_show_line()


## The chain behind the hook sways a little, and is straight where the hook pulls.
func _show_line() -> void:
	const POINTS: int = 14
	var from: Vector3 = _tied_to
	if from == Vector3.INF:
		from = player.global_position + Vector3.UP * 1.15
	var side: Vector3 = _way.cross(Vector3.UP)
	var points: PackedVector3Array = PackedVector3Array()
	var widths: PackedFloat32Array = PackedFloat32Array()
	for n in POINTS:
		var share: float = float(n) / (POINTS - 1)
		var sway: float = sin(share * 11.0 - _flown_for * 40.0) * 0.16 * sin(share * PI)
		points.append(from.lerp(global_position, share) + side * sway + Vector3.DOWN * sin(share * PI) * 0.12)
		widths.append(lerpf(0.6, 1.0, share))
	_line.show_path(points, widths)
