class_name PlayerController
extends CharacterBody3D
## The player's body. It owns the velocity and applies all movement.
##
## Attach this script to the Player root. Each child below decides one thing.
## This script asks them and moves the body:
##
##   Player (CharacterBody3D)   In group "player".
##   ├── Input (Node)           <- player_input.gd, reads keys and mouse buttons
##   ├── VisualRoot (Node3D)    <- player_facing.gd, turns the model
##   ├── CameraPivot (Node3D)   <- camera_rig.gd
##   ├── Walk (Node)            <- player_walk.gd, run speed
##   ├── Jump (Node)            <- player_jump.gd, jumping and falling
##   ├── Slide (Node)           <- player_slide.gd, sliding down slopes
##   ├── Tech (Node)            <- player_tech.gd, the moves that take skill
##   ├── CrowdPush (Node)       <- player_crowd_push.gd, the swarm pushes back
##   ├── Health (Node)          <- health_component.gd
##   ├── Death (Node)           <- player_death.gd
##   ├── Stats (Node)           <- player_stats.gd, the six attributes
##   ├── Traits (Node)          <- player_traits.gd, rule changes owned
##   ├── Offense (Node)         <- player_offense.gd, builds every hit
##   ├── Impacts (Node)         <- body_impacts.gd, landing bodies
##   ├── Effects (Node)         <- secondary_effects.gd, kill side effects
##   ├── BladeRules (Node)      <- blade_rules.gd, Blade passives and class steps
##   ├── ForceTraits (Node)     <- force/force_traits.gd, Force's class steps
##   ├── FireRules (Node)       <- fire_rules.gd, Fire passives and class steps
##   ├── FrostRules (Node)      <- frost_rules.gd, Frost passives and class steps
##   ├── LightningRules (Node)  <- lightning_rules.gd, Lightning passives and steps
##   ├── VoidRules (Node)       <- void_rules.gd, Void passives and class steps
##   ├── SoulRules (Node)       <- soul_rules.gd, Soul passives and class steps
##   ├── KiRules (Node)         <- ki_rules.gd, heavy blows, Ki passives and steps
##   ├── Blood (Node)           <- player_blood.gd, Blood's healing and prices
##   ├── BloodRules (Node)      <- blood_rules.gd, Blood passives and class steps
##   ├── Barrier (Node)         <- aegis_barrier.gd, the one barrier of Aegis
##   ├── AegisRules (Node)      <- aegis_rules.gd, answers, Aegis passives and steps
##   ├── Experience (Node)      <- experience.gd, XP and level
##   ├── Abilities (Node3D)     <- ability_loadout.gd, the six automatic slots
##   ├── Skills (Node)          <- skill_slots.gd, the two hand-fired slots
##   ├── DamageLog (Node)       <- damage_log.gd, damage dealt by each ability
##   ├── Souls (Node)           <- souls.gd, the Necromancy resource
##   ├── Fusions (Node)         <- fusions.gd, what two schools make together
##   ├── Classes (Node)         <- player_classes.gd, the current class
##   ├── Passives (Node)        <- player_passives.gd, picked from classes
##   ├── Trophies (Node)        <- player_trophies.gd, finds that stack
##   └── LevelUp (Node)         <- level_up_flow.gd, what a new level gives
##
## The Player root never rotates. Only VisualRoot turns, so collision stays
## the same no matter which way the character faces.

## The feet follow ground that falls away by this much in one tick, so
## running downhill or down a stair never turns into falling.
const _GROUND_SNAP: float = 0.5

## Who moves the player in a tick.
enum Mover { FEET, SLIDE, SKILL }

## Who moved the player last.
var _mover: Mover = Mover.FEET
var _move_direction: Vector3 = Vector3.ZERO
## The same, slowed by the crowd.
var _steering: Vector3 = Vector3.ZERO
## The crowd's push in this tick.
var _push: Vector3 = Vector3.ZERO
## The part of the velocity that is the player's own, over the ground. The
## crowd's push is added on top each tick and is not remembered.
var _run_velocity: Vector3 = Vector3.ZERO
## The velocity this script left behind in the last tick.
var _last_velocity: Vector3 = Vector3.ZERO

# The parts other scripts are allowed to reach, for example `player.stats`.
## Every ability, passive and skill in the game. The player's nodes and
## the screens all read the pool from here.
@export var ability_pool: AbilityPool

@onready var health: HealthComponent = $Health
@onready var stats: PlayerStats = $Stats
@onready var traits: PlayerTraits = $Traits
@onready var offense: PlayerOffense = $Offense
@onready var impacts: BodyImpacts = $Impacts
@onready var experience: Experience = $Experience
@onready var loadout: AbilityLoadout = $Abilities
@onready var skills: SkillSlots = $Skills
@onready var fusions: Fusions = $Fusions
@onready var classes: PlayerClasses = $Classes
@onready var passives: PlayerPassives = $Passives
@onready var trophies: PlayerTrophies = $Trophies
@onready var souls: Souls = $Souls
@onready var blood: PlayerBlood = $Blood
@onready var barrier: AegisBarrier = $Barrier
@onready var damage_log: DamageLog = $DamageLog
@onready var level_up: LevelUpFlow = $LevelUp
@onready var rewards: PlaceRewards = $Rewards
@onready var slide: PlayerSlide = $Slide
@onready var tech: PlayerTech = $Tech

@onready var _input: PlayerInput = $Input
@onready var _facing: PlayerFacing = $VisualRoot
@onready var _camera_rig: CameraRig = $CameraPivot
@onready var _walk: PlayerWalk = $Walk
@onready var _jump: PlayerJump = $Jump
@onready var _crowd: PlayerCrowdPush = $CrowdPush
@onready var _landing: PlayerLanding = $Tech/Landing
@onready var _corners: PlayerCorners = $Tech/Corners
@onready var _steps: PlayerSteps = $Tech/Steps
@onready var _air: AirMoves = $Tech/AirMoves


## The player, from any node in the level. Null if the level has none.
static func find(node: Node) -> PlayerController:
	return node.get_tree().get_first_node_in_group("player") as PlayerController


func _ready() -> void:
	# Each button press goes to the node that handles it.
	_input.jump_pressed.connect(_jump.request)
	_input.skill_primary_pressed.connect(skills.press.bind(SkillSlots.Slot.PRIMARY))
	_input.skill_primary_released.connect(skills.release.bind(SkillSlots.Slot.PRIMARY))
	_input.movement_skill_pressed.connect(skills.press.bind(SkillSlots.Slot.MOVEMENT))
	_input.slide_pressed.connect(slide.press)
	_input.slide_released.connect(slide.release)
	Heroes.give_gift(self)


func _physics_process(delta: float) -> void:
	_take_over_changes()
	_move_direction = _read_move_direction()
	# Not while a skill still carries the player: it would swallow the jump.
	var can_jump: bool = _mover != Mover.SKILL and not skills.blocks_jump()
	if not can_jump:
		_jump.keep_waiting()
	_run_velocity = _air.step(_run_velocity, _move_direction, is_on_floor(), can_jump)
	_move_direction = _air.hold_way(_move_direction, delta)
	_ask_crowd()
	_choose_velocity(is_on_floor(), delta)
	var wanted: Vector3 = _run_velocity
	var before: Vector3 = global_position
	var was_on_floor: bool = is_on_floor()
	move_and_slide()
	if _mover == Mover.SLIDE and floor_snap_length > 0.0:
		# move_and_slide() does this by itself, but not on the way uphill.
		apply_floor_snap()
	if was_on_floor and is_on_floor():
		_steps.soften(before)
	_keep_speed(wanted, delta)
	skills.after_move(is_on_floor())
	_last_velocity = velocity
	_turn(delta)


## Others may set the velocity between two ticks. Zero means that they have
## put the player down somewhere else, as the river does, so the speed of the
## run and of the slide is gone too. Anything else is a new fall, such as a
## bounce on a body.
func _take_over_changes() -> void:
	if velocity == _last_velocity:
		return
	if velocity == Vector3.ZERO:
		_run_velocity = Vector3.ZERO
		slide.cancel()
	elif slide.is_coasting():
		slide.carry(slide.get_flat_velocity())


## The swarm slows the player down and pushes them, unless a skill carries
## them through.
func _ask_crowd() -> void:
	_steering = _move_direction
	_push = Vector3.ZERO
	if skills.ignores_crowd():
		return
	_crowd.update(global_position)
	_steering *= _crowd.get_speed_factor()
	_push = _crowd.get_push()


## Sets the velocity for this tick, and notes who chose it.
func _choose_velocity(on_floor: bool, delta: float) -> void:
	_mover = Mover.FEET
	var can_jump: bool = not skills.blocks_jump()
	var fall: float = velocity.y
	velocity = _run_velocity + Vector3.UP * fall
	if slide.is_active(velocity, on_floor, delta):
		_mover = Mover.SLIDE
		velocity = slide.get_next_velocity(_steering, on_floor, can_jump, delta) + _push
		floor_snap_length = slide.get_snap()
		_run_velocity = slide.get_flat_velocity()
	else:
		floor_snap_length = _GROUND_SNAP
		_run_velocity = _walk.get_next_velocity(_run_velocity, _steering, on_floor, delta)
		velocity = _run_velocity + _push
		velocity.y = _jump.get_next_vertical_speed(fall, on_floor, can_jump, delta)

	# A skill in use may take over the movement, for example a dash.
	var chosen: Vector3 = velocity
	velocity = skills.adjust_velocity(velocity, on_floor, delta)
	if velocity != chosen:
		_mover = Mover.SKILL
		slide.step_aside()

	# On foot this keeps the player from walking up a steep wall. A slide that
	# grazes a wall would lose a third of its way in every such tick.
	floor_block_on_wall = _mover != Mover.SLIDE


## Call after the body has moved. Works out what the walls have left of the
## speed, for the next tick.
func _keep_speed(wanted: Vector3, delta: float) -> void:
	var push: Vector3 = _get_push_left()
	_run_velocity = Vector3(velocity.x - push.x, 0.0, velocity.z - push.z)
	_corners.is_square_hit = false
	if _mover != Mover.SKILL and _steps.climb(wanted):
		_run_velocity = wanted
	elif _mover != Mover.SKILL:
		_run_velocity = _corners.get_past(wanted, _run_velocity, delta)
	_landing.after_move(delta)
	if _mover == Mover.SLIDE:
		slide.after_move(_run_velocity, _corners.is_square_hit)
		_run_velocity = slide.get_flat_velocity()


## The crowd's push without what a wall has stopped of it. Taking that off the
## velocity too would throw the player away from the wall.
func _get_push_left() -> Vector3:
	if not is_on_wall():
		return _push
	var wall: Vector3 = get_wall_normal().slide(Vector3.UP).normalized()
	return _push - wall * minf(_push.dot(wall), 0.0)


func _turn(delta: float) -> void:
	if slide.is_sliding:
		_facing.turn_toward(slide.get_flat_velocity().normalized(), delta)
	elif _move_direction.length() > 0.1:
		_facing.turn_toward(_move_direction, delta)


## Throws the player, for example from a spring in the ground. The flat part
## is added to the speed they have. The upward part replaces it.
func launch(push: Vector3) -> void:
	var flat: Vector3 = push.slide(Vector3.UP)
	_run_velocity += flat
	velocity = Vector3(velocity.x + flat.x, maxf(push.y, velocity.y), velocity.z + flat.z)
	_last_velocity = velocity
	if slide.is_coasting():
		slide.carry(slide.get_flat_velocity() + flat)


func get_horizontal_speed() -> float:
	return Vector3(velocity.x, 0.0, velocity.z).length()


## The direction the character model is facing, flat on the ground.
func get_facing_direction() -> Vector3:
	return _facing.get_direction()


## The direction the player is steering in, relative to the camera. The
## length is between 0 and 1.
func get_move_direction() -> Vector3:
	return _move_direction


func _read_move_direction() -> Vector3:
	var input_vector: Vector2 = _input.get_move_vector()
	var local_direction: Vector3 = Vector3(input_vector.x, 0.0, input_vector.y)
	return _camera_rig.get_flat_basis() * local_direction
