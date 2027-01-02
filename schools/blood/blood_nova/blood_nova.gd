extends Ability
## Blood Nova: with enemies close, the player pays health, and a wave of their own
## blood runs outward and wounds everything near.
##
##   blood_nova.tres       its numbers, upgrades and forms
##   blood_ring_wave.gd    one wave: whom it hits, and that it can come back
##   look/                 the wall of blood
##
## Values read from the data file: damage, cooldown, radius, wounds, cost
## (health), kill_heal (health for each enemy the ring kills).
## Switches: shared_pain, widens, blood_moon, red_communion.
## Switch that Heartbeat sets: returns (Double Beat: the ring runs back in and
## hits those behind it).
## penitent (Martyr): seconds in which a break of the barrier sends the ring
## out again. It also starts at the barrier's edge.

## The ring goes off when an enemy is this far inside it.
const _TRIGGER_SHARE: float = 0.75
const _LOW_HEALTH: float = 0.5
const _MOON_TIME: float = 4.0
const _MOON_WEIGHT: int = 2
const _COMMUNION_RANGE: float = 30.0
const _MOST_THREADS: int = 10

## Damage the player took since the last nova.
var _pain: float = 0.0
## The size and damage of the last ring, for its repeats.
var _ring_radius: float = 0.0
var _ring_damage: float = 0.0
var _moon_left: float = 0.0
var _moon: Node3D
var _horde: HordeSim


func _ready() -> void:
	player.health.damaged.connect(_on_player_hurt)


func _exit_tree() -> void:
	if _moon_left > 0.0:
		_end_moon()


func _physics_process(delta: float) -> void:
	super(delta)
	if _moon_left > 0.0:
		_moon_left -= delta
		if _moon_left <= 0.0:
			_end_moon()


func _activate() -> bool:
	var radius: float = scaled_area(value("radius", 3.0))
	var is_low: bool = player.health.get_ratio() < _LOW_HEALTH
	if is_on("widens") and is_low:
		radius *= 2.0
	if is_on("penitent"):
		radius += MartyrRule.EDGE
	if not Targeting.found(Targeting.nearest_touching(self, global_position, radius * _TRIGGER_SHARE)):
		return false
	var strength: float = player.blood.pay(value("cost", 4.0))
	var damage: float = value("damage")
	if is_on("shared_pain"):
		damage += _pain
		_pain = 0.0
	if is_on("blood_moon"):
		_start_moon()
	_ring_radius = radius
	_ring_damage = damage * strength
	_send_ring()
	if strength >= 1.0:
		SpilledBlood.of(self).spill(player.global_position, 0.8)
	Sfx.play(&"cleave", -4.0)
	return true


## An extra projectile is one more ring, just after. It costs nothing.
func _repeat() -> void:
	_send_ring()


func _send_ring() -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, _ring_damage, 5.0)
	hit.wounds = maxi(int(value("wounds", 1.0)), 1)
	var ring: BloodRingWave = BloodRingWave.release(player, player.global_position, _ring_radius, hit, value("kill_heal"))
	ring.returns = is_on("returns")
	if is_on("penitent"):
		MartyrRule.await_break(self, value("penitent"), _ring_radius, hit, value("kill_heal"))


## Every wound counts double while the moon is up.
func _start_moon() -> void:
	_horde = HordeSim.find(self)
	_horde.wounds.rules.weight = _MOON_WEIGHT
	_moon_left = _MOON_TIME
	if _moon != null:
		return
	_moon = Node3D.new()
	var disc: MeshInstance3D = BloodLook.make_visual(BloodLook.get_drop(), BloodLook.liquid(0.03, 0.0, 1.6))
	disc.scale = Vector3.ONE * 0.6
	_moon.add_child(disc)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = BloodLook.LIGHT
	light.light_energy = 1.6
	light.omni_range = 11.0
	_moon.add_child(light)
	_moon.position = Vector3.UP * 3.1
	_moon.scale = Vector3.ONE * 0.1
	add_child(_moon)
	_moon.create_tween().tween_property(_moon, "scale", Vector3.ONE, 0.3)


func _end_moon() -> void:
	_moon_left = 0.0
	if is_instance_valid(_horde):
		_horde.wounds.rules.weight = 1
	if _moon != null:
		_moon.queue_free()
		_moon = null


func _on_player_hurt(amount: float) -> void:
	_pain += amount
	if _moon_left > 0.0 and is_on("red_communion"):
		_share_wound(amount)


## Every Bleeding enemy in the room feels what the player felt.
func _share_wound(amount: float) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, amount, 1.0)
	hit.wounds = 0
	hit.is_secondary = true
	hit.source = &"red_communion"
	var threads: int = 0
	var chest: Vector3 = player.global_position + Vector3.UP * 1.1
	for index in _horde.query_circle(player.global_position, _COMMUNION_RANGE):
		if _horde.agents.wounds[index] == 0:
			continue
		if threads < _MOST_THREADS:
			threads += 1
			BloodFx.tendril(self, chest, _horde.get_agent_position(index) + Vector3.UP, 0.06)
		_horde.damage_agent(index, hit, Vector3.ZERO)
	for enemy in Hits.get_big_enemies(self):
		if enemy.status.wounds > 0 and enemy.get_flat_distance_to(player.global_position) <= _COMMUNION_RANGE:
			enemy.take_hit(hit, Vector3.ZERO)
