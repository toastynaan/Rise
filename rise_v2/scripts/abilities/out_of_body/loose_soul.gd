class_name LooseSoul
extends RefCounted
## One soul that is out of its body. OutOfBodyRule moves it and keeps the
## body. An ability that takes hold of a soul sets `grip` every tick, and
## when it stops the soul goes home:
##
##   soul.hold(place)            carries the soul to a place in this tick
##   soul.fling(velocity, 12.0)  lets go. It flies 12 m, then home

enum Leg { OUT, HELD, FLUNG, HOME }

var foe: Foe
var body: BodyKind
var is_heavy: bool = false
var is_boss: bool = false
var size: float = 1.0
var leg: Leg = Leg.OUT
## Where it left the body, the way it went and how far.
var start: Vector3
var way: Vector3
var reach: float
## Seconds from leaving until it turns back.
var out_time: float
var place: Vector3
var before: Vector3
## Where it was at the last blow.
var struck_from: Vector3
var velocity: Vector3 = Vector3.ZERO
var flight_left: float = 0.0
var age: float = 0.0
var home_age: float = 0.0
var home_from: Vector3
## Seconds for which the body still stands empty at most.
var empty_left: float = 0.0
var is_empty: bool = true
## The radius the body had, to put back.
var radius: float = 0.4
## Who it has gone through, by key. Itself too.
var passed: Dictionary = {}
var passes: int = 0
var held_tick: int = -10
var held_time: float = 0.0
## How hard it hits. No One Home doubles it, once.
var strength: float = 1.0
var is_renewed: bool = false


func is_held() -> bool:
	return leg == Leg.HELD


## Call it every tick.
func hold(at: Vector3) -> void:
	leg = Leg.HELD
	held_tick = Engine.get_physics_frames()
	place = at


func fling(speed: Vector3, distance: float) -> void:
	leg = Leg.FLUNG
	velocity = speed
	flight_left = distance
	forget_passed()


func go_home() -> void:
	leg = Leg.HOME
	home_age = 0.0
	home_from = place


## It can strike everybody again.
func forget_passed() -> void:
	passed = {foe.get_key(): true}
