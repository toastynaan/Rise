class_name Summon
extends RefCounted
## One of the player's dead: a warrior, an archer, a giant.
##
## ArmySim owns them all, in `army.summons`. ArmyBrain moves them,
## ArmyCombat makes them strike and ArmyRenderer draws them. Unlike a
## swarm enemy, a summon is an object, so a script may keep one and ask
## `is_alive()` later.

enum State {
	## Climbing out of the floor. Cannot act or be hurt.
	RISING,
	STANDING,
	## Sinking into the floor. Cannot be hurt.
	SINKING,
	## Below the floor or in a shadow. Not drawn, and nothing reaches it.
	HIDDEN,
	## In the air. Cannot act or be hurt. See SummonThrows.
	THROWN,
}

const RISE_TIME: float = 0.7
const SINK_TIME: float = 0.3
## Seconds a strike's movement lasts beyond its blow.
const FOLLOW_THROUGH: float = 0.2
## What a Blood Thrall's kill gives, as a share of the player's full health.
const THRALL_FEEDS: float = 0.01

## What it counts as in the army, an ArmySim.Unit. -1 for a champion.
var unit: int = 0
## Which body it has, an ArmySim.Kind. An Undead Knight is still a warrior.
var kind: int = 0
var type: SummonType
var position: Vector3
## Where it was a tick ago. The renderer blends between the two.
var previous_position: Vector3
var yaw: float = 0.0
var walk_phase: float = 0.0
## How much it strides, from 0 (stands) to 1. Only for the picture.
var stride: float = 0.0

var health: float = 1.0
var max_health: float = 1.0
var flash_left: float = 0.0
var hurt_wait: float = 0.0

var state: State = State.RISING
var state_age: float = 0.0
## Where a sinking summon comes up again. INF leaves it hidden.
var next_place: Vector3 = Vector3.INF
## The hit it deals where it breaks out of the floor. Null for none.
var emerge_hit: HitInfo

## Where it is walking to, and what it wants to hit. INF for nothing.
var goal: Vector3
var aim: Vector3 = Vector3.INF
## Its place on the ring around the player.
var home_angle: float = 0.0
var attack_wait: float = 0.0
## Seconds since it began its strike, or -1.
var strike_age: float = -1.0
## Blood it was raised with: how many wounds each blow opens, and the share
## of the player's full health that a kill gives.
var wounds: int = 0
var feeds: float = 0.0
## A SummonLooks.Look it wears instead of its type's. -1 for none.
var look: int = -1
## Its size now. A warrior that becomes a giant grows into it.
var size: float = 1.0
## Its solid body in the crowd. See HordeBlockers.
var body: HordeBlockers.Blocker = HordeBlockers.Blocker.new()
## True while `body` stands in the horde's list.
var is_solid: bool = false
## Seconds left on each enemy it holds.
var grips: PackedFloat32Array = PackedFloat32Array()

## Seconds until a passing body crumbles. INF for the standing army.
var life_left: float = INF
var damage_scale: float = 1.0
## Set while it is Galvanized: how much faster it walks, and the charge its
## hits leave. See Galvanized.
var haste: float = 1.0
var shock_power: float = 0.0
## True while it is a wraith: it walks through the crowd, Marks and
## executes. See Wraiths.
var is_wraith: bool = false
## The only enemy it fights while that one lives, or null. See StolenShadow.
var foe: Foe
## The physics tick it last copied a cut of the player's. See DeadCuts.
var copied_at: int = -1000
## Makes its next slam wider. Grave Eater feeds it.
var slam_bonus: float = 1.0
## The ability its damage counts for.
var source: StringName = &""
## Runs straight to this place before it does anything else. INF for none.
var march_to: Vector3 = Vector3.INF
## True while an ability moves it and ArmyBrain should not.
var is_led: bool = false
## True while it slips through the crowd and nobody notices it. Nothing hurts it
## then. See raise_rogue.gd.
var is_unseen: bool = false
## How its whole body is turned while it is thrown.
var tumble: Basis = Basis.IDENTITY
## Seconds until Force can throw it again, seconds it fights where it
## landed before it walks home, and seconds it reaches for enemies that
## come down beside it. See SummonThrows.
var throw_wait: float = 0.0
var stay_left: float = 0.0
var reach_left: float = 0.0
## Holds its arms as at this moment of a strike, from 0 to 1. 0 for not at
## all.
var arms: float = 0.0
## True once Encircle has given it back its life. See ArmySim.
var has_returned: bool = false
## The status it carries from one enemy to the next. See StolenCurses.
var curse: Status.Kind = Status.Kind.NONE
var curse_time: float = 0.0
var curse_power: float = 0.0
var curse_wait: float = 0.0


func is_alive() -> bool:
	return health > 0.0


## Makes it a Blood Thrall, whatever raised it.
func fill_with_blood() -> void:
	wounds = 1
	feeds = THRALL_FEEDS
	look = SummonLooks.Look.THRALL


## True for a body that fights for a few seconds and crumbles.
func is_passing() -> bool:
	return life_left < INF


## True while it can act and be hurt.
func is_up() -> bool:
	return state == State.STANDING and health > 0.0


func set_state(new_state: State) -> void:
	state = new_state
	state_age = 0.0
	strike_age = -1.0


## Sinks into the floor. It comes up again at `place`, or stays below.
func sink(place: Vector3 = Vector3.INF) -> void:
	next_place = place
	set_state(State.SINKING)


## Starts climbing out of the floor at `place`.
func rise(place: Vector3) -> void:
	position = place
	previous_position = place
	goal = place
	set_state(State.RISING)


## How far below the floor it is, from 0 (standing) to 1 (buried).
func get_depth() -> float:
	match state:
		State.RISING:
			return 1.0 - smoothstep(0.1, 1.0, state_age / RISE_TIME)
		State.SINKING:
			return smoothstep(0.0, 1.0, state_age / SINK_TIME)
		State.HIDDEN:
			return 1.0
	return 0.0


func face(direction: Vector3, weight: float = 1.0) -> void:
	if direction.x * direction.x + direction.z * direction.z > 0.0001:
		yaw = lerp_angle(yaw, atan2(-direction.x, -direction.z), weight)


func get_forward() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))
