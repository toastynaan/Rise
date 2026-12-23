extends ManualSkill
## Crown of Thorns, the Martyr class skill. The player pays a quarter of their
## health, and thorns of blood grow from the barrier. Light enemies that touch
## them stick and are carried along, and each takes one blow for the player.
## At the end they fall off and their wounds burst. Heavy enemies and bosses are
## wounded and do not stick.
##
## With "hurled_back" (Epic) a body that takes a blow is thrown at the striker.
## With "hedge_of_thorns" (Mythic) the end sends a ThornHedge outward.
##
## Values read from the data file: cooldown, damage, time, bodies, wounds, reach.

const _PRICE: float = 0.25
const _HEAVY_GAP: float = 1.0
const _CARRY_SPEED: float = 32.0
const _RING: float = 1.35
## Bodies hang in front and at the sides, never between camera and player.
const _ARC: float = 4.0
const _HURL_WORTH: float = 1.5
const _HURL_RADIUS: float = 1.6
const _HEDGE_REACH: float = 11.0
const _HEDGE_WORTH: float = 1.6
const _HEDGE_FORCE: float = 11.0
const _TURN: float = 0.7

var _left: float = 0.0
var _strength: float = 1.0
## How many have stuck since the skill was used.
var _taken: int = 0
## Serials of the bodies that hang, one for each place. -1 is a free place.
var _bodies: Array[int] = []
## Blows caught since the last tick: [serial of the body, who struck].
var _due: Array[Array] = []
var _heavy_cuts: CutOnce = CutOnce.new()
var _horde: HordeSim
var _thorns: MeshInstance3D


func is_on() -> bool:
	return _left > 0.0


func count_bodies() -> int:
	return _bodies.size() - _bodies.count(-1)


func _ready() -> void:
	player.barrier.free_catchers.append(_catch)
	_heavy_cuts.again_after = _HEAVY_GAP


func _exit_tree() -> void:
	player.barrier.free_catchers.erase(_catch)
	_let_go_of_all()
	if _thorns != null:
		_thorns.queue_free()


func _on_pressed() -> void:
	_horde = HordeSim.find(self)
	if _horde == null or is_on():
		return
	_strength = player.blood.pay(player.health.get_current_health() * _PRICE)
	_left = value("time", 5.0)
	_taken = 0
	_bodies.clear()
	_bodies.resize(int(value("bodies", 12.0)))
	_bodies.fill(-1)
	_due.clear()
	_show_thorns()
	BloodFx.burst(self, player.global_position, 2.4)
	Sfx.play(&"grasp")
	Sfx.play(&"cleave", -4.0)
	start_cooldown()


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_on():
		return
	_left -= delta
	_spend_bodies()
	_stick()
	_carry()
	_wound_heavies()
	_thorns.rotate_y(_TURN * delta)
	if _left <= 0.0:
		_finish()


## A body stays on its thorn until it has taken its blow or time is up.
func _stick() -> void:
	var limit: int = _bodies.size()
	if _taken >= limit:
		return
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * 0.3 * _strength, 0.0)
	hit.wounds = int(value("wounds", 2.0))
	var agents: HordeAgents = _horde.agents
	for serial in _find_light():
		var index: int = agents.find(serial)
		if index == -1 or _taken >= limit:
			continue
		_bodies[_bodies.find(-1)] = serial
		_taken += 1
		BloodFx.spray(self, agents.positions[index] + Vector3.UP, RiftSpots.flat(agents.positions[index] - player.global_position).normalized(), 0.8)
		Sfx.play(&"impact", -12.0)
		_horde.damage_agent(index, hit, Vector3.ZERO)


func _find_light() -> Array[int]:
	var found: Array[int] = []
	for index in _horde.query_circle(player.global_position, value("reach", 1.7)):
		var serial: int = _horde.agents.serials[index]
		if not _horde.is_agent_heavy(index) and serial not in _bodies and _horde.agents.throw_marks[index] & ForceThrows.Mark.CARRIED == 0:
			found.append(serial)
	return found


func _carry() -> void:
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	for n in _bodies.size():
		var index: int = _horde.agents.find(_bodies[n]) if _bodies[n] != -1 else -1
		if index == -1:
			_bodies[n] = -1
			continue
		var angle: float = _ARC * ((n * 5 % _bodies.size() + 0.5) / _bodies.size() - 0.5)
		var place: Vector3 = player.global_position + ahead.rotated(Vector3.UP, angle) * _RING
		place.y += 0.15 + 0.3 * (n % 2)
		_horde.bodies.carry(index, place, _CARRY_SPEED)


func _wound_heavies() -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _strength, 4.0)
	hit.wounds = int(value("wounds", 2.0))
	for foe in LightningTargets.around(self, player.global_position, value("reach", 1.7)):
		var index: int = foe.get_index()
		if index != -1 and not _horde.is_agent_heavy(index):
			continue
		if not _heavy_cuts.was_cut(foe.get_key()):
			_heavy_cuts.spare(foe.get_key())
			foe.strike(hit, RiftSpots.flat(foe.get_position() - player.global_position).normalized())


## AegisBarrier asks before anyone else. The body nearest to the blow takes it.
func _catch(blow: AegisBlow) -> bool:
	if not is_on():
		return false
	var best: int = -1
	var best_facing: float = -INF
	for n in _bodies.size():
		var index: int = _horde.agents.find(_bodies[n]) if _bodies[n] != -1 else -1
		if index == -1:
			continue
		var facing: float = RiftSpots.flat(_horde.agents.positions[index] - player.global_position).normalized().dot(blow.way)
		if facing > best_facing:
			best_facing = facing
			best = n
	if best == -1:
		return false
	blow.catcher = definition.id
	_due.append([_bodies[best], blow.striker])
	_bodies[best] = -1
	return true


## The bodies that took a blow come off the crown.
func _spend_bodies() -> void:
	var due: Array[Array] = _due
	_due = []
	for one in due:
		var index: int = _horde.agents.find(one[0])
		if index == -1:
			continue
		var striker: Foe = one[1]
		var place: Vector3 = _horde.agents.positions[index]
		var out: Vector3 = RiftSpots.flat(place - player.global_position).normalized()
		_drop(index)
		BloodFx.spray(self, place + Vector3.UP, out, 1.3)
		if player.traits.has(&"hurled_back") and striker != null and striker.is_alive() and striker.get_key() != one[0]:
			_horde.bodies.force.lob(index, striker.get_position(), value("damage") * _HURL_WORTH * _strength, _HURL_RADIUS, definition.id)
			continue
		_horde.damage_agent(index, make_hit(HitInfo.Kind.BLUNT, value("damage") * _strength, 5.0), out)


func _drop(index: int) -> void:
	_horde.agents.throw_marks[index] &= ~ForceThrows.Mark.CARRIED
	_horde.bodies.let_go(index)


func _finish() -> void:
	_left = 0.0
	var serials: Array[int] = _bodies.duplicate()
	_let_go_of_all()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _strength, 5.0)
	hit.bursts_wounds = true
	for serial in serials:
		var index: int = _horde.agents.find(serial) if serial != -1 else -1
		if index != -1:
			_horde.damage_agent(index, hit, RiftSpots.flat(_horde.agents.positions[index] - player.global_position).normalized())
	BloodFx.burst(self, player.global_position, 2.6)
	Sfx.play(&"kill", -4.0)
	_hide_thorns()
	if player.traits.has(&"hedge_of_thorns"):
		_grow_hedge()


func _grow_hedge() -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _HEDGE_WORTH * _strength, _HEDGE_FORCE)
	hit.source = &"hedge_of_thorns"
	hit.throws = true
	hit.bursts_wounds = true
	ThornHedge.grow(self, player.global_position, _HEDGE_REACH, hit)
	GameEvents.camera_shake_requested.emit(0.5)
	Sfx.play(&"impact", -2.0)


func _let_go_of_all() -> void:
	if _horde == null or not is_instance_valid(_horde):
		return
	for serial in _bodies:
		var index: int = _horde.agents.find(serial) if serial != -1 else -1
		if index != -1:
			_drop(index)
	_bodies.fill(-1)


func _show_thorns() -> void:
	if _thorns == null:
		_thorns = BloodLook.make_visual(ThornLook.crown(15, 0.62, 0.75, 0.45), BloodLook.liquid(0.01, 0.0, 0.4))
		player.add_child(_thorns)
	_thorns.visible = true
	_thorns.scale = Vector3.ONE * 0.2
	_thorns.create_tween().tween_property(_thorns, "scale", Vector3.ONE, 0.18)


func _hide_thorns() -> void:
	var motion: Tween = _thorns.create_tween()
	motion.tween_property(_thorns, "scale", Vector3(1.6, 0.1, 1.6), 0.18)
	motion.tween_callback(_thorns.hide)
