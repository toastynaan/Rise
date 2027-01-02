class_name StormAnswer
extends Node
## Call and Answer (Lightning Strike with Galvanic Fist). The storm holds its
## strikes until the player lands a heavy blow. Then they fall as one on the
## biggest enemy beneath it, and that enemy throws a wide punch at everyone
## around it. At most once a second.
##
## A child of StormCloud, which gives it each strike that is due.

const _MOST_HELD: int = 4
const _GAP: float = 1.0

## Counted for tests.
var answer_count: int = 0

var _held: int = 1
var _wait: float = 0.0
var _is_called: bool = false

@onready var _cloud: StormCloud = get_parent() as StormCloud


func _ready() -> void:
	KiRules.find(self).heavy_landed.connect(_on_heavy)


func hold_strike() -> void:
	_held = mini(_held + 1, _MOST_HELD)


func _on_heavy(_blow: HeavyBlow) -> void:
	_is_called = true


func _physics_process(delta: float) -> void:
	_wait -= delta
	if not _is_called:
		return
	_is_called = false
	if _wait > 0.0 or _held <= 0:
		return
	var foe: Foe = LightningTargets.toughest(self, _cloud.global_position, _cloud.radius)
	var rule: GalvanicFistRule = GalvanicFistRule.find(self)
	if foe == null or rule == null:
		return
	_wait = _GAP
	var hit: HitInfo = _cloud.hit
	var plain: float = hit.damage
	hit.damage = plain * _held
	_held = 0
	var place: Vector3 = foe.get_position()
	Hits.circle(self, place, _cloud.burst_radius, hit)
	hit.damage = plain
	LightningFx.strike(self, place, _cloud.burst_radius * 1.3)
	Sfx.play(&"bolt", -5.0)
	if rule.answer(foe, plain):
		answer_count += 1
