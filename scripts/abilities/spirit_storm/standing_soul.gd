class_name StandingSoul
extends RefCounted
## One soul that stands where its body fell. StandingSouls keeps them.

var id: int
var place: Vector3
var before: Vector3
var yaw: float = 0.0
var size: float = 1.0
var body: BodyKind = BodyKind.plain()
## Seconds until it flies to the player, and how long it has stood in all.
var left: float = 3.0
var age: float = 0.0
## What it still owes the player. Null for one that gives no Soul.
var death: DeathInfo
## Where it walks. INF while it stands still.
var goal: Vector3 = Vector3.INF
var pace: float = 5.0
## Not sent home early to make room.
var is_kept: bool = false
## Held by a thread of Soul Drain, or carried by a Ghost Ball.
var is_tied: bool = false
var is_carried: bool = false
## Bright for a moment after lightning has run through it.
var glow: float = 0.0


func is_walking() -> bool:
	return goal.is_finite()
