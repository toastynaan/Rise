class_name FrostShard
extends RefCounted
## One piece of flying ice. Made by FrostShards, which moves and draws it.
## Its owner may change the values below right after it is made.

enum State { FLYING, STUCK, HANGING, FALLING }

var state: State = State.FLYING
var position: Vector3 = Vector3.ZERO
var direction: Vector3 = Vector3.FORWARD
var speed: float = 26.0
var hit: HitInfo
## Meters it still flies, and enemies it still passes through.
var range_left: float = 14.0
var pierce: int = 1
## How close it must pass to an enemy to hit it.
var reach: float = 0.65
## Length of a flying shard, or width of a falling block, in meters.
var size: float = 1.0
## Splits into splinters on a Frozen or Brittle enemy.
var splits: bool = false
## Stays in the floor where its flight ends, until it is called back.
var sticks: bool = false
## Meters around the spot that a falling one hurts.
var burst: float = 1.1
## A lump of ice, not a splinter.
var is_block: bool = false
## Seconds until a hanging one falls.
var wait: float = 0.0
var age: float = 0.0
## Where a hanging one is on its way to, and the floor under it.
var goal: Vector3 = Vector3.ZERO
var floor_height: float = 0.0
## Enemies it has hit: serials, and instance ids made negative.
var passed: Dictionary = {}
var look_seed: float = randf()
var tint: Color = FrostLook.TINT
## Steers it to the Spirit of Winter and back. Null for most.
var fetch: Fetch
