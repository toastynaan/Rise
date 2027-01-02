class_name BigEnemy
extends CharacterBody3D
## The body of an enemy that is a real scene node: an adventurer mini-boss
## or the floor guardian. Swarm enemies do not use this.
##
## Attach to a CharacterBody3D with children:
##
##   (root)                    <- this script. In group "big_enemies".
##   ├── CollisionShape3D
##   ├── Body (MeshInstance3D) <- mannequin_display.gd
##   ├── Health (Node)         <- health_component.gd
##   └── AI (Node)             <- the enemy's brain, for example knight_ai.gd
##
## Player attacks reach it through Hits. It cannot be thrown, pulled,
## executed or sliced while alive. It can burn, be chilled and be
## corrupted. See BossStatus. Cuts take its armor off side by side. See
## ArmorSides.

signal died(enemy: BigEnemy)

const GROUP: String = "big_enemies"
const _STOP_GUARD: int = 3

@export var display_name: String = "Adventurer"
## Under the name of a boss. Empty for everyone else.
@export var title: String = ""
## How wide the enemy is for attacks, in meters.
@export var radius: float = 0.8
## Size of the body compared to a Crawler.
@export var body_scale: float = 1.6
@export var tint: Color = Color(0.45, 0.5, 0.62)
@export var xp_value: int = 150
@export var gravity: float = 28.0
## The gap the enemy leaves between its body and the player, in meters.
@export var personal_space: float = 1.2
## Closer than this the enemy walks straight at the player.
@export var direct_range: float = 9.0
## How fast it turns while it walks, in degrees per second. 0 is at once.
@export var turn_speed: float = 0.0

var status: BossStatus = BossStatus.new()
## The sides that have lost their armor, one bit per ArmorSides.Side.
var openings: int = 0
## The next attack is prepared this many seconds longer. Then it is 0 again.
var late_by: float = 0.0

## The tick from which its attack can be stopped again.
var _stop_guard: int = 0

@onready var health: HealthComponent = $Health
@onready var _body: MannequinDisplay = $Body


func _ready() -> void:
	add_to_group(GROUP)
	_body.tint = tint
	_body.scale = Vector3.ONE * body_scale
	_body.refresh_tint()
	health.died.connect(_on_died)


func is_alive() -> bool:
	return not health.is_dead()


func _physics_process(delta: float) -> void:
	var burn: float = status.step(delta)
	if burn > 0.0 and is_alive():
		_lose_health(burn, &"burning")


func take_hit(hit: HitInfo, direction: Vector3) -> void:
	_strike(hit, direction)
	if hit.strikes_twice:
		SlashFlash.repeat(self, global_position, direction)
		_strike(hit, direction)
	if hit.strikes_back:
		SlashFlash.repeat(self, global_position, -direction)
		_strike(hit, -direction)


func _strike(hit: HitInfo, direction: Vector3) -> void:
	if not is_alive():
		return
	var damage: float = hit.damage * status.get_damage_scale()
	damage *= HordeSim.find(self).hit_bonus.get_scale(global_position - direction * radius, health.get_ratio())
	var is_cut: bool = hit.kind == HitInfo.Kind.CUT
	if is_cut and (hit.finds_gap or ArmorSides.is_open(openings, direction, _body.rotation.y)):
		damage *= ArmorSides.OPEN_DAMAGE
		var steel: ColdSteelRule = HordeSim.find(self).status.ice.steel
		if steel != null:
			steel.note_boss_cut(self, hit, damage)
	var shock: ShockRules = HordeSim.find(self).status.shock
	if status.has(Status.Kind.SHOCKED) and shock.arcs.is_open and not hit.is_secondary and hit.slow <= 0.0:
		shock.discharge_boss(self, hit)
	if hit.school == Schools.School.LIGHTNING:
		_note_lightning()
		if hit.slow > 0.0:
			shock.currents.slow(Foe.from_boss(self), hit)
		if hit.stun_time > 0.0:
			shock.currents.take(Foe.from_boss(self), hit)
		if not hit.is_secondary:
			shock.struck.emit(global_position, hit)
	var thermal: ThermalShockRule = ThermalShockRule.find(self)
	if thermal != null and thermal.react_boss(self, hit):
		pass
	elif hit.status == Status.Kind.FROZEN:
		HordeSim.find(self).status.ice.freeze_boss(self, hit.status_time)
	else:
		status.apply(hit)
	HordeSim.find(self).status.marks.note_boss_hit(self, hit, damage)
	_lose_health(damage, hit.source)
	_body.flash(hit.school)
	var shows_mark: bool = health.get_current_health() > 0.0 or HordeDamage.MARKS_DEATHS
	if shows_mark:
		ImpactFx.show_hit(self, global_position + Vector3.UP * body_scale * 1.05 - direction * radius, direction, hit, hit.force > 12.0)
	if is_cut and shows_mark:
		SteelSparks.fire(self, global_position + Vector3.UP * body_scale - direction * radius, -direction)
	if hit.school == Schools.School.FORCE and not hit.is_secondary and status.wounds > 0:
		var grip: BloodgripRule = HordeSim.find(self).wounds.grip
		if grip != null:
			grip.note_boss_hit(self)
	if hit.school == Schools.School.FORCE and hit.force > 0.0 and not hit.is_secondary and is_alive():
		var out: OutOfBodyRule = OutOfBodyRule.find(self)
		if out != null:
			out.take_boss(self, direction)
	if status.wounds > 0 and not hit.is_secondary:
		var vein: OpenVeinRule = HordeSim.find(self).wounds.vein
		if vein != null:
			vein.note_boss_hit(self, hit)
	if hit.wounds > 0:
		HordeSim.find(self).wounds.open_boss(self, hit.wounds, hit.get_wound_damage())
	if hit.bursts_wounds:
		HordeSim.find(self).wounds.burst_boss(self)
	if is_cut and is_alive():
		_open_armor(hit, direction)


## Storm Edge: lightning drives in the blades that stand in it.
func _note_lightning() -> void:
	var edge: StormEdgeRule = StormEdgeRule.find(self)
	if edge != null:
		edge.note_lightning(-get_instance_id())


## The way its body faces.
func get_yaw() -> float:
	return _body.rotation.y


func _open_armor(hit: HitInfo, direction: Vector3) -> void:
	var after: int = ArmorSides.open(openings, hit, direction, _body.rotation.y, health.get_ratio())
	if after == openings:
		return
	openings = after
	_body.show_missing(after << MannequinSpec.PART_COUNT)
	ArmorShards.burst(Level.of(self), global_position + Vector3.UP * body_scale * 1.2, -direction, body_scale)


func _lose_health(amount: float, source: StringName) -> void:
	var log: DamageLog = DamageLog.find(self)
	if log != null:
		log.record(source, minf(amount, health.get_current_health()))
	var ice: IceRules = IceRules.find(self)
	if ice != null:
		ice.note_boss_damage(self, amount)
		MarkRules.find(self).note_boss_loss(self, amount)
	health.take_damage(amount)


## Covers the body with ice. `bits` come from IceRules.
func show_ice(bits: int) -> void:
	_body.show_ice(bits)


## Its brain asks this as it starts to prepare an attack.
func claim_delay() -> float:
	var delay: float = late_by
	late_by = 0.0
	return delay + HordeSim.find(self).strikes.get_boss_delay(self)


## True for one that fights from afar: an Archer or a Mage.
func is_shooter() -> bool:
	return get_node("AI").has_method("interrupt")


## Stops the attack an Archer or a Mage is preparing, once in three seconds.
## Returns false if there was none, or it is no shooter.
func interrupt() -> bool:
	if not is_shooter() or Engine.get_physics_frames() < _stop_guard or not get_node("AI").call("interrupt"):
		return false
	_stop_guard = Engine.get_physics_frames() + _STOP_GUARD * Engine.physics_ticks_per_second
	return true


## Turns the body to face a flat direction.
func face(direction: Vector3) -> void:
	if direction.length_squared() > 0.0001:
		_body.rotation.y = atan2(-direction.x, -direction.z)


## The same, no faster than its `turn_speed`. `share` slows it further.
func turn(direction: Vector3, delta: float, share: float = 1.0) -> void:
	if turn_speed <= 0.0:
		face(direction)
	elif direction.length_squared() > 0.0001:
		var goal: float = atan2(-direction.x, -direction.z)
		_body.rotation.y = rotate_toward(_body.rotation.y, goal, deg_to_rad(turn_speed) * share * delta)


## The body on joints that a boss has, or null.
func get_rig() -> BossRig:
	return _body as BossRig


## The flat direction to walk in to reach the player. Straight at them
## when close, otherwise along the swarm's flow field, which knows the way
## around walls.
func get_path_direction(player_position: Vector3) -> Vector3:
	var direct: Vector3 = player_position - global_position
	direct.y = 0.0
	var gap: float = direct.length()
	if gap > direct_range or title != "" and get_room(direct.normalized(), gap) < gap:
		var horde: HordeSim = HordeSim.find(self)
		if horde != null:
			var flow: Vector3 = horde.get_flow_direction(global_position)
			if flow.length_squared() > 0.01:
				return flow.normalized()
	return direct.normalized()


## Walks toward the player at `speed` for one tick. Stops just short of
## them, so a huge body never stands on top of the player.
func walk_toward(player_position: Vector3, speed: float, delta: float) -> void:
	var direction: Vector3 = get_path_direction(player_position)
	if get_flat_distance_to(player_position) <= radius + personal_space:
		turn(direction, delta)
		hold(delta)
		return
	var pace: float = speed * status.get_speed_scale() * EnemyAttacks.tempo
	velocity.x = direction.x * pace
	velocity.z = direction.z * pace
	turn(direction, delta)
	move(delta)


## Stands still for one tick.
func hold(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	move(delta)


func get_flat_distance_to(position: Vector3) -> float:
	var offset: Vector3 = position - global_position
	offset.y = 0.0
	return offset.length()


## How far it can go along a flat line before water or a pit, in meters. At
## most `length`.
func get_room(way: Vector3, length: float) -> float:
	var nav: NavGrid = HordeSim.find(self).nav
	if nav.is_water_at(global_position):
		return length
	var gone: float = 0.0
	while gone < length:
		if nav.is_water_at(global_position + way * (gone + radius)):
			return maxf(gone - 1.0, 0.0)
		gone += 1.0
	return length


## Falls, moves by the current velocity and slides along walls. The boss of a
## floor stops at the edge of a pit, whatever it is doing.
func move(delta: float) -> void:
	if title != "" and get_room(velocity.slide(Vector3.UP).normalized(), 1.0) < 1.0:
		velocity.x = 0.0
		velocity.z = 0.0
	if not is_on_floor():
		velocity.y -= gravity * delta
	move_and_slide()


func _on_died() -> void:
	var gore: DeathDirector = DeathDirector.find(self)
	if get_rig() != null:
		BossFall.begin(self, get_rig())
	elif gore != null:
		var death: DeathInfo = DeathInfo.new()
		death.position = global_position
		death.yaw = _body.rotation.y
		death.body_scale = body_scale
		death.tint = tint
		death.velocity = Vector3.UP * 3.0
		gore.show_big_death(death)
	var orbs: XpOrbs = get_tree().get_first_node_in_group(XpOrbs.GROUP) as XpOrbs
	if orbs != null:
		orbs.add_burst(global_position, xp_value, 12)
	died.emit(self)
	queue_free()
